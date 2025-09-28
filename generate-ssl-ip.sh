#!/bin/bash

# Script pour générer un certificat SSL pour l'IP actuelle

set -e

# Configuration
IP_ADDRESS="34.248.52.53"
SSL_DIR="ssl"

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

echo "🔐 Génération d'un certificat SSL pour l'IP $IP_ADDRESS"
echo "====================================================="

# 1. Créer le répertoire SSL s'il n'existe pas
log_info "Création du répertoire SSL..."
mkdir -p $SSL_DIR
log_success "Répertoire SSL créé"

# 2. Générer une clé privée
log_info "Génération de la clé privée..."
openssl genrsa -out $SSL_DIR/key.pem 2048
log_success "Clé privée générée"

# 3. Créer un fichier de configuration pour le certificat
log_info "Création du fichier de configuration SSL..."
cat > $SSL_DIR/ssl.conf << EOF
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
CN=$IP_ADDRESS

[v3_req]
basicConstraints = CA:FALSE
keyUsage = nonRepudiation, digitalSignature, keyEncipherment
subjectAltName = @alt_names

[alt_names]
IP.1 = $IP_ADDRESS
DNS.1 = localhost
EOF

log_success "Fichier de configuration créé"

# 4. Générer le certificat
log_info "Génération du certificat SSL..."
openssl req -new -x509 -key $SSL_DIR/key.pem -out $SSL_DIR/cert.pem -days 365 -config $SSL_DIR/ssl.conf -extensions v3_req
log_success "Certificat SSL généré"

# 5. Vérifier le certificat
log_info "Vérification du certificat..."
openssl x509 -in $SSL_DIR/cert.pem -text -noout | grep -A 5 "Subject Alternative Name"
log_success "Certificat vérifié"

# 6. Afficher les informations du certificat
echo ""
log_info "Informations du certificat SSL:"
echo "   • IP: $IP_ADDRESS"
echo "   • Fichiers: $SSL_DIR/cert.pem, $SSL_DIR/key.pem"
echo "   • Durée: 365 jours"
echo "   • Algorithme: RSA 2048"
echo ""

log_success "Certificat SSL généré avec succès !"
echo ""
echo "📋 Prochaines étapes:"
echo "   1. Reconstruire l'image Docker Nginx"
echo "   2. Redéployer l'application"
echo "   3. Tester l'accès HTTPS"
echo ""
echo "🛠️  Commandes pour redéployer:"
echo "   docker build -f Dockerfile.nginx -t arammath-nginx ."
echo "   docker tag arammath-nginx:latest 851357740092.dkr.ecr.eu-west-1.amazonaws.com/arammath-nginx:latest"
echo "   docker push 851357740092.dkr.ecr.eu-west-1.amazonaws.com/arammath-nginx:latest"
echo "   aws ecs update-service --cluster arammath-cluster --service arammath-elastic-ip-service --force-new-deployment --region eu-west-1"
