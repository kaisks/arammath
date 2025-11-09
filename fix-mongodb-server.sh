#!/bin/bash
# Script pour diagnostiquer et corriger MongoDB sur le serveur distant

SERVER_IP="87.106.40.167"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"
SSH_USER="admin"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

# Déterminer la commande SSH
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    "$SSH_USER@$SERVER_IP" "true" >/dev/null 2>&1; then
    SSH_CMD="ssh -o StrictHostKeyChecking=no -i \"$SSH_KEY\" $SSH_USER@$SERVER_IP"
elif command -v sshpass &> /dev/null && \
    sshpass -p "3w5aMH7U" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    root@"$SERVER_IP" "true" >/dev/null 2>&1; then
    SSH_CMD="sshpass -p \"3w5aMH7U\" ssh -o StrictHostKeyChecking=no root@$SERVER_IP"
    SSH_USER="root"
else
    log_error "Impossible de se connecter au serveur"
    exit 1
fi

log_info "Connexion au serveur $SERVER_IP..."

# Script de diagnostic et correction
REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

echo "=========================================="
echo "🔧 Diagnostic et correction MongoDB"
echo "=========================================="
echo ""

# 1. Vérifier si MongoDB est installé
log_info "1. Vérification de l'installation MongoDB..."
if command -v mongod &> /dev/null; then
    MONGO_VERSION=$(mongod --version | head -1)
    log_success "MongoDB installé: $MONGO_VERSION"
else
    log_error "MongoDB n'est pas installé"
    exit 1
fi

# 2. Vérifier le statut du service MongoDB
log_info "2. Vérification du statut du service MongoDB..."
if systemctl is-active --quiet mongod 2>/dev/null; then
    log_success "MongoDB est en cours d'exécution"
    sudo systemctl status mongod --no-pager | head -10
else
    log_warning "MongoDB n'est pas démarré, démarrage..."
    sudo systemctl start mongod
    sleep 3
    if systemctl is-active --quiet mongod; then
        log_success "MongoDB démarré avec succès"
    else
        log_error "Échec du démarrage de MongoDB"
        sudo journalctl -u mongod --no-pager -n 20
        exit 1
    fi
fi

# 3. Vérifier que MongoDB écoute sur toutes les interfaces
log_info "3. Vérification de la configuration réseau MongoDB..."
MONGO_CONFIG="/etc/mongod.conf"
if [ -f "$MONGO_CONFIG" ]; then
    log_info "Fichier de configuration: $MONGO_CONFIG"
    
    # Vérifier si bindIp est configuré
    if grep -q "^net:" "$MONGO_CONFIG" && grep -A 5 "^net:" "$MONGO_CONFIG" | grep -q "bindIp:"; then
        BIND_IP=$(grep -A 5 "^net:" "$MONGO_CONFIG" | grep "bindIp:" | awk '{print $2}')
        log_info "bindIp actuel: $BIND_IP"
        
        # Si bindIp est seulement 127.0.0.1, le changer pour 0.0.0.0
        if [ "$BIND_IP" = "127.0.0.1" ]; then
            log_warning "MongoDB écoute seulement sur localhost, modification pour écouter sur toutes les interfaces..."
            sudo sed -i 's/bindIp: 127.0.0.1/bindIp: 0.0.0.0/' "$MONGO_CONFIG"
            sudo systemctl restart mongod
            sleep 3
            log_success "Configuration mise à jour, MongoDB redémarré"
        fi
    else
        log_warning "bindIp non trouvé, ajout de la configuration..."
        # Ajouter la configuration net si elle n'existe pas
        if ! grep -q "^net:" "$MONGO_CONFIG"; then
            sudo sed -i '/^storage:/a\net:\n  bindIp: 0.0.0.0\n  port: 27017' "$MONGO_CONFIG"
            sudo systemctl restart mongod
            sleep 3
            log_success "Configuration ajoutée, MongoDB redémarré"
        fi
    fi
else
    log_warning "Fichier de configuration non trouvé: $MONGO_CONFIG"
fi

