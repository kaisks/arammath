#!/bin/bash

# Script pour migrer AramMath vers la région Dublin (eu-west-1)

set -e

# Configuration
APP_NAME="arammath"
OLD_REGION="us-east-1"
NEW_REGION="eu-west-1"
ECR_URI="851357740092.dkr.ecr.eu-west-1.amazonaws.com"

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

echo "🚀 Migration d'AramMath vers Dublin (eu-west-1)"
echo "=============================================="
echo "Ancienne région: $OLD_REGION"
echo "Nouvelle région: $NEW_REGION"
echo ""

# 1. Vérifier que Docker est en cours d'exécution
log_info "Vérification de Docker..."
if ! docker info > /dev/null 2>&1; then
    log_error "Docker n'est pas en cours d'exécution. Veuillez démarrer Docker."
    exit 1
fi
log_success "Docker est en cours d'exécution"

# 2. Se connecter à ECR dans la nouvelle région
log_info "Connexion à ECR dans la région Dublin..."
aws ecr get-login-password --region $NEW_REGION | docker login --username AWS --password-stdin $ECR_URI
log_success "Connecté à ECR Dublin"

# 3. Créer les repositories ECR dans la nouvelle région
log_info "Création des repositories ECR dans Dublin..."
aws ecr create-repository --repository-name $APP_NAME --region $NEW_REGION --image-scanning-configuration scanOnPush=true || log_warning "Repository $APP_NAME existe déjà"
aws ecr create-repository --repository-name $APP_NAME-nginx --region $NEW_REGION --image-scanning-configuration scanOnPush=true || log_warning "Repository $APP_NAME-nginx existe déjà"
log_success "Repositories ECR créés"

# 4. Construire et pousser l'image AramMath
log_info "Construction de l'image AramMath pour Dublin..."
docker build -t $APP_NAME .
docker tag $APP_NAME:latest $ECR_URI/$APP_NAME:latest
docker push $ECR_URI/$APP_NAME:latest
log_success "Image AramMath poussée vers Dublin"

# 5. Construire et pousser l'image Nginx
log_info "Construction de l'image Nginx pour Dublin..."
docker build -f Dockerfile.nginx -t $APP_NAME-nginx .
docker tag $APP_NAME-nginx:latest $ECR_URI/$APP_NAME-nginx:latest
docker push $ECR_URI/$APP_NAME-nginx:latest
log_success "Image Nginx poussée vers Dublin"

# 6. Créer les groupes de logs CloudWatch dans Dublin
log_info "Création des groupes de logs CloudWatch dans Dublin..."
aws logs create-log-group --log-group-name /ecs/$APP_NAME --region $NEW_REGION || log_warning "Groupe de logs /ecs/$APP_NAME existe déjà"
aws logs create-log-group --log-group-name /ecs/$APP_NAME-nginx --region $NEW_REGION || log_warning "Groupe de logs /ecs/$APP_NAME-nginx existe déjà"
log_success "Groupes de logs CloudWatch créés"

# 7. Créer le cluster ECS dans Dublin
log_info "Création du cluster ECS dans Dublin..."
aws ecs create-cluster --cluster-name $APP_NAME-cluster --region $NEW_REGION || log_warning "Cluster $APP_NAME-cluster existe déjà"
log_success "Cluster ECS créé"

# 8. Créer le VPC et les ressources réseau dans Dublin
log_info "Création du VPC et des ressources réseau dans Dublin..."

# Créer le VPC
VPC_ID=$(aws ec2 create-vpc --cidr-block 10.0.0.0/16 --region $NEW_REGION --query 'Vpc.VpcId' --output text)
log_success "VPC créé: $VPC_ID"

# Créer les subnets
SUBNET_1_ID=$(aws ec2 create-subnet --vpc-id $VPC_ID --cidr-block 10.0.1.0/24 --availability-zone ${NEW_REGION}a --region $NEW_REGION --query 'Subnet.SubnetId' --output text)
SUBNET_2_ID=$(aws ec2 create-subnet --vpc-id $VPC_ID --cidr-block 10.0.2.0/24 --availability-zone ${NEW_REGION}b --region $NEW_REGION --query 'Subnet.SubnetId' --output text)
log_success "Subnets créés: $SUBNET_1_ID, $SUBNET_2_ID"

