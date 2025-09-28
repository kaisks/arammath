#!/bin/bash

# Script pour mettre à jour le déploiement AramMath avec les dernières modifications

set -e

# Configuration
APP_NAME="arammath"
REGION="us-east-1"
ECR_URI="851357740092.dkr.ecr.us-east-1.amazonaws.com"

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

echo "🚀 Mise à jour du déploiement AramMath"
echo "======================================"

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
log_info "Construction de l'image AramMath mise à jour..."
docker build -t $APP_NAME .
docker tag $APP_NAME:latest $ECR_URI/$APP_NAME:latest
docker push $ECR_URI/$APP_NAME:latest
log_success "Image AramMath mise à jour et poussée"

# 4. Construire et pousser l'image Nginx
log_info "Construction de l'image Nginx mise à jour..."
docker build -f Dockerfile.nginx -t $APP_NAME-nginx .
docker tag $APP_NAME-nginx:latest $ECR_URI/$APP_NAME-nginx:latest
docker push $ECR_URI/$APP_NAME-nginx:latest
log_success "Image Nginx mise à jour et poussée"

# 5. Forcer le redéploiement du service ECS
log_info "Redéploiement du service ECS..."
aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-service --force-new-deployment --region $REGION
log_success "Service ECS redéployé"

# 6. Attendre que le déploiement se termine
log_info "Attente du déploiement..."
sleep 60

# 7. Obtenir la nouvelle IP publique
log_info "Récupération de la nouvelle IP publique..."
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-service --region $REGION --query 'taskArns[0]' --output text)
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
NEW_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $ENI_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

log_success "Nouvelle IP publique: $NEW_IP"

# 8. Tester la connectivité
log_info "Test de connectivité..."
if curl -s -I http://$NEW_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur http://$NEW_IP"
else
    log_warning "Application non accessible, vérifiez les logs ECS"
fi

# 9. Afficher les informations
echo ""
log_success "Mise à jour terminée !"
echo ""
echo "📋 Informations de déploiement:"
echo "   • Application: $APP_NAME"
echo "   • Région: $REGION"
echo "   • Nouvelle IP: $NEW_IP"
echo "   • URL HTTP: http://$NEW_IP"
echo "   • URL HTTPS: https://$NEW_IP (avec avertissement SSL)"
echo ""
echo "🔗 Pour accéder à l'application:"
echo "   1. Ouvrez votre navigateur"
echo "   2. Allez sur http://$NEW_IP"
echo "   3. L'application redirigera automatiquement vers HTTPS"
echo ""
echo "⚠️  Note: L'IP peut changer à chaque redéploiement."
echo "   Pour une IP fixe, utilisez un Load Balancer ou un Elastic IP."
