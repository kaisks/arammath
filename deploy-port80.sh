#!/bin/bash

# Script pour déployer AramMath sur le port 80 avec ALB

set -e

echo "🚀 Déploiement AramMath sur port 80 avec ALB"
echo "=============================================="

# Configuration
APP_NAME="arammath"
REGION="us-east-1"
VPC_ID="vpc-016f8d77f06ae1535"  # VPC créé précédemment

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

# 1. Obtenir les subnets
log_info "Récupération des subnets..."
SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --region $REGION --query 'Subnets[].SubnetId' --output text)
SUBNET_ARRAY=$(echo $SUBNET_IDS | tr ' ' ',')
log_success "Subnets: $SUBNET_ARRAY"

# 2. Créer ou récupérer le Security Group ALB
log_info "Création du Security Group ALB..."
ALB_SG_ID=$(aws ec2 create-security-group \
    --group-name arammath-alb-sg \
    --description "Security group for AramMath ALB" \
    --vpc-id $VPC_ID \
    --region $REGION \
    --query 'GroupId' \
    --output text 2>/dev/null || \
    aws ec2 describe-security-groups --filters "Name=group-name,Values=arammath-alb-sg" --region $REGION --query 'SecurityGroups[0].GroupId' --output text)

log_success "Security Group ALB: $ALB_SG_ID"

# Ajouter les règles de sécurité
aws ec2 authorize-security-group-ingress --group-id $ALB_SG_ID --protocol tcp --port 80 --cidr 0.0.0.0/0 --region $REGION 2>/dev/null || log_info "Règle port 80 existe déjà"
log_success "Règles de sécurité configurées"

# 3. Créer ou récupérer l'ALB
log_info "Création de l'ALB..."
ALB_ARN=$(aws elbv2 create-load-balancer \
    --name arammath-alb \
    --subnets $SUBNET_ARRAY \
    --security-groups $ALB_SG_ID \
    --region $REGION \
    --query 'LoadBalancers[0].LoadBalancerArn' \
    --output text 2>/dev/null || \
    aws elbv2 describe-load-balancers --names arammath-alb --region $REGION --query 'LoadBalancers[0].LoadBalancerArn' --output text)

log_success "ALB créé: $ALB_ARN"

# Attendre que l'ALB soit actif
log_info "Attente que l'ALB soit actif..."
sleep 15

# 4. Créer ou récupérer le Target Group
log_info "Création du Target Group..."
TG_ARN=$(aws elbv2 create-target-group \
    --name arammath-tg \
    --protocol HTTP \
    --port 5000 \
    --vpc-id $VPC_ID \
    --target-type ip \
    --health-check-path / \
    --health-check-interval-seconds 30 \
    --region $REGION \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text 2>/dev/null || \
    aws elbv2 describe-target-groups --names arammath-tg --region $REGION --query 'TargetGroups[0].TargetGroupArn' --output text)

log_success "Target Group créé: $TG_ARN"

# 5. Créer le listener HTTP (port 80)
log_info "Création du listener HTTP..."
aws elbv2 create-listener \
    --load-balancer-arn $ALB_ARN \
    --protocol HTTP \
    --port 80 \
    --default-actions Type=forward,TargetGroupArn=$TG_ARN \
    --region $REGION 2>/dev/null || log_info "Listener HTTP existe déjà"

log_success "Listener HTTP créé"

# 6. Mettre à jour le service ECS avec le security group
log_info "Mise à jour du service ECS..."

# Créer une nouvelle task definition avec security group
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Lire les variables d'environnement du fichier .env local si disponible
if [ -f .env ]; then
    source .env
fi

# Utiliser MongoDB Atlas ou un URI MongoDB externe si fourni
MONGO_URI_VALUE="${MONGO_URI:-mongodb://localhost:27017/arammath}"
ANTHROPIC_KEY_VALUE="${ANTHROPIC_API_KEY:-}"

cat > task-definition-alb.json << EOF
{
    "family": "arammath-alb-task",
    "networkMode": "awsvpc",
    "requiresCompatibilities": ["FARGATE"],
    "cpu": "256",
    "memory": "512",
    "executionRoleArn": "arn:aws:iam::${ACCOUNT_ID}:role/ecsTaskExecutionRole",
    "containerDefinitions": [
        {
            "name": "arammath-container",
            "image": "851357740092.dkr.ecr.us-east-1.amazonaws.com/arammath:latest",
            "portMappings": [
                {
                    "containerPort": 5000,
                    "protocol": "tcp"
                }
            ],
            "essential": true,
            "environment": [
                {
                    "name": "MONGO_URI",
                    "value": "$MONGO_URI_VALUE"
                },
                {
                    "name": "ANTHROPIC_API_KEY",
                    "value": "$ANTHROPIC_KEY_VALUE"
                }
            ],
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "/ecs/arammath",
                    "awslogs-region": "$REGION",
                    "awslogs-stream-prefix": "ecs"
                }
            }
        }
    ]
}
EOF

# Enregistrer la nouvelle task definition
aws ecs register-task-definition --cli-input-json file://task-definition-alb.json --region $REGION
log_success "Task definition créée"

# Mettre à jour le service ECS avec l'ALB
aws ecs update-service \
    --cluster ${APP_NAME}-cluster \
    --service ${APP_NAME}-service \
    --task-definition arammath-alb-task \
    --load-balancers targetGroupArn=$TG_ARN,containerName=arammath-container,containerPort=5000 \
    --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_ARRAY],securityGroups=[sg-0057b2b8a5ffc93aa],assignPublicIp=DISABLED}" \
    --region $REGION || \
aws ecs update-service \
    --cluster ${APP_NAME}-cluster \
    --service ${APP_NAME}-service \
    --task-definition arammath-alb-task \
    --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_ARRAY],securityGroups=[sg-0057b2b8a5ffc93aa],assignPublicIp=DISABLED}" \
    --region $REGION --force-new-deployment

log_success "Service ECS mis à jour avec ALB"

# 7. Afficher les informations
log_success "Déploiement terminé !"
echo ""
echo "📋 Informations de déploiement:"
echo "   • ALB: $ALB_ARN"
echo "   • Target Group: $TG_ARN"
echo ""

# Obtenir le DNS de l'ALB
ALB_DNS=$(aws elbv2 describe-load-balancers --load-balancer-arns $ALB_ARN --region $REGION --query 'LoadBalancers[0].DNSName' --output text)

echo "🔗 URL de l'application:"
echo "   http://$ALB_DNS"
echo ""

# Nettoyer
rm -f task-definition-alb.json

log_success "Déploiement terminé avec succès ! 🎉"

