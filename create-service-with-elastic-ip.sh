#!/bin/bash

# Script pour créer un nouveau service ECS avec Elastic IP

set -e

# Configuration
APP_NAME="arammath"
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"
ALLOCATION_ID="eipalloc-0a3f9168654ecec73"
NEW_IP="52.211.249.210"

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

echo "🔄 Création d'un nouveau service ECS avec Elastic IP"
echo "==================================================="
echo "IP: $NEW_IP"
echo "Région: $REGION"
echo ""

# 1. Arrêter l'ancien service
log_info "Arrêt de l'ancien service..."

aws ecs update-service --cluster $CLUSTER_NAME --service arammath-elastic-ip-service --desired-count 0 --region $REGION
log_success "Ancien service arrêté"

# 2. Attendre l'arrêt
log_info "Attente de l'arrêt complet..."
sleep 30

# 3. Créer un nouveau service avec Elastic IP
log_info "Création du nouveau service avec Elastic IP..."

# Obtenir les subnets
SUBNET_IDS=$(aws ec2 describe-subnets --region $REGION --filters "Name=vpc-id,Values=vpc-07d91bd14a784b2cb" --query 'Subnets[].SubnetId' --output text | tr '\t' ',')
SECURITY_GROUP_ID="sg-0b3c8456dde472976"

# Créer le service avec Elastic IP
aws ecs create-service \
    --cluster $CLUSTER_NAME \
    --service-name $SERVICE_NAME \
    --task-definition arammath-elastic-ip-dublin-task:1 \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_IDS],securityGroups=[$SECURITY_GROUP_ID],assignPublicIp=ENABLED}" \
    --region $REGION

log_success "Nouveau service créé: $SERVICE_NAME"

# 4. Attendre que le service soit stable
log_info "Attente de la stabilisation du service..."
aws ecs wait services-stable --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION

log_success "Service stabilisé"

# 5. Obtenir l'interface réseau du nouveau service
log_info "Récupération de l'interface réseau..."

TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)

log_success "Interface réseau: $NETWORK_INTERFACE_ID"

# 6. Afficher les instructions pour l'association
echo ""
log_info "📋 Instructions pour l'association de l'Elastic IP:"
echo ""
echo "1️⃣  Ouvrez la console AWS EC2:"
echo "   https://console.aws.amazon.com/ec2/v2/home?region=$REGION#Addresses:"
echo ""
echo "2️⃣  Recherchez l'Elastic IP: $NEW_IP"
echo "3️⃣  Cliquez sur 'Actions' > 'Associate Elastic IP address'"
echo "4️⃣  Sélectionnez 'Network interface'"
echo "5️⃣  Choisissez l'interface: $NETWORK_INTERFACE_ID"
echo "6️⃣  Cliquez sur 'Associate'"
echo ""
echo "⏳ Attendez 2-3 minutes après l'association..."
echo ""

# 7. Attendre et tester
log_info "Attente de l'association manuelle..."
echo "Appuyez sur Entrée une fois l'association effectuée..."
read -p "Association terminée ? Appuyez sur Entrée... "

# 8. Tester la connectivité
log_info "Test de connectivité..."

if curl -I --connect-timeout 15 http://$NEW_IP > /dev/null 2>&1; then
    log_success "✅ HTTP accessible: http://$NEW_IP"
else
    log_warning "⚠️  HTTP non accessible encore"
fi

if curl -I -k --connect-timeout 15 https://$NEW_IP > /dev/null 2>&1; then
    log_success "✅ HTTPS accessible: https://$NEW_IP"
else
    log_warning "⚠️  HTTPS non accessible encore"
fi

echo ""
log_success "🎉 Nouveau service créé avec succès !"
echo ""
echo "📋 Résumé:"
echo "   • Nouveau service: $SERVICE_NAME"
echo "   • Interface réseau: $NETWORK_INTERFACE_ID"
echo "   • Elastic IP: $NEW_IP"
echo ""
echo "🔗 Accès après association:"
echo "   • HTTP: http://$NEW_IP"
echo "   • HTTPS: https://$NEW_IP"