# Activer l'assignation d'IP publique sur les subnets
aws ec2 modify-subnet-attribute --subnet-id $SUBNET_1_ID --map-public-ip-on-launch --region $NEW_REGION
aws ec2 modify-subnet-attribute --subnet-id $SUBNET_2_ID --map-public-ip-on-launch --region $NEW_REGION

# Créer l'Internet Gateway
IGW_ID=$(aws ec2 create-internet-gateway --region $NEW_REGION --query 'InternetGateway.InternetGatewayId' --output text)
aws ec2 attach-internet-gateway --internet-gateway-id $IGW_ID --vpc-id $VPC_ID --region $NEW_REGION
log_success "Internet Gateway créé: $IGW_ID"

# Créer la route table
ROUTE_TABLE_ID=$(aws ec2 create-route-table --vpc-id $VPC_ID --region $NEW_REGION --query 'RouteTable.RouteTableId' --output text)
aws ec2 create-route --route-table-id $ROUTE_TABLE_ID --destination-cidr-block 0.0.0.0/0 --gateway-id $IGW_ID --region $NEW_REGION
aws ec2 associate-route-table --route-table-id $ROUTE_TABLE_ID --subnet-id $SUBNET_1_ID --region $NEW_REGION
aws ec2 associate-route-table --route-table-id $ROUTE_TABLE_ID --subnet-id $SUBNET_2_ID --region $NEW_REGION
log_success "Route table créée: $ROUTE_TABLE_ID"

# Créer le Security Group
SECURITY_GROUP_ID=$(aws ec2 create-security-group --group-name $APP_NAME-sg --description "Security group for AramMath" --vpc-id $VPC_ID --region $NEW_REGION --query 'GroupId' --output text)
aws ec2 authorize-security-group-ingress --group-id $SECURITY_GROUP_ID --protocol tcp --port 80 --cidr 0.0.0.0/0 --region $NEW_REGION
aws ec2 authorize-security-group-ingress --group-id $SECURITY_GROUP_ID --protocol tcp --port 443 --cidr 0.0.0.0/0 --region $NEW_REGION
aws ec2 authorize-security-group-ingress --group-id $SECURITY_GROUP_ID --protocol tcp --port 22 --cidr 0.0.0.0/0 --region $NEW_REGION
log_success "Security Group créé: $SECURITY_GROUP_ID"

# 9. Créer l'Elastic IP dans Dublin
log_info "Création de l'Elastic IP dans Dublin..."
ELASTIC_IP_INFO=$(aws ec2 allocate-address --domain vpc --region $NEW_REGION)
ELASTIC_IP=$(echo $ELASTIC_IP_INFO | jq -r '.PublicIp')
ALLOCATION_ID=$(echo $ELASTIC_IP_INFO | jq -r '.AllocationId')
log_success "Elastic IP créée: $ELASTIC_IP (Allocation ID: $ALLOCATION_ID)"

# 10. Créer la task definition pour Dublin
log_info "Création de la task definition pour Dublin..."
cat > task-definition-dublin.json << EOF
{
    "family": "arammath-dublin-task",
    "networkMode": "awsvpc",
    "requiresCompatibilities": ["FARGATE"],
    "cpu": "256",
    "memory": "512",
    "executionRoleArn": "arn:aws:iam::851357740092:role/ecsTaskExecutionRole",
    "taskRoleArn": "arn:aws:iam::851357740092:role/ecsTaskExecutionRole",
    "containerDefinitions": [
        {
            "name": "arammath-container",
            "image": "$ECR_URI/$APP_NAME:latest",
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
                    "awslogs-group": "/ecs/$APP_NAME",
                    "awslogs-region": "$NEW_REGION",
                    "awslogs-stream-prefix": "ecs"
                }
            },
            "environment": [
                {
                    "name": "FLASK_ENV",
                    "value": "production"
                },
                {
                    "name": "PORT",
                    "value": "5000"
                }
            ]
        },
        {
            "name": "nginx-container",
            "image": "$ECR_URI/$APP_NAME-nginx:latest",
            "portMappings": [
                {
                    "containerPort": 80,
                    "protocol": "tcp"
                },
                {
                    "containerPort": 443,
                    "protocol": "tcp"
                }
            ],
            "essential": true,
            "dependsOn": [
                {
                    "containerName": "arammath-container",
                    "condition": "START"
                }
            ],
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "/ecs/$APP_NAME-nginx",
                    "awslogs-region": "$NEW_REGION",
                    "awslogs-stream-prefix": "ecs"
                }
            }
        }
    ]
}
EOF

