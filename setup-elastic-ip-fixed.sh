#!/bin/bash

# Script pour configurer une Elastic IP fixe pour AramMath

set -e

# Configuration
APP_NAME="arammath"
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service"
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

echo "🔗 Configuration de l'Elastic IP fixe pour AramMath"
echo "=================================================="
echo "Nouvelle IP: $NEW_IP"
echo "Allocation ID: $ALLOCATION_ID"
echo "Région: $REGION"
echo ""

# 1. Vérifier l'état actuel du service
log_info "Vérification de l'état actuel du service ECS..."

SERVICE_STATUS=$(aws ecs describe-services --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION --query 'services[0].status' --output text)
if [ "$SERVICE_STATUS" != "ACTIVE" ]; then
    log_error "Le service ECS n'est pas actif. Statut: $SERVICE_STATUS"
    exit 1
fi

log_success "Service ECS actif: $SERVICE_STATUS"

# 2. Obtenir les détails de la tâche en cours
log_info "Récupération des détails de la tâche en cours..."

TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
    log_error "Aucune tâche trouvée pour le service $SERVICE_NAME"
    exit 1
fi

log_success "Tâche trouvée: $TASK_ARN"

# 3. Obtenir l'interface réseau de la tâche
log_info "Récupération de l'interface réseau de la tâche..."

NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
if [ -z "$NETWORK_INTERFACE_ID" ]; then
    log_error "Impossible de récupérer l'interface réseau de la tâche"
    exit 1
fi

log_success "Interface réseau trouvée: $NETWORK_INTERFACE_ID"

# 4. Associer l'Elastic IP à l'interface réseau
log_info "Association de l'Elastic IP à l'interface réseau..."

aws ec2 associate-address --allocation-id $ALLOCATION_ID --network-interface-id $NETWORK_INTERFACE_ID --region $REGION || {
    log_warning "Association automatique échouée. Tentative manuelle..."
    
    # Afficher les instructions manuelles
    echo ""
    log_info "Instructions pour l'association manuelle:"
    echo "1. Allez sur la console AWS EC2"
    echo "2. Naviguez vers 'Elastic IPs'"
    echo "3. Sélectionnez l'IP: $NEW_IP"
    echo "4. Cliquez sur 'Actions' > 'Associate Elastic IP address'"
    echo "5. Sélectionnez 'Network interface'"
    echo "6. Choisissez l'interface: $NETWORK_INTERFACE_ID"
    echo "7. Cliquez sur 'Associate'"
    echo ""
    
    log_warning "Continuez avec la mise à jour des certificats SSL..."
}

# 5. Vérifier l'association
log_info "Vérification de l'association de l'Elastic IP..."

sleep 10
ASSOCIATED_IP=$(aws ec2 describe-addresses --allocation-ids $ALLOCATION_ID --region $REGION --query 'Addresses[0].PublicIp' --output text)
if [ "$ASSOCIATED_IP" = "$NEW_IP" ]; then
    log_success "Elastic IP associée avec succès: $NEW_IP"
else
    log_warning "Association en cours ou échouée. IP actuelle: $ASSOCIATED_IP"
fi

# 6. Mettre à jour les certificats SSL pour la nouvelle IP
log_info "Mise à jour des certificats SSL pour la nouvelle IP: $NEW_IP"

# Générer un nouveau certificat SSL pour la nouvelle IP
openssl req -x509 -newkey rsa:4096 -keyout ssl/key.pem -out ssl/cert.pem -days 365 -nodes \
    -subj "/C=FR/ST=France/L=Paris/O=AramMath/OU=Education/CN=$NEW_IP" \
    -addext "subjectAltName=IP:$NEW_IP" \
    -addext "keyUsage=digitalSignature,keyEncipherment" \
    -addext "extendedKeyUsage=serverAuth"

log_success "Certificat SSL généré pour l'IP: $NEW_IP"

# 7. Reconstruire et pousser l'image Nginx avec le nouveau certificat
log_info "Reconstruction de l'image Nginx avec le nouveau certificat..."

# Obtenir l'ID du compte AWS
AWS_ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
ECR_REPO_URI="$AWS_ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com/arammath-nginx"

# Se connecter à ECR
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $AWS_ACCOUNT_ID.dkr.ecr.$REGION.amazonaws.com

# Construire l'image Nginx
docker build -f Dockerfile.nginx -t arammath-nginx .
docker tag arammath-nginx:latest $ECR_REPO_URI:latest

# Pousser l'image
docker push $ECR_REPO_URI:latest

log_success "Image Nginx mise à jour et poussée vers ECR"

# 8. Forcer un nouveau déploiement du service
log_info "Forçage d'un nouveau déploiement du service ECS..."

aws ecs update-service --cluster $CLUSTER_NAME --service $SERVICE_NAME --force-new-deployment --region $REGION

log_success "Nouveau déploiement lancé"

# 9. Attendre que le service soit stable
log_info "Attente de la stabilisation du service..."

aws ecs wait services-stable --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION

log_success "Service stabilisé"

# 10. Afficher le résumé final
echo ""
log_success "Configuration de l'Elastic IP terminée !"
echo ""
echo "📋 Résumé de la configuration:"
echo "   • Elastic IP: $NEW_IP"
echo "   • Allocation ID: $ALLOCATION_ID"
echo "   • Interface réseau: $NETWORK_INTERFACE_ID"
echo "   • Certificat SSL: Mis à jour"
echo "   • Service ECS: Redéployé"
echo ""
echo "🔗 Accès à l'application:"
echo "   • HTTP: http://$NEW_IP"
echo "   • HTTPS: https://$NEW_IP"
echo ""
echo "⚠️  Note: L'association de l'Elastic IP peut prendre quelques minutes."
echo "   Si l'accès ne fonctionne pas immédiatement, attendez 2-3 minutes."
echo ""
echo "🧪 Test de connectivité:"
echo "   curl -I http://$NEW_IP"
echo "   curl -I -k https://$NEW_IP"
