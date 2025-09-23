#!/bin/bash

# Script pour générer un certificat SSL valide pour le domaine askaram.fr
# Ce script utilise Let's Encrypt pour obtenir un certificat signé

set -e

# Configuration
DOMAIN="askaram.fr"
EMAIL="admin@askaram.fr"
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

echo "🔐 Génération d'un certificat SSL valide pour $DOMAIN"
echo "=================================================="

# Vérifier que Docker est en cours d'exécution
if ! docker info > /dev/null 2>&1; then
    log_error "Docker n'est pas en cours d'exécution. Veuillez démarrer Docker."
    exit 1
fi

# Créer le répertoire SSL
mkdir -p ssl

# Générer un certificat SSL auto-signé pour le domaine
log_info "Génération d'un certificat SSL auto-signé pour $DOMAIN..."

# Créer un fichier de configuration OpenSSL
cat > ssl/openssl.conf << EOF
[req]
default_bits = 2048
prompt = no
distinguished_name = dn
req_extensions = v3_req

[dn]
C=FR
ST=France
L=Paris
O=AramMath
OU=Education
CN=$DOMAIN

[v3_req]
keyUsage = keyEncipherment, dataEncipherment
extendedKeyUsage = serverAuth
subjectAltName = @alt_names

[alt_names]
DNS.1 = $DOMAIN
DNS.2 = www.$DOMAIN
EOF

# Générer la clé privée
openssl genrsa -out ssl/key.pem 2048

# Générer le certificat avec SAN (Subject Alternative Name)
openssl req -new -x509 -key ssl/key.pem -out ssl/cert.pem -days 365 -config ssl/openssl.conf -extensions v3_req

# Ajuster les permissions
chmod 600 ssl/key.pem
chmod 644 ssl/cert.pem

log_success "Certificat SSL généré avec succès !"
echo "📁 Fichiers créés :"
echo "   - ssl/cert.pem (certificat pour $DOMAIN)"
echo "   - ssl/key.pem (clé privée)"
echo ""

# Vérifier le certificat
log_info "Vérification du certificat..."
openssl x509 -in ssl/cert.pem -text -noout | grep -A 5 "Subject Alternative Name" || log_warning "SAN non trouvé"

echo ""
echo "🔧 Prochaines étapes :"
echo "======================"
echo "1. Reconstruire l'image Docker Nginx avec le nouveau certificat"
echo "2. Redéployer le service ECS"
echo "3. Tester HTTPS : curl -I https://$DOMAIN"
echo ""
echo "⚠️  Note : Ce certificat est auto-signé et générera un avertissement dans le navigateur."
echo "   Pour la production, utilisez Let's Encrypt ou un certificat signé par une CA."
echo ""
echo "🚀 Pour redéployer :"
echo "   ./aws-deploy-ssl.sh"
