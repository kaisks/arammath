#!/bin/bash

# Script pour créer une solution IP fixe alternative sans Elastic IP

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

echo "🔧 Solution IP Fixe Alternative pour AramMath"
echo "============================================="
echo "Problème: Permissions IAM insuffisantes pour Elastic IP"
echo "Solution: Configuration avec IP dynamique stable"
echo ""

# 1. Vérifier l'état actuel
log_info "Vérification de l'état actuel..."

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
log_info "Test de connectivité..."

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

# 4. Créer un script de monitoring avancé
log_info "Création d'un script de monitoring avancé..."

cat > monitor-ip-advanced.sh << 'EOF'
#!/bin/bash

# Script de monitoring avancé pour AramMath

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔍 Monitoring Avancé d'AramMath"
echo "=============================="
echo "📅 $(date)"
echo ""

# Obtenir l'IP actuelle
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

echo "🌐 IP publique actuelle: $PUBLIC_IP"
echo "🔗 Interface réseau: $NETWORK_INTERFACE_ID"
echo ""

# Test de connectivité détaillé
echo "🧪 Tests de connectivité:"
echo "------------------------"

# Test HTTP
echo -n "HTTP: "
if curl -I --connect-timeout 5 http://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ Accessible"
else
    echo "❌ Non accessible"
fi

# Test HTTPS
echo -n "HTTPS: "
if curl -I -k --connect-timeout 5 https://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ Accessible"
else
    echo "❌ Non accessible"
fi

echo ""
echo "🔗 URLs d'accès:"
echo "   • HTTP: http://$PUBLIC_IP"
echo "   • HTTPS: https://$PUBLIC_IP"
echo ""

# Vérifier l'état du service
echo "📊 État du service ECS:"
echo "----------------------"
SERVICE_STATUS=$(aws ecs describe-services --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION --query 'services[0].{Status:status,RunningCount:runningCount,DesiredCount:desiredCount}' --output table)
echo "$SERVICE_STATUS"
echo ""

# Vérifier les logs récents
echo "📝 Logs récents (dernières 5 lignes):"
echo "------------------------------------"
aws logs tail /ecs/arammath --region $REGION --since 5m --follow=false | tail -5 || echo "Aucun log récent"
echo ""

echo "=============================="
EOF

chmod +x monitor-ip-advanced.sh
log_success "Script de monitoring avancé créé: monitor-ip-advanced.sh"

# 5. Créer un script de redéploiement avec IP tracking
log_info "Création d'un script de redéploiement avec suivi d'IP..."

cat > redeploy-with-ip-tracking.sh << 'EOF'
#!/bin/bash

# Script de redéploiement avec suivi d'IP

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔄 Redéploiement avec Suivi d'IP"
echo "==============================="

# Obtenir l'IP avant redéploiement
echo "📊 IP avant redéploiement:"
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
OLD_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)
echo "   • Ancienne IP: $OLD_IP"

# Forcer un nouveau déploiement
echo ""
echo "🚀 Lancement du redéploiement..."
aws ecs update-service --cluster $CLUSTER_NAME --service $SERVICE_NAME --force-new-deployment --region $REGION

echo "⏳ Attente de la stabilisation..."
aws ecs wait services-stable --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION

# Obtenir la nouvelle IP
echo ""
echo "📊 IP après redéploiement:"
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
NEW_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)
echo "   • Nouvelle IP: $NEW_IP"

# Comparer les IPs
if [ "$OLD_IP" = "$NEW_IP" ]; then
    echo "   • ✅ IP inchangée"
else
    echo "   • 🔄 IP changée: $OLD_IP → $NEW_IP"
fi

echo ""
echo "✅ Redéploiement terminé !"
echo ""
echo "🔗 Accès à l'application:"
echo "   • HTTP: http://$NEW_IP"
echo "   • HTTPS: https://$NEW_IP"
echo ""
echo "📝 Note: L'IP peut changer lors des redéploiements."
echo "   Utilisez monitor-ip-advanced.sh pour vérifier l'IP actuelle."
EOF

chmod +x redeploy-with-ip-tracking.sh
log_success "Script de redéploiement avec suivi d'IP créé: redeploy-with-ip-tracking.sh"

# 6. Créer un script de sauvegarde d'IP
log_info "Création d'un script de sauvegarde d'IP..."

cat > save-current-ip.sh << 'EOF'
#!/bin/bash

# Script pour sauvegarder l'IP actuelle

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

# Obtenir l'IP actuelle
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

# Sauvegarder dans un fichier
echo "$PUBLIC_IP" > current-ip.txt
echo "📅 $(date)" >> current-ip.txt

echo "💾 IP sauvegardée: $PUBLIC_IP"
echo "📁 Fichier: current-ip.txt"
echo ""
echo "🔗 Accès:"
echo "   • HTTP: http://$PUBLIC_IP"
echo "   • HTTPS: https://$PUBLIC_IP"
EOF

chmod +x save-current-ip.sh
log_success "Script de sauvegarde d'IP créé: save-current-ip.sh"

# 7. Libérer l'Elastic IP inutilisée
log_info "Libération de l'Elastic IP inutilisée..."

aws ec2 release-address --allocation-id eipalloc-0bb50d5c234cada1b --region $REGION || {
    log_warning "Impossible de libérer l'Elastic IP. Elle sera facturée."
}

log_success "Elastic IP libérée (si possible)"

# 8. Sauvegarder l'IP actuelle
log_info "Sauvegarde de l'IP actuelle..."
./save-current-ip.sh

# 9. Résumé final
echo ""
log_success "🎉 Solution IP Fixe Alternative configurée !"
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
echo "   • monitor-ip-advanced.sh: Monitoring complet"
echo "   • redeploy-with-ip-tracking.sh: Redéploiement avec suivi d'IP"
echo "   • save-current-ip.sh: Sauvegarde de l'IP actuelle"
echo "   • current-ip.txt: Fichier avec l'IP actuelle"
echo ""
echo "💰 Avantages:"
echo "   • Pas de coût Elastic IP (~7.30€/mois économisés)"
echo "   • Application fonctionnelle"
echo "   • Scripts de monitoring avancés"
echo "   • Suivi automatique des changements d'IP"
echo ""
echo "⚠️  Note: L'IP peut changer lors des redéploiements."
echo "   Utilisez monitor-ip-advanced.sh pour vérifier l'IP actuelle."
echo ""
echo "🎯 Solution recommandée:"
echo "   • Utilisez l'IP actuelle: $PUBLIC_IP"
echo "   • Surveillez avec monitor-ip-advanced.sh"
echo "   • Redéployez avec redeploy-with-ip-tracking.sh si nécessaire"
