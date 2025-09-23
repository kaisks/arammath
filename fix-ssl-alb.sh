#!/bin/bash

# Script pour corriger SSL avec Application Load Balancer
# Ce script crée un ALB pour gérer HTTPS

set -e

# Configuration
APP_NAME="arammath"
REGION="us-east-1"
DOMAIN="askaram.fr"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonctions de logging
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

echo "🔧 Correction SSL avec Application Load Balancer"
echo "================================================"

# 1. Créer un certificat SSL dans ACM
log_info "Création d'un certificat SSL dans ACM..."
CERT_ARN=$(aws acm request-certificate \
    --domain-name $DOMAIN \
    --validation-method DNS \
    --region us-east-1 \
    --query 'CertificateArn' \
    --output text)

log_success "Certificat SSL demandé: $CERT_ARN"

# 2. Créer un Application Load Balancer
log_info "Création de l'Application Load Balancer..."

# Obtenir le VPC et les subnets
VPC_ID=$(aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text --region $REGION)
SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --query 'Subnets[].SubnetId' --output text --region $REGION)
SUBNET_ARRAY=$(echo $SUBNET_IDS | tr ' ' ',')

# Créer le Security Group pour ALB
ALB_SG_ID=$(aws ec2 create-security-group \
    --group-name arammath-alb-sg \
    --description "Security group for AramMath ALB" \
    --vpc-id $VPC_ID \
    --query 'GroupId' \
    --output text \
    --region $REGION)

# Ajouter les règles de sécurité pour ALB
aws ec2 authorize-security-group-ingress \
    --group-id $ALB_SG_ID \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0 \
    --region $REGION

aws ec2 authorize-security-group-ingress \
    --group-id $ALB_SG_ID \
    --protocol tcp \
    --port 443 \
    --cidr 0.0.0.0/0 \
    --region $REGION

# Créer l'ALB
ALB_ARN=$(aws elbv2 create-load-balancer \
    --name arammath-alb \
    --subnets $SUBNET_ARRAY \
    --security-groups $ALB_SG_ID \
    --region $REGION \
    --query 'LoadBalancers[0].LoadBalancerArn' \
    --output text)

log_success "ALB créé: $ALB_ARN"

# 3. Créer un Target Group
log_info "Création du Target Group..."
TG_ARN=$(aws elbv2 create-target-group \
    --name arammath-tg \
    --protocol HTTP \
    --port 80 \
    --vpc-id $VPC_ID \
    --target-type ip \
    --region $REGION \
    --query 'TargetGroups[0].TargetGroupArn' \
    --output text)

log_success "Target Group créé: $TG_ARN"

# 4. Créer les listeners
log_info "Création des listeners ALB..."

# Listener HTTP (port 80) - redirige vers HTTPS
aws elbv2 create-listener \
    --load-balancer-arn $ALB_ARN \
    --protocol HTTP \
    --port 80 \
    --default-actions Type=redirect,RedirectConfig='{Protocol=HTTPS,Port=443,StatusCode=HTTP_301}' \
    --region $REGION

# Listener HTTPS (port 443)
aws elbv2 create-listener \
    --load-balancer-arn $ALB_ARN \
    --protocol HTTPS \
    --port 443 \
    --certificates CertificateArn=$CERT_ARN \
    --default-actions Type=forward,TargetGroupArn=$TG_ARN \
    --region $REGION

log_success "Listeners créés"

# 5. Mettre à jour le service ECS pour utiliser l'ALB
log_info "Mise à jour du service ECS..."

# Créer une nouvelle task definition avec ALB
cat > task-definition-alb.json << EOF
{
    "family": "arammath-alb-task",
    "networkMode": "awsvpc",
    "requiresCompatibilities": ["FARGATE"],
    "cpu": "512",
    "memory": "1024",
    "executionRoleArn": "arn:aws:iam::851357740092:role/ecsTaskExecutionRole",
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
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "/ecs/arammath",
                    "awslogs-region": "us-east-1",
                    "awslogs-stream-prefix": "ecs"
                }
            }
        }
    ]
}
EOF

# Enregistrer la nouvelle task definition
aws ecs register-task-definition \
    --cli-input-json file://task-definition-alb.json \
    --region $REGION

# Mettre à jour le service ECS
aws ecs update-service \
    --cluster $APP_NAME-cluster \
    --service $APP_NAME-service \
    --task-definition arammath-alb-task \
    --load-balancers targetGroupArn=$TG_ARN,containerName=arammath-container,containerPort=5000 \
    --region $REGION

log_success "Service ECS mis à jour avec ALB"

# 6. Afficher les informations
log_success "Configuration ALB terminée !"
echo ""
echo "📋 Informations de déploiement:"
echo "   • ALB ARN: $ALB_ARN"
echo "   • Target Group: $TG_ARN"
echo "   • Certificat SSL: $CERT_ARN"
echo ""
echo "🔗 Pour obtenir l'URL de l'ALB:"
echo "   aws elbv2 describe-load-balancers --load-balancer-arns $ALB_ARN --region $REGION --query 'LoadBalancers[0].DNSName' --output text"
echo ""
echo "⚠️  Note: Le certificat SSL doit être validé dans ACM avant que HTTPS fonctionne."
echo "   Vérifiez les enregistrements DNS dans la console ACM."

# Nettoyer le fichier temporaire
rm -f task-definition-alb.json
