#!/bin/bash

# Script pour obtenir l'IP actuelle et tester la connectivité

set -e

# Configuration
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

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

echo "🔍 Diagnostic de la connectivité AramMath"
echo "========================================"
echo "Service: $SERVICE_NAME"
echo "Région: $REGION"
echo ""

# 1. Obtenir l'IP publique actuelle
log_info "Récupération de l'IP publique actuelle..."

# Obtenir l'ARN de la tâche
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
if [ "$TASK_ARN" = "None" ] || [ -z "$TASK_ARN" ]; then
    log_error "Aucune tâche trouvée pour le service $SERVICE_NAME"
    exit 1
fi

log_success "Tâche trouvée: $TASK_ARN"

# Obtenir l'interface réseau
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
log_success "Interface réseau: $NETWORK_INTERFACE_ID"

# Obtenir l'IP publique via l'interface réseau
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)
if [ "$PUBLIC_IP" = "None" ] || [ -z "$PUBLIC_IP" ]; then
    log_warning "Aucune IP publique trouvée pour l'interface $NETWORK_INTERFACE_ID"
    
    # Essayer d'obtenir l'IP via l'interface réseau directement
    PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].PrivateIpAddress' --output text)
    log_info "IP privée: $PUBLIC_IP"
    
    # Obtenir l'IP publique via l'instance associée
    INSTANCE_ID=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Attachment.InstanceId' --output text)
    if [ "$INSTANCE_ID" != "None" ] && [ ! -z "$INSTANCE_ID" ]; then
        PUBLIC_IP=$(aws ec2 describe-instances --instance-ids $INSTANCE_ID --region $REGION --query 'Reservations[0].Instances[0].PublicIpAddress' --output text)
        log_success "IP publique via instance: $PUBLIC_IP"
    else
        log_warning "Pas d'instance associée. Utilisation de l'IP privée pour les tests."
    fi
else
    log_success "IP publique trouvée: $PUBLIC_IP"
fi

# 2. Tester la connectivité HTTP
echo ""
log_info "Test de connectivité HTTP sur $PUBLIC_IP..."

if curl -I --connect-timeout 10 http://$PUBLIC_IP > /dev/null 2>&1; then
    log_success "✅ HTTP accessible: http://$PUBLIC_IP"
    HTTP_OK=true
else
    log_warning "⚠️  HTTP non accessible sur $PUBLIC_IP"
    HTTP_OK=false
fi

# 3. Tester la connectivité HTTPS
log_info "Test de connectivité HTTPS sur $PUBLIC_IP..."

if curl -I -k --connect-timeout 10 https://$PUBLIC_IP > /dev/null 2>&1; then
    log_success "✅ HTTPS accessible: https://$PUBLIC_IP"
    HTTPS_OK=true
else
    log_warning "⚠️  HTTPS non accessible sur $PUBLIC_IP"
    HTTPS_OK=false
fi

# 4. Tester avec curl détaillé
echo ""
log_info "Test détaillé avec curl..."

echo "Test HTTP:"
curl -v --connect-timeout 10 http://$PUBLIC_IP 2>&1 | head -20 || log_warning "HTTP test failed"

echo ""
echo "Test HTTPS:"
curl -v -k --connect-timeout 10 https://$PUBLIC_IP 2>&1 | head -20 || log_warning "HTTPS test failed"

# 5. Vérifier l'état de l'Elastic IP
echo ""
log_info "Vérification de l'état de l'Elastic IP..."

ELASTIC_IP_STATUS=$(aws ec2 describe-addresses --allocation-ids eipalloc-0a3f9168654ecec73 --region $REGION --query 'Addresses[0].AssociationId' --output text)
if [ "$ELASTIC_IP_STATUS" != "None" ] && [ ! -z "$ELASTIC_IP_STATUS" ]; then
    log_success "Elastic IP associée: $ELASTIC_IP_STATUS"
    ELASTIC_IP_ASSOCIATED=true
else
    log_warning "Elastic IP non associée"
    ELASTIC_IP_ASSOCIATED=false
fi

# 6. Résumé final
echo ""
echo "📋 Résumé du diagnostic:"
echo "   • Service ECS: $SERVICE_NAME"
echo "   • Interface réseau: $NETWORK_INTERFACE_ID"
echo "   • IP actuelle: $PUBLIC_IP"
echo "   • Elastic IP: $ELASTIC_IP_ASSOCIATED"
echo ""

if [ "$HTTP_OK" = true ] || [ "$HTTPS_OK" = true ]; then
    log_success "🎉 Application accessible !"
    echo ""
    echo "🔗 Accès à l'application:"
    if [ "$HTTP_OK" = true ]; then
        echo "   • HTTP: http://$PUBLIC_IP ✅"
    fi
    if [ "$HTTPS_OK" = true ]; then
        echo "   • HTTPS: https://$PUBLIC_IP ✅"
    fi
    echo ""
    if [ "$ELASTIC_IP_ASSOCIATED" = false ]; then
        log_warning "⚠️  L'Elastic IP n'est pas encore associée"
        log_info "L'application fonctionne avec l'IP dynamique actuelle"
    fi
else
    log_error "❌ Application non accessible"
    echo ""
    echo "🔧 Solutions possibles:"
    echo "   1. Vérifiez les règles de sécurité"
    echo "   2. Attendez la propagation DNS"
    echo "   3. Redéployez le service"
    echo "   4. Vérifiez les logs ECS"
fi
