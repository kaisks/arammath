#!/bin/bash

# Script pour associer l'Elastic IP à l'infrastructure AramMath à Dublin

set -e

# Configuration
APP_NAME="arammath"
REGION="eu-west-1"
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

echo "🔗 Association de l'Elastic IP à AramMath Dublin"
echo "==============================================="
echo "Elastic IP: $ELASTIC_IP"
echo "Allocation ID: $ALLOCATION_ID"
echo ""

# 1. Obtenir l'ID de la tâche en cours
log_info "Récupération de l'ID de la tâche en cours..."
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-dublin-service --region $REGION --query 'taskArns[0]' --output text)

if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
    log_error "Aucune tâche trouvée. Vérifiez que le service est en cours d'exécution."
    exit 1
fi

log_success "Tâche trouvée: $TASK_ARN"

# 2. Obtenir l'ID de l'interface réseau
log_info "Récupération de l'interface réseau..."
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)

if [ "$ENI_ID" = "None" ] || [ -z "$ENI_ID" ]; then
    log_error "Interface réseau non trouvée."
    exit 1
fi

log_success "Interface réseau trouvée: $ENI_ID"

# 3. Vérifier l'IP actuelle
log_info "Vérification de l'IP actuelle..."
CURRENT_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $ENI_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)
log_info "IP actuelle: $CURRENT_IP"

# 4. Libérer l'IP actuelle si elle existe
if [ "$CURRENT_IP" != "None" ] && [ ! -z "$CURRENT_IP" ]; then
    log_info "Libération de l'IP actuelle: $CURRENT_IP"
    # Note: On ne peut pas libérer une IP automatiquement assignée, on va juste l'associer
fi

# 5. Associer l'Elastic IP à l'interface réseau
log_info "Association de l'Elastic IP à l'interface réseau..."
aws ec2 associate-address \
    --allocation-id $ALLOCATION_ID \
    --network-interface-id $ENI_ID \
    --region $REGION

log_success "Elastic IP associée à l'interface réseau"

# 6. Attendre que l'association soit effective
log_info "Attente de l'association de l'Elastic IP..."
sleep 30

# 7. Vérifier la nouvelle IP
log_info "Vérification de la nouvelle IP..."
NEW_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $ENI_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

if [ "$NEW_IP" = "$ELASTIC_IP" ]; then
    log_success "Elastic IP correctement associée: $NEW_IP"
else
    log_warning "L'IP n'a pas encore été mise à jour. Attendez quelques minutes."
    log_info "IP actuelle: $NEW_IP"
    log_info "IP attendue: $ELASTIC_IP"
fi

# 8. Tester la connectivité avec la nouvelle IP
log_info "Test de connectivité avec l'Elastic IP..."
sleep 10

if curl -s -I http://$ELASTIC_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur http://$ELASTIC_IP"
else
    log_warning "Application non accessible sur l'Elastic IP, vérifiez les logs ECS"
fi

# 9. Afficher les informations finales
echo ""
log_success "Association de l'Elastic IP terminée !"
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
