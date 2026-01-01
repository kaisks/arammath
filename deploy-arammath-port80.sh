#!/bin/bash
################################################################################
# Script : deploy-arammath-port80.sh
# Description : Déploiement automatisé d'Arammath sur le serveur en port 80
# Auteur : Automatisation
# Date : $(date +%Y-%m-%d)
################################################################################

set -e

# Couleurs
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
SERVER_IP="87.106.40.167"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"
SSH_USER="admin"
APP_NAME="arammath"
APP_DIR="/opt/docker-apps/arammath"
LOCAL_APP_DIR="/Users/kaisksouri/arammath"
IMAGE_NAME="arammath:latest"
DEPLOY_PORT="80"
CONTAINER_PORT="80"

# Fonctions de logging
log_info() { echo -e "${BLUE}ℹ️  $1${NC}"; }
log_success() { echo -e "${GREEN}✅ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠️  $1${NC}"; }
log_error() { echo -e "${RED}❌ $1${NC}"; }

# Vérifier que le répertoire de l'application existe
if [ ! -d "$LOCAL_APP_DIR" ]; then
    log_error "Le répertoire $LOCAL_APP_DIR n'existe pas"
    exit 1
fi

# Vérifier que Dockerfile existe
if [ ! -f "$LOCAL_APP_DIR/Dockerfile" ]; then
    log_error "Le fichier Dockerfile n'existe pas dans $LOCAL_APP_DIR"
    exit 1
fi

echo ""
log_info "🚀 Déploiement automatisé d'Arammath sur le port 80"
echo "=========================================="
echo "Serveur : $SERVER_IP"
echo "Application : $LOCAL_APP_DIR"
echo "Port : $DEPLOY_PORT"
echo ""

# Fonction pour déterminer la commande SSH
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    "$SSH_USER@$SERVER_IP" "true" >/dev/null 2>&1; then
    SSH_CMD="ssh -o StrictHostKeyChecking=no -i \"$SSH_KEY\" $SSH_USER@$SERVER_IP"
    USE_SSHPASS="0"
    log_success "Connexion SSH testée avec $SSH_USER@$SERVER_IP"
elif command -v sshpass &> /dev/null && \
    sshpass -p "3w5aMH7U" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    root@"$SERVER_IP" "true" >/dev/null 2>&1; then
    SSH_CMD="sshpass -p \"3w5aMH7U\" ssh -o StrictHostKeyChecking=no root@$SERVER_IP"
    SSH_USER="root"
    USE_SSHPASS="1"
    log_success "Connexion SSH testée avec root@$SERVER_IP"
else
    log_error "Impossible de se connecter au serveur"
    exit 1
fi

log_success "Connexion SSH établie avec $SSH_USER@$SERVER_IP"

# Exécuter une commande SSH sans eval (évite les soucis de quoting/pipes)
run_ssh() {
    local remote_cmd="$1"
    if [ "${USE_SSHPASS:-0}" = "1" ]; then
        sshpass -p "3w5aMH7U" ssh -o StrictHostKeyChecking=no root@"$SERVER_IP" "$remote_cmd"
    else
        ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" "$SSH_USER@$SERVER_IP" "$remote_cmd"
    fi
}

# Étape 1 : Construire l'image Docker localement
log_info "Étape 1/6 : Construction de l'image Docker..."
cd "$LOCAL_APP_DIR"

if ! command -v docker &> /dev/null; then
    log_error "Docker n'est pas installé localement"
    log_info "Installez Docker Desktop pour Mac : https://www.docker.com/products/docker-desktop"
    exit 1
fi

log_info "Construction de l'image Docker..."
docker build -t "$IMAGE_NAME" . || {
    log_error "Échec de la construction de l'image Docker"
    exit 1
}
log_success "Image Docker construite : $IMAGE_NAME"

# Étape 2 : Sauvegarder l'image en tar.gz
log_info "Étape 2/6 : Sauvegarde de l'image Docker..."
TEMP_IMAGE_FILE="/tmp/arammath-image.tar.gz"
docker save "$IMAGE_NAME" | gzip > "$TEMP_IMAGE_FILE" || {
    log_error "Échec de la sauvegarde de l'image"
    exit 1
}
IMAGE_SIZE=$(du -h "$TEMP_IMAGE_FILE" | cut -f1)
log_success "Image sauvegardée : $TEMP_IMAGE_FILE ($IMAGE_SIZE)"

# Étape 3 : Transférer l'image sur le serveur
log_info "Étape 3/6 : Transfert de l'image sur le serveur..."
log_info "Cela peut prendre quelques minutes selon la taille de l'image..."

