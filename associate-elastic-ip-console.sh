#!/bin/bash

# Script pour guider l'association de l'Elastic IP via la console AWS

set -e

# Configuration
APP_NAME="arammath"
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"
ALLOCATION_ID="eipalloc-003189665f6c20b2c"
NEW_IP="54.155.114.182"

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

echo "🔗 Guide pour l'association de l'Elastic IP via la console AWS"
echo "============================================================="
echo "Nouvelle IP: $NEW_IP"
echo "Allocation ID: $ALLOCATION_ID"
echo "Région: $REGION"
echo ""

# 1. Obtenir l'interface réseau actuelle
log_info "Récupération de l'interface réseau actuelle..."

TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
    log_error "Aucune tâche trouvée pour le service $SERVICE_NAME"
    exit 1
fi

NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
if [ -z "$NETWORK_INTERFACE_ID" ]; then
    log_error "Impossible de récupérer l'interface réseau de la tâche"
    exit 1
fi

log_success "Interface réseau trouvée: $NETWORK_INTERFACE_ID"

# 2. Obtenir les détails de l'interface
log_info "Récupération des détails de l'interface réseau..."

INTERFACE_DETAILS=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].{NetworkInterfaceId:NetworkInterfaceId,Description:Description,Status:Status,PrivateIpAddress:PrivateIpAddress,PublicIp:Association.PublicIp}' --output table)

echo "$INTERFACE_DETAILS"

# 3. Instructions détaillées pour la console
echo ""
log_info "📋 Instructions détaillées pour l'association via la console AWS:"
echo ""
echo "1️⃣  Ouvrez la console AWS EC2:"
echo "   🔗 https://console.aws.amazon.com/ec2/v2/home?region=$REGION#Addresses:"
echo ""
echo "2️⃣  Localisez l'Elastic IP:"
echo "   • IP: $NEW_IP"
echo "   • Allocation ID: $ALLOCATION_ID"
echo "   • Statut: Non associée"
echo ""
echo "3️⃣  Sélectionnez l'Elastic IP:"
echo "   • Cochez la case à côté de l'IP $NEW_IP"
echo "   • Cliquez sur 'Actions' > 'Associate Elastic IP address'"
echo ""
echo "4️⃣  Configuration de l'association:"
echo "   • Type de ressource: Sélectionnez 'Network interface'"
echo "   • Interface réseau: Choisissez '$NETWORK_INTERFACE_ID'"
echo "   • IP privée: Laissez par défaut (généralement 10.0.x.x)"
echo "   • Cliquez sur 'Associate'"
echo ""
echo "5️⃣  Vérification:"
echo "   • L'IP devrait passer de 'Non associée' à 'Associée'"
echo "   • L'interface réseau devrait être: $NETWORK_INTERFACE_ID"
echo ""

# 4. Alternative via Network Interfaces
echo ""
log_info "🔄 Alternative: Via Network Interfaces"
echo ""
echo "1️⃣  Console AWS EC2 - Network Interfaces:"
echo "   🔗 https://console.aws.amazon.com/ec2/v2/home?region=$REGION#NetworkInterfaces:"
echo ""
echo "2️⃣  Recherchez l'interface:"
echo "   • ID: $NETWORK_INTERFACE_ID"
echo "   • Description: Contient 'ecs' et 'attachment'"
echo "   • Statut: in-use"
echo ""
echo "3️⃣  Sélectionnez l'interface:"
echo "   • Cochez la case à côté de $NETWORK_INTERFACE_ID"
echo "   • Cliquez sur 'Actions' > 'Associate Elastic IP address'"
echo ""
echo "4️⃣  Choisissez l'Elastic IP:"
echo "   • Sélectionnez l'IP: $NEW_IP"
echo "   • Cliquez sur 'Associate'"
echo ""

# 5. Attendre et tester
echo ""
log_info "⏳ Après l'association:"
echo ""
echo "1️⃣  Attendez 2-3 minutes pour la propagation"
echo "2️⃣  Testez l'accès:"
echo "   • HTTP: http://$NEW_IP"
echo "   • HTTPS: https://$NEW_IP"
echo ""
echo "3️⃣  Si l'accès ne fonctionne pas:"
echo "   • Vérifiez que l'association est bien effectuée"
echo "   • Attendez 5-10 minutes supplémentaires"
echo "   • Vérifiez les règles de sécurité"
echo ""

# 6. Script de test
echo ""
log_info "🧪 Script de test après association:"
echo ""
echo "Une fois l'association effectuée, exécutez:"
echo ""
echo "curl -I http://$NEW_IP"
echo "curl -I -k https://$NEW_IP"
echo ""

# 7. Informations de débogage
echo ""
log_info "🔧 Informations de débogage:"
echo ""
echo "• Service ECS: $SERVICE_NAME"
echo "• Cluster: $CLUSTER_NAME"
echo "• Interface réseau: $NETWORK_INTERFACE_ID"
echo "• Elastic IP: $NEW_IP"
echo "• Allocation ID: $ALLOCATION_ID"
echo "• Région: $REGION"
echo ""

# 8. Gestion des erreurs
echo ""
log_warning "⚠️  Si vous obtenez encore l'erreur de permissions:"
echo ""
echo "1️⃣  Vérifiez que vous êtes connecté avec le bon compte AWS"
echo "2️⃣  Vérifiez que vous êtes dans la bonne région ($REGION)"
echo "3️⃣  Contactez l'administrateur AWS pour les permissions"
echo "4️⃣  Utilisez l'IP dynamique actuelle: http://34.242.202.165"
echo ""

log_success "🎯 Instructions complètes fournies !"
echo ""
echo "📋 Résumé:"
echo "   • Elastic IP: $NEW_IP"
echo "   • Interface: $NETWORK_INTERFACE_ID"
echo "   • Console: https://console.aws.amazon.com/ec2/v2/home?region=$REGION#Addresses:"
echo "   • Alternative: https://console.aws.amazon.com/ec2/v2/home?region=$REGION#NetworkInterfaces:"
echo ""
echo "🔗 Après association:"
echo "   • HTTP: http://$NEW_IP"
echo "   • HTTPS: https://$NEW_IP"
