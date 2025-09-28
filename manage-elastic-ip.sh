#!/bin/bash

# Script pour gérer l'Elastic IP d'AramMath à Dublin

set -e

# Configuration
APP_NAME="arammath"
REGION="eu-west-1"
ELASTIC_IP="52.211.197.34"
ALLOCATION_ID="eipalloc-0a65fa04a69586e0c"
CURRENT_IP="3.248.229.41"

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

echo "🔗 Gestion de l'Elastic IP pour AramMath Dublin"
echo "=============================================="
echo "Elastic IP allouée: $ELASTIC_IP"
echo "IP actuelle: $CURRENT_IP"
echo ""

# 1. Afficher le statut de l'Elastic IP
log_info "Statut de l'Elastic IP..."
aws ec2 describe-addresses --allocation-ids $ALLOCATION_ID --region $REGION --query 'Addresses[0].{PublicIp:PublicIp,AssociationId:AssociationId,InstanceId:InstanceId,NetworkInterfaceId:NetworkInterfaceId}' --output table

# 2. Afficher les informations de l'application
echo ""
log_info "Informations de l'application AramMath:"
echo "   • Application: $APP_NAME"
echo "   • Région: $REGION (Dublin)"
echo "   • IP actuelle: $CURRENT_IP"
echo "   • URL HTTP: http://$CURRENT_IP"
echo "   • URL HTTPS: https://$CURRENT_IP (avec avertissement SSL)"
echo ""

# 3. Instructions pour associer manuellement l'Elastic IP
echo "📋 Instructions pour associer l'Elastic IP:"
echo ""
echo "1. Connectez-vous à la console AWS:"
echo "   https://console.aws.amazon.com/ec2/v2/home?region=$REGION#Addresses:"
echo ""
echo "2. Sélectionnez l'Elastic IP: $ELASTIC_IP"
echo ""
echo "3. Cliquez sur 'Actions' > 'Associate Elastic IP address'"
echo ""
echo "4. Sélectionnez 'Network interface'"
echo ""
echo "5. Choisissez l'interface réseau de votre tâche ECS"
echo ""
echo "6. Cliquez sur 'Associate'"
echo ""

# 4. Obtenir l'interface réseau actuelle
log_info "Interface réseau actuelle:"
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --region $REGION --query 'taskArns[0]' --output text)
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
echo "   • Tâche ECS: $TASK_ARN"
echo "   • Interface réseau: $ENI_ID"
echo ""

# 5. Afficher les commandes AWS CLI alternatives
echo "🛠️  Commandes AWS CLI alternatives:"
echo ""
echo "# Pour associer l'Elastic IP (nécessite les permissions appropriées):"
echo "aws ec2 associate-address \\"
echo "    --allocation-id $ALLOCATION_ID \\"
echo "    --network-interface-id $ENI_ID \\"
echo "    --region $REGION"
echo ""
echo "# Pour dissocier l'Elastic IP:"
echo "aws ec2 disassociate-address \\"
echo "    --association-id <ASSOCIATION_ID> \\"
echo "    --region $REGION"
echo ""
echo "# Pour libérer l'Elastic IP:"
echo "aws ec2 release-address \\"
echo "    --allocation-id $ALLOCATION_ID \\"
echo "    --region $REGION"
echo ""

# 6. Afficher les avantages de l'Elastic IP
echo "📊 Avantages de l'Elastic IP:"
echo "   • IP fixe et stable"
echo "   • Pas de changement d'IP lors des redéploiements"
echo "   • Facilite la configuration DNS"
echo "   • Meilleure gestion des certificats SSL"
echo "   • Coût: ~3.65€/mois pour une IP non associée"
echo ""

# 7. Statut actuel
echo "✅ Statut actuel:"
echo "   • Application fonctionnelle sur: http://$CURRENT_IP"
echo "   • Elastic IP allouée: $ELASTIC_IP (non associée)"
echo "   • Infrastructure stable à Dublin"
echo ""

log_success "Gestion de l'Elastic IP terminée !"
echo ""
echo "🔗 Pour accéder à l'application:"
echo "   1. Ouvrez votre navigateur"
echo "   2. Allez sur http://$CURRENT_IP"
echo "   3. L'application redirigera automatiquement vers HTTPS"
echo ""
echo "⚠️  Note: L'IP actuelle ($CURRENT_IP) peut changer lors des redéploiements."
echo "   Pour une IP fixe, associez manuellement l'Elastic IP ($ELASTIC_IP) via la console AWS."