SCP_OPTS=(-o StrictHostKeyChecking=no -o ServerAliveInterval=30 -o ServerAliveCountMax=10 -C)
# Forcer l'ancien protocole SCP (évite certains bugs OpenSSH/SFTP côté serveur)
SCP_LEGACY=(-O)

transfer_image() {
    if [ "${USE_SSHPASS:-0}" = "1" ]; then
        sshpass -p "3w5aMH7U" scp "${SCP_OPTS[@]}" "${SCP_LEGACY[@]}" "$TEMP_IMAGE_FILE" \
            root@"$SERVER_IP":/tmp/arammath-image.tar.gz
    else
        scp "${SCP_OPTS[@]}" "${SCP_LEGACY[@]}" -i "$SSH_KEY" "$TEMP_IMAGE_FILE" \
            "$SSH_USER@$SERVER_IP:/tmp/arammath-image.tar.gz"
    fi
}

TRANSFER_OK=0
for attempt in 1 2 3; do
    if transfer_image; then
        TRANSFER_OK=1
        break
    fi
    log_warning "Transfert échoué (tentative $attempt/3). Nouvelle tentative dans 3s..."
    sleep 3
done

if [ "$TRANSFER_OK" -eq 1 ]; then
    log_success "Image transférée sur le serveur"
    rm -f "$TEMP_IMAGE_FILE"  # Nettoyer le fichier local
else
    log_error "Échec du transfert de l'image après 3 tentatives"
    exit 1
fi

# Étape 4 : Script de déploiement sur le serveur
log_info "Étape 4/6 : Préparation du déploiement sur le serveur..."

# Lire les variables d'environnement locales si disponibles
if [ -f "$LOCAL_APP_DIR/.env" ]; then
    source "$LOCAL_APP_DIR/.env"
    log_info "Variables d'environnement chargées depuis .env"
fi

# Configuration MongoDB du serveur distant (par défaut pour la production)
# Base: aramath, User: aram, Password: Ar@m2026!G
# Les caractères spéciaux dans le mot de passe doivent être encodés: @=%40, !=%21
MONGO_URI_REMOTE="mongodb://aram:Ar%40m2026%21G@localhost:27017/aramath"

# Utiliser MONGO_URI du .env si défini, sinon utiliser la config du serveur distant
# Note: En production, on utilise toujours la config du serveur distant
MONGO_URI_VALUE="${MONGO_URI:-$MONGO_URI_REMOTE}"

# Si MONGO_URI contient encore localhost sans utilisateur, utiliser la config distante
if [[ "$MONGO_URI_VALUE" == *"mongodb://localhost"* ]] && [[ "$MONGO_URI_VALUE" != *"aram:"* ]]; then
    MONGO_URI_VALUE="$MONGO_URI_REMOTE"
    log_info "Utilisation de la configuration MongoDB du serveur distant"
fi

ANTHROPIC_KEY_VALUE="${ANTHROPIC_API_KEY:-}"

log_info "Configuration MongoDB: $MONGO_URI_VALUE"

