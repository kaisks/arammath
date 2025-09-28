#!/bin/bash

# Script pour associer manuellement l'Elastic IP via la console AWS

set -e

# Configuration
ALLOCATION_ID="eipalloc-0a3f9168654ecec73"
NEW_IP="52.211.249.210"
REGION="eu-west-1"
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service"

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

echo "🔗 Association manuelle de l'Elastic IP pour AramMath"
echo "====================================================="
echo "IP: $NEW_IP"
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

# 2. Afficher les instructions détaillées
echo ""
log_info "📋 Instructions pour l'association manuelle de l'Elastic IP:"
echo ""
echo "1️⃣  Ouvrez la console AWS EC2:"
echo "   https://console.aws.amazon.com/ec2/v2/home?region=$REGION#Addresses:"
echo ""
echo "2️⃣  Recherchez l'Elastic IP:"
echo "   • IP: $NEW_IP"
echo "   • Allocation ID: $ALLOCATION_ID"
echo "   • Statut: Non associée"
echo ""
echo "3️⃣  Sélectionnez l'Elastic IP et cliquez sur 'Actions' > 'Associate Elastic IP address'"
echo ""
echo "4️⃣  Dans la fenêtre d'association:"
echo "   • Sélectionnez 'Network interface'"
echo "   • Choisissez l'interface: $NETWORK_INTERFACE_ID"
echo "   • Cliquez sur 'Associate'"
echo ""
echo "5️⃣  Vérifiez l'association:"
echo "   • L'IP devrait passer de 'Non associée' à 'Associée'"
echo "   • L'interface réseau devrait être: $NETWORK_INTERFACE_ID"
echo ""

# 3. Attendre l'association manuelle
log_info "⏳ En attente de l'association manuelle..."
echo "   Une fois l'association effectuée, appuyez sur Entrée pour continuer..."
read -p "   Appuyez sur Entrée quand l'association est terminée... "

# 4. Vérifier l'association
log_info "Vérification de l'association..."

ASSOCIATION_STATUS=$(aws ec2 describe-addresses --allocation-ids $ALLOCATION_ID --region $REGION --query 'Addresses[0].AssociationId' --output text)
if [ "$ASSOCIATION_STATUS" != "None" ] && [ ! -z "$ASSOCIATION_STATUS" ]; then
    log_success "Elastic IP associée avec succès !"
    log_success "Association ID: $ASSOCIATION_STATUS"
    
    # 5. Tester la connectivité
    log_info "Test de connectivité HTTP..."
    if curl -I --connect-timeout 10 http://$NEW_IP > /dev/null 2>&1; then
        log_success "HTTP accessible: http://$NEW_IP"
    else
        log_warning "HTTP non accessible encore. Attendez 1-2 minutes."
    fi
    
    log_info "Test de connectivité HTTPS..."
    if curl -I -k --connect-timeout 10 https://$NEW_IP > /dev/null 2>&1; then
        log_success "HTTPS accessible: https://$NEW_IP"
    else
        log_warning "HTTPS non accessible encore. Attendez 1-2 minutes."
    fi
    
    echo ""
    log_success "🎉 Configuration de l'Elastic IP terminée !"
    echo ""
    echo "📋 Résumé final:"
    echo "   • Elastic IP: $NEW_IP"
    echo "   • Association ID: $ASSOCIATION_STATUS"
    echo "   • Interface réseau: $NETWORK_INTERFACE_ID"
    echo "   • Statut: Associée"
    echo ""
    echo "🔗 Accès à l'application:"
    echo "   • HTTP: http://$NEW_IP"
    echo "   • HTTPS: https://$NEW_IP"
    echo ""
    echo "⚠️  Note: L'IP est maintenant fixe et ne changera plus !"
    
else
    log_error "L'Elastic IP n'est pas encore associée."
    log_info "Vérifiez dans la console AWS que l'association a été effectuée."
    exit 1
fi