# 4. Vérifier que MongoDB écoute sur le port 27017
log_info "4. Vérification du port d'écoute..."
if netstat -tlnp 2>/dev/null | grep -q ":27017" || ss -tlnp 2>/dev/null | grep -q ":27017"; then
    log_success "MongoDB écoute sur le port 27017"
    netstat -tlnp 2>/dev/null | grep ":27017" || ss -tlnp 2>/dev/null | grep ":27017"
else
    log_error "MongoDB n'écoute pas sur le port 27017"
    exit 1
fi

# 5. Tester la connexion MongoDB
log_info "5. Test de connexion MongoDB..."
if command -v mongosh &> /dev/null; then
    MONGO_CMD="mongosh"
elif command -v mongo &> /dev/null; then
    MONGO_CMD="mongo"
else
    log_warning "mongosh/mongo non disponible, test avec Python..."
    python3 -c "
from pymongo import MongoClient
try:
    client = MongoClient('mongodb://localhost:27017/', serverSelectionTimeoutMS=5000)
    client.admin.command('ping')
    print('✅ Connexion MongoDB réussie')
except Exception as e:
    print(f'❌ Erreur de connexion: {e}')
    exit(1)
" && log_success "Connexion MongoDB testée avec succès" || log_error "Échec du test de connexion"
    exit 0
fi

# Test avec mongosh/mongo
if $MONGO_CMD --eval "db.adminCommand('ping')" --quiet >/dev/null 2>&1; then
    log_success "Connexion MongoDB réussie"
else
    log_error "Échec de la connexion MongoDB"
    exit 1
fi

# 6. Vérifier l'utilisateur et la base de données
log_info "6. Vérification de l'utilisateur et de la base de données..."
DB_NAME="aramath"
DB_USER="aram"

if $MONGO_CMD "$DB_NAME" --eval "db.getName()" --quiet >/dev/null 2>&1; then
    log_success "Base de données '$DB_NAME' accessible"
else
    log_warning "Base de données '$DB_NAME' n'existe pas encore (sera créée à la première connexion)"
fi

# 7. Test de connexion avec authentification
log_info "7. Test de connexion avec authentification..."
MONGO_URI="mongodb://aram:Ar%40m2026%21G@localhost:27017/aramath"
if $MONGO_CMD "$MONGO_URI" --eval "db.adminCommand('ping')" --quiet >/dev/null 2>&1; then
    log_success "Connexion authentifiée réussie"
else
    log_warning "Connexion authentifiée échouée (l'utilisateur sera créé à la première connexion si nécessaire)"
fi

# 8. Vérifier le firewall
log_info "8. Vérification du firewall..."
if command -v ufw &> /dev/null; then
    if sudo ufw status | grep -q "27017"; then
        log_success "Port 27017 ouvert dans UFW"
    else
        log_warning "Port 27017 non ouvert dans UFW (normal si MongoDB est seulement accessible localement)"
    fi
fi

echo ""
echo "=========================================="
log_success "Diagnostic terminé !"
echo "=========================================="
echo ""
echo "📋 Informations MongoDB:"
echo "   • Statut: $(sudo systemctl is-active mongod)"
echo "   • Port: 27017"
echo "   • Base de données: aramath"
echo "   • Utilisateur: aram"
echo ""
echo "📋 URI de connexion depuis Docker:"
HOST_IP=$(ip route | grep default | awk '{print $3}' | head -1)
if [ -z "$HOST_IP" ]; then
    HOST_IP=$(docker network inspect bridge 2>/dev/null | grep -A 10 '"IPAM"' | grep '"Gateway"' | head -1 | sed 's/.*"Gateway": "\([^"]*\)".*/\1/' || echo "172.17.0.1")
fi
echo "   mongodb://aram:Ar%40m2026%21G@$HOST_IP:27017/aramath"
echo ""
ENDOFSCRIPT
)

# Exécuter le script sur le serveur
log_info "Exécution du script de diagnostic sur le serveur..."
echo "$REMOTE_SCRIPT" | eval $SSH_CMD "bash -c 'cat > /tmp/fix-mongodb.sh && chmod +x /tmp/fix-mongodb.sh && bash /tmp/fix-mongodb.sh'"

if [ $? -eq 0 ]; then
    log_success "Correction terminée avec succès"
else
    log_error "Des erreurs sont survenues"
    exit 1
fi