# Script à exécuter sur le serveur
REMOTE_SCRIPT=$(cat << ENDOFSCRIPT
#!/bin/bash
set -e

APP_NAME="arammath"
IMAGE_NAME="arammath:latest"
DEPLOY_PORT="80"
CONTAINER_PORT="80"

# Vérifier d'abord où nous sommes
CURRENT_USER=\$(whoami)
USER_HOME=\$(eval echo ~\$CURRENT_USER)
echo "🔍 Utilisateur actuel: \$CURRENT_USER"
echo "🔍 Répertoire home: \$USER_HOME"

# Déterminer le répertoire de l'application
# Essayer /opt/docker-apps d'abord, sinon utiliser le répertoire home
if mkdir -p /opt/docker-apps/arammath 2>/dev/null; then
    APP_DIR="/opt/docker-apps/arammath"
    echo "✅ Utilisation de /opt/docker-apps/arammath"
elif sudo -n mkdir -p /opt/docker-apps/arammath 2>/dev/null; then
    APP_DIR="/opt/docker-apps/arammath"
    sudo chown -R \$CURRENT_USER:\$CURRENT_USER "\$APP_DIR" 2>/dev/null || sudo chown -R admin:admin "\$APP_DIR" 2>/dev/null || true
    echo "✅ Utilisation de /opt/docker-apps/arammath (créé avec sudo)"
else
    # Utiliser le répertoire home de l'utilisateur
    APP_DIR="\$USER_HOME/docker-apps/arammath"
    echo "⚠️  Utilisation de \$APP_DIR (pas d'accès à /opt)"
fi

echo "📁 Création du répertoire de l'application: \$APP_DIR"
mkdir -p "\$APP_DIR"
cd "\$APP_DIR"
echo "📂 Répertoire actuel: \$(pwd)"

# Vérifier que Docker est installé
if ! command -v docker &> /dev/null; then
    echo "❌ Docker n'est pas installé"
    echo "Installez Docker d'abord"
    exit 1
fi

# Déterminer la commande Docker à utiliser
if docker ps &>/dev/null; then
    DOCKER_CMD="docker"
    DOCKER_COMPOSE_CMD="docker compose"
else
    echo "⚠️  Docker nécessite sudo, utilisation de sudo docker..."
    DOCKER_CMD="sudo docker"
    DOCKER_COMPOSE_CMD="sudo docker compose"
fi

# Charger l'image Docker
echo "📦 Chargement de l'image Docker..."
echo "🔍 Vérification du fichier /tmp/arammath-image.tar.gz..."
ls -la /tmp/arammath-image.tar.gz 2>&1 || echo "Fichier non trouvé dans /tmp"

if [ -f /tmp/arammath-image.tar.gz ]; then
    echo "📦 Chargement de l'image Docker avec \$DOCKER_CMD..."
    \$DOCKER_CMD load < /tmp/arammath-image.tar.gz
    rm -f /tmp/arammath-image.tar.gz
    echo "✅ Image Docker chargée"
else
    echo "❌ Erreur: /tmp/arammath-image.tar.gz non trouvé"
    echo "Vérification des fichiers dans /tmp:"
    ls -la /tmp/ | grep arammath || echo "Aucun fichier arammath trouvé"
    echo "Vérification du répertoire actuel: \$(pwd)"
    echo "Vérification de l'utilisateur: \$(whoami)"
    exit 1
fi

# Avec network_mode: host, le conteneur peut utiliser localhost directement
# Pas besoin de remplacer localhost par l'IP de la passerelle Docker
echo "✅ Utilisation de network_mode: host - MongoDB accessible via localhost"

# Créer docker-compose.yml avec network_mode: host pour accéder à MongoDB sur localhost
echo "📝 Création du fichier docker-compose.yml avec network_mode: host..."
cat > docker-compose.yml << COMPOSE_EOF
services:
  arammath:
    image: \$IMAGE_NAME
    container_name: arammath
    restart: unless-stopped
    network_mode: host
    environment:
      - NODE_ENV=production
      - FLASK_APP=app.py
      - FLASK_ENV=production
      - FLASK_RUN_HOST=0.0.0.0
      - PORT=\$CONTAINER_PORT
      - MONGO_URI=$MONGO_URI_VALUE
      - ANTHROPIC_API_KEY=$ANTHROPIC_KEY_VALUE
    volumes:
      - ./data:/app/data
      - ./logs:/app/logs
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:\$CONTAINER_PORT/').read()"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
COMPOSE_EOF

# Créer les répertoires nécessaires
mkdir -p data logs

# Créer fichier .env si nécessaire
if [ ! -f .env ]; then
    cat > .env << ENV_EOF
NODE_ENV=production
FLASK_APP=app.py
FLASK_ENV=production
FLASK_RUN_HOST=0.0.0.0
PORT=\$CONTAINER_PORT
MONGO_URI=$MONGO_URI_VALUE
ANTHROPIC_API_KEY=$ANTHROPIC_KEY_VALUE
ENV_EOF
    echo "✅ Fichier .env créé"
fi

# Arrêter les anciens conteneurs
echo "🛑 Arrêt des anciens conteneurs..."
\$DOCKER_COMPOSE_CMD down 2>/dev/null || true

# Démarrer les nouveaux conteneurs
echo "🚀 Démarrage des conteneurs..."
\$DOCKER_COMPOSE_CMD up -d

# Attendre que le conteneur démarre
echo "⏳ Attente du démarrage..."
sleep 10

# Vérifier les conteneurs
echo ""
echo "=== Conteneurs en cours d'exécution ==="
\$DOCKER_COMPOSE_CMD ps

# Vérifier les logs
echo ""
echo "=== Dernières lignes des logs ==="
\$DOCKER_COMPOSE_CMD logs --tail=30

# Ouvrir le port 80 dans UFW
echo ""
echo "🔥 Configuration du firewall..."
if command -v ufw &> /dev/null; then
    sudo ufw allow \$DEPLOY_PORT/tcp comment 'Arammath' 2>/dev/null || true
    echo "✅ Port \$DEPLOY_PORT ouvert dans UFW"
else
    echo "⚠️  UFW n'est pas installé, vérifiez le firewall manuellement"
fi

# S'assurer que l'utilisateur peut utiliser Docker sans sudo (ou utiliser sudo docker)
if ! docker ps &>/dev/null; then
    echo "⚠️  Docker nécessite sudo, utilisation de sudo docker..."
    DOCKER_CMD="sudo docker"
    DOCKER_COMPOSE_CMD="sudo docker compose"
else
    DOCKER_CMD="docker"
    DOCKER_COMPOSE_CMD="docker compose"
fi

# Vérifier que le conteneur fonctionne
echo ""
echo "=== Vérification du conteneur ==="
if \$DOCKER_CMD ps | grep -q arammath; then
    echo "✅ Conteneur arammath est en cours d'exécution"
else
    echo "❌ Le conteneur n'est pas en cours d'exécution"
    echo "Vérifiez les logs : \$DOCKER_COMPOSE_CMD logs"
fi

echo ""
echo "=========================================="
echo "✅ Déploiement terminé !"
echo "=========================================="
echo ""
echo "📁 Répertoire : \$APP_DIR"
echo "🌐 Accès : http://$SERVER_IP:\$DEPLOY_PORT"
echo ""
echo "📋 Commandes utiles :"
echo "   cd \$APP_DIR"
echo "   docker compose ps"
echo "   docker compose logs -f"
echo "   docker compose restart"
echo "   docker compose down"
ENDOFSCRIPT
)

