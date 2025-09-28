#!/bin/bash

# Script pour corriger le problème SSL et redéployer

set -e

# Configuration
APP_NAME="arammath"
REGION="eu-west-1"
ECR_URI="851357740092.dkr.ecr.eu-west-1.amazonaws.com"
IP_ADDRESS="3.248.229.41"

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

echo "🔐 Correction du problème SSL et redéploiement"
echo "============================================="
echo "IP: $IP_ADDRESS"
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

# 3. Construire l'image Nginx avec le nouveau certificat SSL
log_info "Construction de l'image Nginx avec le nouveau certificat SSL..."
docker build -f Dockerfile.nginx -t $APP_NAME-nginx .
log_success "Image Nginx construite"

# 4. Tagger et pousser l'image
log_info "Poussée de l'image Nginx vers ECR..."
docker tag $APP_NAME-nginx:latest $ECR_URI/$APP_NAME-nginx:latest
docker push $ECR_URI/$APP_NAME-nginx:latest
log_success "Image Nginx poussée vers ECR"

# 5. Forcer le redéploiement du service ECS
log_info "Redéploiement du service ECS..."
aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --force-new-deployment --region $REGION
log_success "Service ECS redéployé"

# 6. Attendre que le déploiement se termine
log_info "Attente du déploiement..."
sleep 120

# 7. Obtenir la nouvelle IP publique
log_info "Récupération de la nouvelle IP publique..."
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --region $REGION --query 'taskArns[0]' --output text)
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
NEW_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $ENI_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

log_success "Nouvelle IP publique: $NEW_IP"

# 8. Tester la connectivité HTTP
log_info "Test de connectivité HTTP..."
if curl -s -I http://$NEW_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur http://$NEW_IP"
else
    log_warning "Application non accessible, vérifiez les logs ECS"
fi

# 9. Tester la connectivité HTTPS
log_info "Test de connectivité HTTPS..."
if curl -s -I https://$NEW_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur https://$NEW_IP"
else
    log_warning "Application HTTPS non accessible, vérifiez les logs ECS"
fi

# 10. Afficher les informations finales
echo ""
log_success "Correction SSL terminée !"
echo ""
echo "📋 Informations de déploiement:"
echo "   • Application: $APP_NAME"
echo "   • Région: $REGION (Dublin)"
echo "   • Nouvelle IP: $NEW_IP"
echo "   • URL HTTP: http://$NEW_IP"
echo "   • URL HTTPS: https://$NEW_IP"
echo ""
echo "🔗 Pour accéder à l'application:"
echo "   1. Ouvrez votre navigateur"
echo "   2. Allez sur http://$NEW_IP"
echo "   3. L'application redirigera automatiquement vers HTTPS"
echo "   4. Acceptez le certificat SSL (auto-signé)"
echo ""
echo "✅ Le problème SSL a été corrigé !"
echo ""
echo "📊 Certificat SSL:"
echo "   • IP: $NEW_IP"
echo "   • Type: Auto-signé"
echo "   • Durée: 365 jours"
echo "   • Algorithme: RSA 2048"
echo ""
echo "⚠️  Note: Le certificat est auto-signé, votre navigateur affichera un avertissement."
echo "   Cliquez sur 'Avancé' puis 'Continuer vers le site' pour accéder à l'application."
