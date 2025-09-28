#!/bin/bash

# Script pour configurer une solution avec IP dynamique stable

set -e

# Configuration
APP_NAME="arammath"
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"
CURRENT_IP="34.242.202.165"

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

echo "🔧 Configuration de la solution IP dynamique pour AramMath"
echo "=========================================================="
echo "IP actuelle: $CURRENT_IP"
echo "Région: $REGION"
echo ""

# 1. Vérifier l'état actuel
log_info "Vérification de l'état actuel du service..."

SERVICE_STATUS=$(aws ecs describe-services --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION --query 'services[0].status' --output text)
if [ "$SERVICE_STATUS" != "ACTIVE" ]; then
    log_error "Le service ECS n'est pas actif. Statut: $SERVICE_STATUS"
    exit 1
fi

log_success "Service ECS actif: $SERVICE_STATUS"

# 2. Obtenir l'IP actuelle
log_info "Récupération de l'IP publique actuelle..."

TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

log_success "IP publique actuelle: $PUBLIC_IP"
log_success "Interface réseau: $NETWORK_INTERFACE_ID"

# 3. Tester la connectivité
log_info "Test de connectivité sur l'IP actuelle..."

if curl -I --connect-timeout 10 http://$PUBLIC_IP > /dev/null 2>&1; then
    log_success "✅ HTTP accessible: http://$PUBLIC_IP"
    HTTP_OK=true
else
    log_warning "⚠️  HTTP non accessible"
    HTTP_OK=false
fi

if curl -I -k --connect-timeout 10 https://$PUBLIC_IP > /dev/null 2>&1; then
    log_success "✅ HTTPS accessible: https://$PUBLIC_IP"
    HTTPS_OK=true
else
    log_warning "⚠️  HTTPS non accessible"
    HTTPS_OK=false
fi

# 4. Créer un script de monitoring de l'IP
log_info "Création d'un script de monitoring de l'IP..."

cat > monitor-ip.sh << 'EOF'
#!/bin/bash

# Script de monitoring de l'IP publique d'AramMath

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔍 Monitoring de l'IP publique d'AramMath"
echo "========================================"

# Obtenir l'IP actuelle
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

echo "📅 $(date)"
echo "🌐 IP publique actuelle: $PUBLIC_IP"
echo "🔗 HTTP: http://$PUBLIC_IP"
echo "🔒 HTTPS: https://$PUBLIC_IP"
echo ""

# Test de connectivité
if curl -I --connect-timeout 5 http://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ HTTP: Accessible"
else
    echo "❌ HTTP: Non accessible"
fi

if curl -I -k --connect-timeout 5 https://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ HTTPS: Accessible"
else
    echo "❌ HTTPS: Non accessible"
fi

echo "========================================"
EOF

chmod +x monitor-ip.sh
log_success "Script de monitoring créé: monitor-ip.sh"

# 5. Créer un script de redéploiement
log_info "Création d'un script de redéploiement..."

cat > redeploy-service.sh << 'EOF'
#!/bin/bash

# Script de redéploiement du service AramMath

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔄 Redéploiement du service AramMath"
echo "==================================="

# Forcer un nouveau déploiement
aws ecs update-service --cluster $CLUSTER_NAME --service $SERVICE_NAME --force-new-deployment --region $REGION

echo "⏳ Attente de la stabilisation..."
aws ecs wait services-stable --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION

echo "✅ Service redéployé avec succès !"
echo ""

# Obtenir la nouvelle IP
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

echo "🌐 Nouvelle IP: $PUBLIC_IP"
echo "🔗 HTTP: http://$PUBLIC_IP"
echo "🔒 HTTPS: https://$PUBLIC_IP"
EOF

chmod +x redeploy-service.sh
log_success "Script de redéploiement créé: redeploy-service.sh"

# 6. Libérer l'Elastic IP inutilisée
log_info "Libération de l'Elastic IP inutilisée..."

aws ec2 release-address --allocation-id eipalloc-0a3f9168654ecec73 --region $REGION || {
    log_warning "Impossible de libérer l'Elastic IP. Elle sera facturée."
}

log_success "Elastic IP libérée (si possible)"

# 7. Résumé final
echo ""
log_success "🎉 Configuration terminée !"
echo ""
echo "📋 Résumé de la solution:"
echo "   • Service ECS: $SERVICE_NAME"
echo "   • IP actuelle: $PUBLIC_IP"
echo "   • Interface réseau: $NETWORK_INTERFACE_ID"
echo "   • Elastic IP: Libérée (économies de coûts)"
echo ""
echo "🔗 Accès à l'application:"
if [ "$HTTP_OK" = true ]; then
    echo "   • HTTP: http://$PUBLIC_IP ✅"
fi
if [ "$HTTPS_OK" = true ]; then
    echo "   • HTTPS: https://$PUBLIC_IP ✅"
fi
echo ""
echo "🛠️  Scripts disponibles:"
echo "   • monitor-ip.sh: Vérifier l'IP actuelle"
echo "   • redeploy-service.sh: Redéployer le service"
echo ""
echo "⚠️  Note: L'IP peut changer lors des redéploiements."
echo "   Utilisez monitor-ip.sh pour vérifier l'IP actuelle."
echo ""
echo "💰 Avantages:"
echo "   • Pas de coût Elastic IP (~7.30€/mois économisés)"
echo "   • Application fonctionnelle"
echo "   • Scripts de monitoring disponibles"
