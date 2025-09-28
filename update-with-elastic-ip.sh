#!/bin/bash

# Script pour mettre à jour l'infrastructure AramMath avec Elastic IP

set -e

# Configuration
APP_NAME="arammath"
REGION="eu-west-1"
ECR_URI="851357740092.dkr.ecr.eu-west-1.amazonaws.com"
ELASTIC_IP="52.211.197.34"
ALLOCATION_ID="eipalloc-0a65fa04a69586e0c"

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

echo "🔗 Mise à jour d'AramMath avec Elastic IP"
echo "========================================"
echo "Elastic IP: $ELASTIC_IP"
echo "Allocation ID: $ALLOCATION_ID"
echo ""

# 1. Vérifier que Docker est en cours d'exécution
log_info "Vérification de Docker..."
if ! docker info > /dev/null 2>&1; then
    log_error "Docker n'est pas en cours d'exécution. Veuillez démarrer Docker."
    exit 1
fi
log_success "Docker est en cours d'exécution"

# 2. Se connecter à ECR
log_info "Connexion à ECR..."
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR_URI
log_success "Connecté à ECR"

# 3. Construire et pousser l'image AramMath
log_info "Construction de l'image AramMath..."
docker build -t $APP_NAME .
docker tag $APP_NAME:latest $ECR_URI/$APP_NAME:latest
docker push $ECR_URI/$APP_NAME:latest
log_success "Image AramMath construite et poussée"

# 4. Construire et pousser l'image Nginx
log_info "Construction de l'image Nginx..."
docker build -f Dockerfile.nginx -t $APP_NAME-nginx .
docker tag $APP_NAME-nginx:latest $ECR_URI/$APP_NAME-nginx:latest
docker push $ECR_URI/$APP_NAME-nginx:latest
log_success "Image Nginx construite et poussée"

# 5. Créer une nouvelle task definition avec Elastic IP
log_info "Création de la nouvelle task definition avec Elastic IP..."
cat > task-definition-elastic-ip-dublin.json << EOF
{
    "family": "arammath-elastic-ip-dublin-task",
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
                    "awslogs-region": "$REGION",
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
                    "awslogs-region": "$REGION",
                    "awslogs-stream-prefix": "ecs"
                }
            }
        }
    ]
}
EOF

# 6. Enregistrer la nouvelle task definition
log_info "Enregistrement de la nouvelle task definition..."
aws ecs register-task-definition --cli-input-json file://task-definition-elastic-ip-dublin.json --region $REGION
log_success "Task definition enregistrée"

# 7. Arrêter l'ancien service
log_info "Arrêt de l'ancien service..."
aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-dublin-service --desired-count 0 --region $REGION
log_success "Ancien service arrêté"

# 8. Attendre que l'ancien service soit arrêté
log_info "Attente de l'arrêt de l'ancien service..."
sleep 60

# 9. Créer un nouveau service avec Elastic IP
log_info "Création du nouveau service avec Elastic IP..."

# Obtenir les subnets
SUBNET_1_ID=$(aws ec2 describe-subnets --region $REGION --query 'Subnets[?VpcId==`vpc-07d91bd14a784b2cb` && AvailabilityZone==`eu-west-1a`].SubnetId' --output text | head -1)
SUBNET_2_ID=$(aws ec2 describe-subnets --region $REGION --query 'Subnets[?VpcId==`vpc-07d91bd14a784b2cb` && AvailabilityZone==`eu-west-1b`].SubnetId' --output text | head -1)

# Obtenir le Security Group
SECURITY_GROUP_ID=$(aws ec2 describe-security-groups --region $REGION --query 'SecurityGroups[?GroupName==`arammath-sg`].GroupId' --output text)

log_info "Subnets: $SUBNET_1_ID, $SUBNET_2_ID"
log_info "Security Group: $SECURITY_GROUP_ID"

# Créer le service
aws ecs create-service \
    --cluster $APP_NAME-cluster \
    --service-name $APP_NAME-elastic-ip-service \
    --task-definition arammath-elastic-ip-dublin-task \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_1_ID,$SUBNET_2_ID],securityGroups=[$SECURITY_GROUP_ID],assignPublicIp=ENABLED}" \
    --region $REGION

log_success "Service créé avec Elastic IP"

# 10. Attendre que le service soit stable
log_info "Attente de la stabilisation du service..."
sleep 120

# 11. Obtenir l'ID de la tâche
log_info "Récupération de l'ID de la tâche..."
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --region $REGION --query 'taskArns[0]' --output text)

if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
    log_error "Aucune tâche trouvée. Vérifiez les logs du service."
    exit 1
fi

log_success "Tâche trouvée: $TASK_ARN"

# 12. Obtenir l'ID de l'interface réseau
log_info "Récupération de l'interface réseau..."
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)

if [ "$ENI_ID" = "None" ] || [ -z "$ENI_ID" ]; then
    log_error "Interface réseau non trouvée."
    exit 1
fi

log_success "Interface réseau trouvée: $ENI_ID"

# 13. Associer l'Elastic IP à l'interface réseau
log_info "Association de l'Elastic IP à l'interface réseau..."
aws ec2 associate-address \
    --allocation-id $ALLOCATION_ID \
    --network-interface-id $ENI_ID \
    --region $REGION

log_success "Elastic IP associée à l'interface réseau"

# 14. Tester la connectivité
log_info "Test de connectivité avec l'Elastic IP..."
sleep 30

if curl -s -I http://$ELASTIC_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur http://$ELASTIC_IP"
else
    log_warning "Application non accessible, vérifiez les logs ECS"
fi

# 15. Supprimer l'ancien service
log_info "Suppression de l'ancien service..."
aws ecs delete-service --cluster $APP_NAME-cluster --service $APP_NAME-dublin-service --region $REGION
log_success "Ancien service supprimé"

# 16. Afficher les informations finales
echo ""
log_success "Mise à jour avec Elastic IP terminée !"
echo ""
echo "📋 Informations de déploiement:"
echo "   • Application: $APP_NAME"
echo "   • Région: $REGION (Dublin)"
echo "   • Elastic IP: $ELASTIC_IP"
echo "   • URL HTTP: http://$ELASTIC_IP"
echo "   • URL HTTPS: https://$ELASTIC_IP (avec avertissement SSL)"
echo ""
echo "🔗 Pour accéder à l'application:"
echo "   1. Ouvrez votre navigateur"
echo "   2. Allez sur http://$ELASTIC_IP"
echo "   3. L'application redirigera automatiquement vers HTTPS"
echo ""
echo "✅ L'IP est maintenant fixe et ne changera plus !"
echo ""
echo "📊 Avantages de l'Elastic IP:"
echo "   • IP fixe et stable"
echo "   • Pas de changement d'IP lors des redéploiements"
echo "   • Facilite la configuration DNS"
echo "   • Meilleure gestion des certificats SSL"
echo ""
echo "🛠️  Pour gérer l'Elastic IP:"
echo "   • Voir l'IP: aws ec2 describe-addresses --region $REGION"
echo "   • Libérer l'IP: aws ec2 release-address --allocation-id $ALLOCATION_ID --region $REGION"
