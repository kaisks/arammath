#!/bin/bash
# Script pour corriger la connexion MongoDB sur le serveur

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

REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

# Trouver le répertoire de l'application
APP_DIR=""
for dir in /opt/docker-apps/arammath ~/docker-apps/arammath ~/arammath; do
    if [ -d "$dir" ] && [ -f "$dir/docker-compose.yml" ]; then
        APP_DIR="$dir"
        break
    fi
done

if [ -z "$APP_DIR" ]; then
    echo "❌ Répertoire de l'application non trouvé"
    exit 1
fi

cd "$APP_DIR"
echo "📁 Répertoire: $APP_DIR"

# Déterminer la commande Docker
if docker ps &>/dev/null; then
    DOCKER_CMD="docker"
    DOCKER_COMPOSE_CMD="docker compose"
else
    DOCKER_CMD="sudo docker"
    DOCKER_COMPOSE_CMD="sudo docker compose"
fi

# Obtenir l'IP de la passerelle Docker
echo "🔍 Détection de l'IP de la passerelle Docker..."
HOST_IP=$($DOCKER_CMD network inspect bridge 2>/dev/null | grep -A 10 '"IPAM"' | grep '"Gateway"' | head -1 | sed 's/.*"Gateway": "\([^"]*\)".*/\1/' | tr -d '"' | tr -d ',' | xargs)

if [ -z "$HOST_IP" ] || [ "$HOST_IP" = "null" ]; then
    HOST_IP=$(ip route | grep default | awk '{print $3}' | head -1)
fi

if [ -z "$HOST_IP" ]; then
    HOST_IP="172.17.0.1"
fi

echo "✅ IP de la passerelle Docker: $HOST_IP"

# MONGO_URI avec l'IP de l'hôte
MONGO_URI="mongodb://aram:Ar%40m2026%21G@${HOST_IP}:27017/aramath"
echo "🔍 MONGO_URI: $MONGO_URI"

# Arrêter le conteneur
echo "🛑 Arrêt du conteneur..."
$DOCKER_COMPOSE_CMD down

# Mettre à jour docker-compose.yml
echo "📝 Mise à jour de docker-compose.yml..."
cat > docker-compose.yml << COMPOSE_EOF
version: '3.8'

services:
  arammath:
    image: arammath:latest
    container_name: arammath
    restart: unless-stopped
    ports:
      - "80:80"
    environment:
      - NODE_ENV=production
      - FLASK_APP=app.py
      - FLASK_ENV=production
      - FLASK_RUN_HOST=0.0.0.0
      - PORT=80
      - MONGO_URI=${MONGO_URI}
      - ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY:-}
    volumes:
      - ./data:/app/data
      - ./logs:/app/logs
    extra_hosts:
      - "host.docker.internal:host-gateway"
    networks:
      - arammath-network
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:80/').read()"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s

networks:
  arammath-network:
    driver: bridge
COMPOSE_EOF

# Mettre à jour .env
echo "📝 Mise à jour de .env..."
cat > .env << ENV_EOF
NODE_ENV=production
FLASK_APP=app.py
FLASK_ENV=production
FLASK_RUN_HOST=0.0.0.0
PORT=80
MONGO_URI=${MONGO_URI}
ANTHROPIC_API_KEY=${ANTHROPIC_API_KEY:-}
ENV_EOF

# Redémarrer le conteneur
echo "🚀 Redémarrage du conteneur..."
$DOCKER_COMPOSE_CMD up -d

# Attendre un peu
sleep 5

# Vérifier les logs
echo ""
echo "=== Logs du conteneur ==="
$DOCKER_COMPOSE_CMD logs --tail=30

# Vérifier le statut
echo ""
echo "=== Statut du conteneur ==="
$DOCKER_COMPOSE_CMD ps

echo ""
echo "✅ Configuration mise à jour avec MONGO_URI: $MONGO_URI"
ENDOFSCRIPT
)

log_info "Correction de la connexion MongoDB sur le serveur..."
echo "$REMOTE_SCRIPT" | eval $SSH_CMD "bash -c 'cat > /tmp/fix-mongo.sh && chmod +x /tmp/fix-mongo.sh && bash /tmp/fix-mongo.sh'"
