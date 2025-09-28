j'ai #!/bin/bash

# Script pour résoudre le problème de timeout avec l'Elastic IP

set -e

# Configuration
APP_NAME="arammath"
CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service"
REGION="eu-west-1"
ALLOCATION_ID="eipalloc-0a3f9168654ecec73"
NEW_IP="52.211.249.210"
NETWORK_INTERFACE_ID="eni-0a1106a7e0a37195d"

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

echo "🔧 Résolution du problème de timeout avec l'Elastic IP"
echo "======================================================"
echo "IP: $NEW_IP"
echo "Interface: $NETWORK_INTERFACE_ID"
echo "Région: $REGION"
echo ""

# 1. Vérifier l'état actuel
log_info "Vérification de l'état actuel..."

# Vérifier si l'Elastic IP est associée
ASSOCIATION_STATUS=$(aws ec2 describe-addresses --allocation-ids $ALLOCATION_ID --region $REGION --query 'Addresses[0].AssociationId' --output text)
if [ "$ASSOCIATION_STATUS" != "None" ] && [ ! -z "$ASSOCIATION_STATUS" ]; then
    log_success "Elastic IP déjà associée: $ASSOCIATION_STATUS"
    log_info "Test de connectivité..."
    
    # Tester la connectivité
    if curl -I --connect-timeout 10 http://$NEW_IP > /dev/null 2>&1; then
        log_success "HTTP accessible: http://$NEW_IP"
        log_success "Problème résolu ! L'application est accessible."
        exit 0
    else
        log_warning "HTTP non accessible. Vérification des règles de sécurité..."
    fi
else
    log_warning "Elastic IP non associée. Tentative d'association automatique..."
fi

# 2. Vérifier les règles de sécurité
log_info "Vérification des règles de sécurité..."

SECURITY_GROUP_ID=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Groups[0].GroupId' --output text)
log_info "Security Group: $SECURITY_GROUP_ID"

# Vérifier les règles HTTP (port 80)
HTTP_RULE=$(aws ec2 describe-security-groups --group-ids $SECURITY_GROUP_ID --region $REGION --query 'SecurityGroups[0].IpPermissions[?FromPort==`80`]' --output text)
if [ -z "$HTTP_RULE" ]; then
    log_warning "Règle HTTP (port 80) manquante. Ajout..."
    aws ec2 authorize-security-group-ingress --group-id $SECURITY_GROUP_ID --protocol tcp --port 80 --cidr 0.0.0.0/0 --region $REGION
    log_success "Règle HTTP ajoutée"
else
    log_success "Règle HTTP présente"
fi

# Vérifier les règles HTTPS (port 443)
HTTPS_RULE=$(aws ec2 describe-security-groups --group-ids $SECURITY_GROUP_ID --region $REGION --query 'SecurityGroups[0].IpPermissions[?FromPort==`443`]' --output text)
if [ -z "$HTTPS_RULE" ]; then
    log_warning "Règle HTTPS (port 443) manquante. Ajout..."
    aws ec2 authorize-security-group-ingress --group-id $SECURITY_GROUP_ID --protocol tcp --port 443 --cidr 0.0.0.0/0 --region $REGION
    log_success "Règle HTTPS ajoutée"
else
    log_success "Règle HTTPS présente"
fi

# 3. Essayer d'associer l'Elastic IP automatiquement
log_info "Tentative d'association automatique de l'Elastic IP..."

# Désassocier d'abord si nécessaire
aws ec2 disassociate-address --association-id $ASSOCIATION_STATUS --region $REGION 2>/dev/null || true

# Associer l'Elastic IP
aws ec2 associate-address --allocation-id $ALLOCATION_ID --network-interface-id $NETWORK_INTERFACE_ID --region $REGION || {
    log_warning "Association automatique échouée. Instructions manuelles..."
    
    echo ""
    log_info "📋 Instructions pour l'association manuelle:"
    echo ""
    echo "1️⃣  Ouvrez la console AWS EC2:"
    echo "   https://console.aws.amazon.com/ec2/v2/home?region=$REGION#Addresses:"
    echo ""
    echo "2️⃣  Recherchez l'Elastic IP: $NEW_IP"
    echo "3️⃣  Cliquez sur 'Actions' > 'Associate Elastic IP address'"
    echo "4️⃣  Sélectionnez 'Network interface'"
    echo "5️⃣  Choisissez l'interface: $NETWORK_INTERFACE_ID"
    echo "6️⃣  Cliquez sur 'Associate'"
    echo ""
    echo "⏳ Attendez 2-3 minutes après l'association..."
    echo ""
}

# 4. Attendre et tester
log_info "Attente de la propagation des changements..."
sleep 30

# 5. Tester la connectivité
log_info "Test de connectivité HTTP..."
if curl -I --connect-timeout 15 http://$NEW_IP > /dev/null 2>&1; then
    log_success "✅ HTTP accessible: http://$NEW_IP"
    HTTP_OK=true
else
    log_warning "⚠️  HTTP non accessible encore"
    HTTP_OK=false
fi

log_info "Test de connectivité HTTPS..."
if curl -I -k --connect-timeout 15 https://$NEW_IP > /dev/null 2>&1; then
    log_success "✅ HTTPS accessible: https://$NEW_IP"
    HTTPS_OK=true
else
    log_warning "⚠️  HTTPS non accessible encore"
    HTTPS_OK=false
fi

# 6. Résumé final
echo ""
if [ "$HTTP_OK" = true ] || [ "$HTTPS_OK" = true ]; then
    log_success "🎉 Problème de timeout résolu !"
    echo ""
    echo "📋 Résumé de la résolution:"
    echo "   • Elastic IP: $NEW_IP"
    echo "   • Interface: $NETWORK_INTERFACE_ID"
    echo "   • Règles de sécurité: Vérifiées et ajoutées"
    echo "   • Association: En cours ou terminée"
    echo ""
    echo "🔗 Accès à l'application:"
    if [ "$HTTP_OK" = true ]; then
        echo "   • HTTP: http://$NEW_IP ✅"
    fi
    if [ "$HTTPS_OK" = true ]; then
        echo "   • HTTPS: https://$NEW_IP ✅"
    fi
    echo ""
    echo "⚠️  Si l'accès ne fonctionne pas encore:"
    echo "   1. Attendez 2-3 minutes supplémentaires"
    echo "   2. Vérifiez l'association dans la console AWS"
    echo "   3. Testez: curl -I http://$NEW_IP"
else
    log_warning "⚠️  Problème de timeout persistant"
    echo ""
    echo "🔧 Solutions supplémentaires:"
    echo "   1. Vérifiez l'association dans la console AWS"
    echo "   2. Attendez 5-10 minutes pour la propagation"
    echo "   3. Redéployez le service ECS si nécessaire"
    echo ""
    echo "📞 Support: Vérifiez les logs ECS et les règles de sécurité"
fi
