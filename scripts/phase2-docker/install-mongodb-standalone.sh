#!/bin/bash

################################################################################
# Script : install-mongodb-standalone.sh
# Description : Installation MongoDB standalone et création base aramath
# Serveur : 87.106.40.167
# Base de données : aramath
# Utilisateur : aram
# Mot de passe : Ar@m2026!G
################################################################################

set +e

SERVER_IP="87.106.40.167"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"
SSH_USER="admin"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🍃 Installation MongoDB Standalone${NC}"
echo "Serveur : $SERVER_IP"
echo "Base de données : aramath"
echo "Utilisateur : aram"
echo ""

# Vérifier la connexion
echo "📤 Connexion au serveur..."
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    "$SSH_USER@$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion admin réussie"
    SSH_USER="$SSH_USER"
    SSH_HOST="$SERVER_IP"
    SSH_OPTIONS="-o StrictHostKeyChecking=no -i $SSH_KEY"
elif sshpass -p "3w5aMH7U" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    root@"$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion root réussie"
    SSH_USER="root"
    SSH_HOST="$SERVER_IP"
    SSH_OPTIONS="-o StrictHostKeyChecking=no"
    USE_SSHPASS=true
else
    echo -e "${RED}❌ Impossible de se connecter au serveur${NC}"
    exit 1
fi

# Script à exécuter sur le serveur
REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

DB_NAME="aramath"
DB_USER="aram"
DB_PASSWORD="Ar@m2026!G"
MONGO_PORT="27017"

echo -e "${BLUE}🍃 Installation MongoDB Standalone${NC}"
echo ""

# Fonction pour exécuter avec sudo si nécessaire
sudo_cmd() {
    if command -v sudo &> /dev/null && sudo -n true 2>/dev/null; then
        sudo "$@"
    else
        "$@"
    fi
}

# Vérifier si MongoDB est déjà installé
if command -v mongod &> /dev/null; then
    echo -e "${YELLOW}⚠️  MongoDB est déjà installé${NC}"
    MONGO_VERSION=$(mongod --version | head -1)
    echo "Version : $MONGO_VERSION"
    echo ""
    
    # Vérifier si le service est actif
    if systemctl is-active --quiet mongod 2>/dev/null || systemctl is-active --quiet mongodb 2>/dev/null; then
        echo -e "${GREEN}✅ MongoDB est déjà en cours d'exécution${NC}"
        SKIP_INSTALL=true
    else
        echo -e "${YELLOW}⚠️  MongoDB est installé mais n'est pas démarré${NC}"
        SKIP_INSTALL=false
    fi
else
    SKIP_INSTALL=false
fi

# Installation MongoDB si nécessaire
if [ "$SKIP_INSTALL" != "true" ]; then
    echo "📦 Installation de MongoDB..."
    
    # Mise à jour du système
    echo "📦 Mise à jour du système..."
    sudo_cmd apt-get update -qq
    
    # Installer les prérequis
    echo "📦 Installation des prérequis..."
    sudo_cmd apt-get install -y -qq \
        wget \
        curl \
        gnupg \
        ca-certificates \
        software-properties-common
    
    # Ajouter la clé GPG MongoDB
    echo "🔑 Ajout de la clé GPG MongoDB..."
    curl -fsSL https://www.mongodb.org/static/pgp/server-7.0.asc | sudo_cmd gpg --dearmor -o /usr/share/keyrings/mongodb-server-7.0.gpg
    
    # Ajouter le dépôt MongoDB
    echo "📦 Configuration du dépôt MongoDB..."
    echo "deb [ arch=amd64,arm64 signed-by=/usr/share/keyrings/mongodb-server-7.0.gpg ] https://repo.mongodb.org/apt/ubuntu jammy/mongodb-org/7.0 multiverse" | \
        sudo_cmd tee /etc/apt/sources.list.d/mongodb-org-7.0.list > /dev/null
    
    # Installer MongoDB
    echo "🍃 Installation de MongoDB..."
    sudo_cmd apt-get update -qq
    sudo_cmd apt-get install -y -qq mongodb-org
    
    # Démarrer MongoDB
    echo "🚀 Démarrage de MongoDB..."
    sudo_cmd systemctl start mongod
    sudo_cmd systemctl enable mongod
    
    # Attendre que MongoDB démarre
    echo "⏳ Attente du démarrage de MongoDB..."
    sleep 5
    
    # Vérifier le statut
    if sudo_cmd systemctl is-active --quiet mongod; then
        echo -e "${GREEN}✅ MongoDB démarré avec succès${NC}"
    else
        echo -e "${RED}❌ Erreur lors du démarrage de MongoDB${NC}"
        sudo_cmd systemctl status mongod --no-pager | head -10
        exit 1
    fi
fi

# Ouvrir le port MongoDB dans UFW
echo ""
echo "🔥 Configuration du firewall..."
if command -v ufw &> /dev/null; then
    sudo_cmd ufw allow $MONGO_PORT/tcp comment 'MongoDB' 2>/dev/null || true
    echo -e "${GREEN}✅ Port $MONGO_PORT ouvert dans UFW${NC}"
fi

# Attendre que MongoDB soit complètement prêt
echo ""
echo "⏳ Attente que MongoDB soit prêt..."
sleep 3

