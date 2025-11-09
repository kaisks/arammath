#!/bin/bash
# Script pour utiliser network_mode: host pour MongoDB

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

# Déterminer la commande SSH
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    "$SSH_USER@$SERVER_IP" "true" >/dev/null 2>&1; then
    SSH_CMD="ssh -o StrictHostKeyChecking=no -i \"$SSH_KEY\" $SSH_USER@$SERVER_IP"
elif command -v sshpass &> /dev/null && \
    sshpass -p "3w5aMH7U" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    root@"$SERVER_IP" "true" >/dev/null 2>&1; then
    SSH_CMD="sshpass -p \"3w5aMH7U\" ssh -o StrictHostKeyChecking=no root@$SERVER_IP"
    SSH_USER="root"
fi

REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

APP_DIR=""
for dir in /opt/docker-apps/arammath ~/docker-apps/arammath ~/arammath; do
    if [ -d "$dir" ] && [ -f "$dir/docker-compose.yml" ]; then
        APP_DIR="$dir"
        break
    fi
done

cd "$APP_DIR"
echo "📁 Répertoire: $APP_DIR"

if docker ps &>/dev/null; then
    DOCKER_CMD="docker"
    DOCKER_COMPOSE_CMD="docker compose"
else
    DOCKER_CMD="sudo docker"
    DOCKER_COMPOSE_CMD="sudo docker compose"
fi

# Arrêter le conteneur
echo "🛑 Arrêt du conteneur..."
$DOCKER_COMPOSE_CMD down

# MONGO_URI avec localhost (fonctionnera avec network_mode: host)
MONGO_URI="mongodb://aram:Ar%40m2026%21G@localhost:27017/aramath"
echo "🔍 MONGO_URI: $MONGO_URI"

# Créer docker-compose.yml avec network_mode: host
echo "📝 Création de docker-compose.yml avec network_mode: host..."
cat > docker-compose.yml << COMPOSE_EOF
services:
  arammath:
    image: arammath:latest
    container_name: arammath
    restart: unless-stopped
    network_mode: host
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
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://localhost:80/').read()"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
COMPOSE_EOF

# Mettre à jour .env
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
echo "🚀 Redémarrage du conteneur avec network_mode: host..."
$DOCKER_COMPOSE_CMD up -d

sleep 5

echo ""
echo "=== Logs du conteneur ==="
$DOCKER_COMPOSE_CMD logs --tail=30

echo ""
echo "=== Statut ==="
$DOCKER_COMPOSE_CMD ps

echo ""
echo "✅ Configuration mise à jour avec network_mode: host"
ENDOFSCRIPT
)

log_info "Configuration avec network_mode: host..."
echo "$REMOTE_SCRIPT" | eval $SSH_CMD "bash -c 'cat > /tmp/fix-host-network.sh && chmod +x /tmp/fix-host-network.sh && bash /tmp/fix-host-network.sh'"