# Enregistrer la task definition
aws ecs register-task-definition --cli-input-json file://task-definition-dublin.json --region $NEW_REGION
log_success "Task definition enregistrée pour Dublin"

# 11. Créer le service ECS dans Dublin
log_info "Création du service ECS dans Dublin..."
aws ecs create-service \
    --cluster $APP_NAME-cluster \
    --service-name $APP_NAME-dublin-service \
    --task-definition arammath-dublin-task \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_1_ID,$SUBNET_2_ID],securityGroups=[$SECURITY_GROUP_ID],assignPublicIp=ENABLED}" \
    --region $NEW_REGION

log_success "Service ECS créé dans Dublin"

# 12. Attendre que le service soit stable
log_info "Attente de la stabilisation du service..."
sleep 120

# 13. Obtenir l'ID de la tâche
log_info "Récupération de l'ID de la tâche..."
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-dublin-service --region $NEW_REGION --query 'taskArns[0]' --output text)

if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
    log_error "Aucune tâche trouvée. Vérifiez les logs du service."
    exit 1
fi

log_success "Tâche trouvée: $TASK_ARN"

# 14. Obtenir l'ID de l'interface réseau
log_info "Récupération de l'interface réseau..."
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $NEW_REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)

if [ "$ENI_ID" = "None" ] || [ -z "$ENI_ID" ]; then
    log_error "Interface réseau non trouvée."
    exit 1
fi

log_success "Interface réseau trouvée: $ENI_ID"

# 15. Associer l'Elastic IP à l'interface réseau
log_info "Association de l'Elastic IP à l'interface réseau..."
aws ec2 associate-address \
    --allocation-id $ALLOCATION_ID \
    --network-interface-id $ENI_ID \
    --region $NEW_REGION

log_success "Elastic IP associée à l'interface réseau"

# 16. Tester la connectivité
log_info "Test de connectivité avec l'Elastic IP..."
sleep 30

if curl -s -I http://$ELASTIC_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur http://$ELASTIC_IP"
else
    log_warning "Application non accessible, vérifiez les logs ECS"
fi

# 17. Afficher les informations finales
echo ""
log_success "Migration vers Dublin terminée !"
echo ""
echo "📋 Informations de déploiement:"
echo "   • Application: $APP_NAME"
echo "   • Région: $NEW_REGION (Dublin)"
echo "   • Elastic IP: $ELASTIC_IP"
echo "   • URL HTTP: http://$ELASTIC_IP"
echo "   • URL HTTPS: https://$ELASTIC_IP (avec avertissement SSL)"
echo ""
echo "🔗 Pour accéder à l'application:"
echo "   1. Ouvrez votre navigateur"
echo "   2. Allez sur http://$ELASTIC_IP"
echo "   3. L'application redirigera automatiquement vers HTTPS"
echo ""
echo "✅ L'application est maintenant hébergée à Dublin avec une IP fixe !"
echo ""
echo "🗑️  Pour nettoyer l'ancienne infrastructure:"
echo "   ./cleanup-old-infrastructure.sh"
echo ""
echo "📊 Ressources créées dans Dublin:"
echo "   • VPC: $VPC_ID"
echo "   • Subnets: $SUBNET_1_ID, $SUBNET_2_ID"
echo "   • Internet Gateway: $IGW_ID"
echo "   • Security Group: $SECURITY_GROUP_ID"
echo "   • Elastic IP: $ELASTIC_IP"
echo "   • Cluster ECS: $APP_NAME-cluster"
echo "   • Service ECS: $APP_NAME-dublin-service"