# Vérifier si un conteneur Docker MongoDB utilise le port 27017
echo ""
echo "🔍 Vérification des conflits de port..."
if sudo_cmd docker ps -a | grep -q "mongo.*27017"; then
    echo -e "${YELLOW}⚠️  Un conteneur Docker MongoDB utilise le port 27017${NC}"
    echo "Arrêt du conteneur Docker MongoDB..."
    sudo_cmd docker ps -a | grep "mongo.*27017" | awk '{print $1}' | xargs -r sudo_cmd docker stop
    sudo_cmd docker ps -a | grep "mongo.*27017" | awk '{print $1}' | xargs -r sudo_cmd docker rm
    echo -e "${GREEN}✅ Conteneur Docker MongoDB arrêté${NC}"
    sleep 2
fi

# Vérifier que MongoDB répond
if ! mongosh --eval "db.adminCommand('ping')" --quiet > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  MongoDB ne répond pas encore, attente supplémentaire...${NC}"
    sleep 5
fi

# Créer la base de données et l'utilisateur
echo ""
echo "📝 Création de la base de données et de l'utilisateur..."

# Exécuter directement le script MongoDB
mongosh --quiet << 'MONGOEOF'
// Basculer vers la base de données admin
use admin

// Créer la base de données aramath
use aramath

// Créer l'utilisateur avec les privilèges
db.createUser({
  user: "aram",
  pwd: "Ar@m2026!G",
  roles: [
    {
      role: "readWrite",
      db: "aramath"
    },
    {
      role: "dbAdmin",
      db: "aramath"
    }
  ]
})

// Vérifier la création
print("✅ Utilisateur créé : aram")
print("✅ Base de données créée : aramath")

// Test de connexion
db.auth("aram", "Ar@m2026!G")
print("✅ Connexion réussie avec l'utilisateur aram")
MONGOEOF

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Base de données et utilisateur créés avec succès${NC}"
else
    echo -e "${RED}❌ Erreur lors de la création de la base de données ou de l'utilisateur${NC}"
    echo "Tentative de création manuelle..."
    
    # Tentative alternative
    mongosh << 'MONGOALTEOF'
use aramath
db.createUser({
  user: "aram",
  pwd: "Ar@m2026!G",
  roles: [
    { role: "readWrite", db: "aramath" },
    { role: "dbAdmin", db: "aramath" }
  ]
})
MONGOALTEOF
fi

# Vérification finale
echo ""
echo "=========================================="
echo "📊 Vérification finale"
echo "=========================================="

# Vérifier le statut de MongoDB
echo ""
echo "📋 Statut de MongoDB :"
sudo_cmd systemctl status mongod --no-pager | head -5

# Vérifier que le port est en écoute
echo ""
echo "📋 Port MongoDB :"
ss -tlnp | grep :$MONGO_PORT || netstat -tlnp | grep :$MONGO_PORT

# Test de connexion avec l'utilisateur créé
echo ""
echo "📋 Test de connexion :"
mongosh "mongodb://aram:Ar%40m2026%21G@localhost:27017/aramath" --eval "db.runCommand({connectionStatus: 1})" --quiet

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo -e "${GREEN}✅ Installation MongoDB terminée avec succès !${NC}"
    echo "=========================================="
    echo ""
    echo "📋 Informations de connexion :"
    echo "   • Base de données : aramath"
    echo "   • Utilisateur : aram"
    echo "   • Mot de passe : Ar@m2026!G"
    echo "   • Port : 27017"
    echo ""
    echo "📋 URI de connexion :"
    echo "   mongodb://aram:Ar%40m2026%21G@localhost:27017/aramath"
    echo ""
    echo "📋 Commandes utiles :"
    echo "   # Se connecter à MongoDB"
    echo "   mongosh \"mongodb://aram:Ar%40m2026%21G@localhost:27017/aramath\""
    echo ""
    echo "   # Vérifier le statut"
    echo "   sudo systemctl status mongod"
    echo ""
    echo "   # Voir les logs"
    echo "   sudo journalctl -u mongod -f"
else
    echo ""
    echo -e "${RED}❌ Erreur lors du test de connexion${NC}"
    exit 1
fi
ENDOFSCRIPT
)

# Exécuter le script sur le serveur
echo "📝 Exécution du script d'installation sur le serveur..."
if [ "$USE_SSHPASS" = "true" ]; then
    echo "$REMOTE_SCRIPT" | sshpass -p "3w5aMH7U" ssh $SSH_OPTIONS "$SSH_USER@$SSH_HOST" "cat > /tmp/install-mongodb.sh && chmod +x /tmp/install-mongodb.sh && bash /tmp/install-mongodb.sh"
else
    echo "$REMOTE_SCRIPT" | ssh $SSH_OPTIONS "$SSH_USER@$SSH_HOST" "cat > /tmp/install-mongodb.sh && chmod +x /tmp/install-mongodb.sh && bash /tmp/install-mongodb.sh"
fi

EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo -e "${GREEN}✅ Installation MongoDB terminée avec succès !${NC}"
else
    echo -e "${RED}❌ L'installation a rencontré des erreurs${NC}"
fi

exit $EXIT_CODE