# Étape 5 : Exécuter le script sur le serveur
log_info "Étape 5/6 : Exécution du déploiement sur le serveur..."
# Attendre un peu pour s'assurer que le transfert est terminé
sleep 2
echo "$REMOTE_SCRIPT" | eval $SSH_CMD "bash -c 'cat > /tmp/deploy-arammath-remote.sh && chmod +x /tmp/deploy-arammath-remote.sh && bash /tmp/deploy-arammath-remote.sh'"

if [ $? -eq 0 ]; then
    log_success "Déploiement terminé avec succès"
else
    log_error "Échec du déploiement"
    exit 1
fi

# Étape 6 : Vérification finale
log_info "Étape 6/6 : Vérification finale..."
sleep 5

# Vérifier que le conteneur fonctionne
log_info "Vérification du statut du conteneur..."
CONTAINER_STATUS=$(run_ssh "cd $APP_DIR && (docker ps --filter 'name=arammath' --filter 'status=running' -q 2>/dev/null || sudo docker ps --filter 'name=arammath' --filter 'status=running' -q 2>/dev/null) | grep -q . && echo 'running' || echo 'stopped'" 2>/dev/null)
if [ -z "$CONTAINER_STATUS" ]; then
    CONTAINER_STATUS="stopped"
fi

if [ "$CONTAINER_STATUS" = "running" ]; then
    log_success "Conteneur en cours d'exécution"
else
    log_warning "Le conteneur pourrait ne pas être démarré"
    log_info "Vérifiez les logs avec : ssh -i $SSH_KEY $SSH_USER@$SERVER_IP 'cd $APP_DIR && docker compose logs'"
fi

# Résumé final
echo ""
echo "=========================================="
echo -e "${GREEN}✅ Déploiement automatisé terminé !${NC}"
echo "=========================================="
echo ""
echo "📋 Informations :"
echo "   • Serveur : $SERVER_IP"
echo "   • Application : $APP_NAME"
echo "   • Port : $DEPLOY_PORT"
echo "   • Répertoire : $APP_DIR"
echo ""
echo "🌐 Accès à l'application :"
echo "   http://$SERVER_IP:$DEPLOY_PORT"
echo ""
echo "📋 Commandes utiles :"
echo "   # Se connecter au serveur"
echo "   ssh -i $SSH_KEY $SSH_USER@$SERVER_IP"
echo ""
echo "   # Voir les logs"
echo "   ssh -i $SSH_KEY $SSH_USER@$SERVER_IP 'cd $APP_DIR && docker compose logs -f'"
echo ""
echo "   # Redémarrer l'application"
echo "   ssh -i $SSH_KEY $SSH_USER@$SERVER_IP 'cd $APP_DIR && docker compose restart'"
echo ""
echo "   # Mettre à jour l'application"
echo "   cd $LOCAL_APP_DIR"
echo "   ./deploy-arammath-port80.sh"
echo ""

