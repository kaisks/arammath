#!/bin/bash

# Script de diagnostic SSL pour AramMath
# Ce script diagnostique les problèmes de connexion HTTPS

set -e

# Configuration
DOMAIN="askaram.fr"
REGION="us-east-1"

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

echo "🔍 Diagnostic SSL pour AramMath"
echo "================================"

# 1. Vérifier la résolution DNS
log_info "1. Vérification DNS..."
DNS_IP=$(nslookup $DOMAIN | grep "Address:" | tail -1 | awk '{print $2}')
if [ -n "$DNS_IP" ]; then
    log_success "DNS résolu: $DOMAIN → $DNS_IP"
else
    log_error "Impossible de résoudre $DOMAIN"
    exit 1
fi

# 2. Tester la connectivité HTTP
log_info "2. Test HTTP (port 80)..."
if curl -s -I http://$DOMAIN | grep -q "200 OK"; then
    log_success "HTTP fonctionne"
else
    log_error "HTTP ne fonctionne pas"
fi

# 3. Tester la connectivité HTTPS
log_info "3. Test HTTPS (port 443)..."
if timeout 10 curl -s -I https://$DOMAIN > /dev/null 2>&1; then
    log_success "HTTPS fonctionne"
else
    log_warning "HTTPS ne fonctionne pas (timeout)"
fi

# 4. Vérifier les Security Groups
log_info "4. Vérification des Security Groups..."
SG_ID=$(aws ec2 describe-security-groups --filters "Name=group-name,Values=arammath-sg" --region $REGION --query 'SecurityGroups[0].GroupId' --output text)
if [ "$SG_ID" != "None" ] && [ -n "$SG_ID" ]; then
    log_success "Security Group trouvé: $SG_ID"
    
    # Vérifier les règles de port 443
    PORT_443_RULE=$(aws ec2 describe-security-groups --group-ids $SG_ID --region $REGION --query 'SecurityGroups[0].IpPermissions[?FromPort==`443`]' --output text)
    if [ -n "$PORT_443_RULE" ]; then
        log_success "Règle port 443 présente"
    else
        log_error "Règle port 443 manquante"
        log_info "Ajout de la règle port 443..."
        aws ec2 authorize-security-group-ingress --group-id $SG_ID --protocol tcp --port 443 --cidr 0.0.0.0/0 --region $REGION
        log_success "Règle port 443 ajoutée"
    fi
else
    log_error "Security Group arammath-sg non trouvé"
fi

# 5. Vérifier le statut ECS
log_info "5. Vérification du service ECS..."
SERVICE_STATUS=$(aws ecs describe-services --cluster arammath-cluster --services arammath-service --region $REGION --query 'services[0].status' --output text)
if [ "$SERVICE_STATUS" = "ACTIVE" ]; then
    log_success "Service ECS actif"
    
    # Vérifier le nombre de tâches en cours
    RUNNING_TASKS=$(aws ecs describe-services --cluster arammath-cluster --services arammath-service --region $REGION --query 'services[0].runningCount' --output text)
    log_info "Tâches en cours: $RUNNING_TASKS"
    
    if [ "$RUNNING_TASKS" -gt 0 ]; then
        log_success "Tâches ECS en cours d'exécution"
    else
        log_warning "Aucune tâche ECS en cours d'exécution"
    fi
else
    log_error "Service ECS non actif: $SERVICE_STATUS"
fi

# 6. Vérifier la task definition
log_info "6. Vérification de la task definition..."
TASK_DEF=$(aws ecs describe-services --cluster arammath-cluster --services arammath-service --region $REGION --query 'services[0].taskDefinition' --output text)
log_info "Task definition: $TASK_DEF"

# Vérifier si c'est la bonne task definition avec SSL
if [[ $TASK_DEF == *"arammath-nginx-task"* ]]; then
    log_success "Task definition Nginx avec SSL utilisée"
else
    log_warning "Task definition Nginx avec SSL non utilisée"
    log_info "Mise à jour vers la task definition SSL..."
    aws ecs update-service --cluster arammath-cluster --service arammath-service --task-definition arammath-nginx-task --region $REGION
    log_success "Service mis à jour vers la task definition SSL"
fi

# 7. Tester la connectivité directe
log_info "7. Test de connectivité directe..."
if timeout 5 telnet $DNS_IP 443 > /dev/null 2>&1; then
    log_success "Port 443 accessible directement"
else
    log_warning "Port 443 non accessible directement"
fi

# 8. Vérifier les logs ECS
log_info "8. Vérification des logs ECS..."
log_info "Logs du service AramMath:"
aws logs describe-log-streams --log-group-name "/ecs/arammath" --region $REGION --order-by LastEventTime --descending --max-items 1 --query 'logStreams[0].logStreamName' --output text 2>/dev/null || log_warning "Aucun log trouvé"

log_info "Logs du service Nginx:"
aws logs describe-log-streams --log-group-name "/ecs/arammath-nginx" --region $REGION --order-by LastEventTime --descending --max-items 1 --query 'logStreams[0].logStreamName' --output text 2>/dev/null || log_warning "Aucun log trouvé"

echo ""
echo "📋 Résumé du diagnostic:"
echo "========================"
echo "• Domaine: $DOMAIN"
echo "• IP: $DNS_IP"
echo "• HTTP: $(curl -s -I http://$DOMAIN | head -1 | cut -d' ' -f2)"
echo "• HTTPS: $(timeout 5 curl -s -I https://$DOMAIN 2>/dev/null | head -1 | cut -d' ' -f2 || echo 'TIMEOUT')"
echo "• Security Group: $SG_ID"
echo "• Service ECS: $SERVICE_STATUS"
echo "• Task Definition: $TASK_DEF"

echo ""
echo "🔧 Actions recommandées:"
echo "======================="
echo "1. Attendre 2-3 minutes que le déploiement ECS se termine"
echo "2. Vérifier que la task definition arammath-nginx-task est utilisée"
echo "3. Vérifier que les certificats SSL sont inclus dans l'image Docker"
echo "4. Tester à nouveau: curl -I https://$DOMAIN"

echo ""
echo "📞 Pour plus d'aide:"
echo "===================="
echo "• Console AWS ECS: https://console.aws.amazon.com/ecs/"
echo "• Logs CloudWatch: https://console.aws.amazon.com/cloudwatch/"
echo "• Documentation SSL: ./SSL_SETUP.md"
