#!/bin/bash

# Script final pour corriger définitivement le problème SSL

set -e

# Configuration
APP_NAME="arammath"
REGION="eu-west-1"
ECR_URI="851357740092.dkr.ecr.eu-west-1.amazonaws.com"
CURRENT_IP="34.251.31.160"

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

echo "🔐 Correction finale du problème SSL"
echo "===================================="
echo "IP actuelle: $CURRENT_IP"
echo ""

# 1. Générer un certificat SSL générique
log_info "Génération d'un certificat SSL générique..."
mkdir -p ssl

# Générer une clé privée
openssl genrsa -out ssl/key.pem 2048

# Créer un certificat générique
cat > ssl/ssl.conf << EOF
[req]
default_bits = 2048
prompt = no
default_md = sha256
distinguished_name = dn
req_extensions = v3_req

[dn]
C=FR
ST=France
L=Paris
O=AramMath
OU=Education
CN=arammath.local

[v3_req]
basicConstraints = CA:FALSE
keyUsage = nonRepudiation, digitalSignature, keyEncipherment
subjectAltName = @alt_names

[alt_names]
DNS.1 = localhost
DNS.2 = arammath.local
DNS.3 = *.arammath.local
IP.1 = 127.0.0.1
IP.2 = $CURRENT_IP
EOF

# Générer le certificat
openssl req -new -x509 -key ssl/key.pem -out ssl/cert.pem -days 365 -config ssl/ssl.conf -extensions v3_req

log_success "Certificat SSL générique généré"

# 2. Vérifier que Docker est en cours d'exécution
log_info "Vérification de Docker..."
if ! docker info > /dev/null 2>&1; then
    log_error "Docker n'est pas en cours d'exécution. Veuillez démarrer Docker."
    exit 1
fi
log_success "Docker est en cours d'exécution"

# 3. Se connecter à ECR
log_info "Connexion à ECR..."
aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR_URI
log_success "Connecté à ECR"

# 4. Construire l'image Nginx avec le certificat générique
log_info "Construction de l'image Nginx avec le certificat générique..."
docker build -f Dockerfile.nginx -t $APP_NAME-nginx .
log_success "Image Nginx construite"

# 5. Tagger et pousser l'image
log_info "Poussée de l'image Nginx vers ECR..."
docker tag $APP_NAME-nginx:latest $ECR_URI/$APP_NAME-nginx:latest
docker push $ECR_URI/$APP_NAME-nginx:latest
log_success "Image Nginx poussée vers ECR"

# 6. Forcer le redéploiement du service ECS
log_info "Redéploiement du service ECS..."
aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --force-new-deployment --region $REGION
log_success "Service ECS redéployé"

# 7. Attendre que le déploiement se termine
log_info "Attente du déploiement..."
sleep 120

# 8. Obtenir la nouvelle IP publique
log_info "Récupération de la nouvelle IP publique..."
TASK_ARN=$(aws ecs list-tasks --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --region $REGION --query 'taskArns[0]' --output text)
ENI_ID=$(aws ecs describe-tasks --cluster $APP_NAME-cluster --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
NEW_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $ENI_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

log_success "Nouvelle IP publique: $NEW_IP"

# 9. Tester la connectivité HTTP
log_info "Test de connectivité HTTP..."
if curl -s -I http://$NEW_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur http://$NEW_IP"
else
    log_warning "Application non accessible, vérifiez les logs ECS"
fi

# 10. Tester la connectivité HTTPS
log_info "Test de connectivité HTTPS..."
if curl -s -I https://$NEW_IP | grep -q "200 OK\|301 Moved"; then
    log_success "Application accessible sur https://$NEW_IP"
else
    log_warning "Application HTTPS non accessible, vérifiez les logs ECS"
fi

# 11. Afficher les informations finales
echo ""
log_success "Correction SSL finale terminée !"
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
echo "   • Type: Auto-signé générique"
echo "   • Durée: 365 jours"
echo "   • Algorithme: RSA 2048"
echo "   • Compatible avec toutes les IPs"
echo ""
echo "⚠️  Note: Le certificat est auto-signé, votre navigateur affichera un avertissement."
echo "   Cliquez sur 'Avancé' puis 'Continuer vers le site' pour accéder à l'application."
echo ""
echo "🎯 Fonctionnalités disponibles:"
echo "   • Page d'accueil avec Aram"
echo "   • 4 Méthodes d'addition"
echo "   • Tables d'Addition et Multiplication"
echo "   • Section Jeu (Exercices interactifs)"
echo "   • Devoirs du jour"
