#!/bin/bash

################################################################################
# Script : redeploy-arammath.sh
# Description : Redéploiement de la nouvelle version d'Arammath
# Serveur : 87.106.40.167
# Utilisateur : admin
################################################################################

set +e

SERVER_IP="87.106.40.167"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"
NEW_USER="admin"
APP_NAME="arammath"
APP_DIR="/opt/docker-apps/arammath"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🔄 Redéploiement Arammath - Nouvelle Version${NC}"
echo "Serveur : $SERVER_IP"
echo ""

# Vérifier la connexion
echo "📤 Connexion au serveur..."
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    "$NEW_USER@$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion admin réussie"
    SSH_USER="$NEW_USER"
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
    echo "Vérifiez que SSH est accessible"
    exit 1
fi

# Script de redéploiement à exécuter sur le serveur
REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

APP_NAME="arammath"
APP_DIR="/opt/docker-apps/arammath"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}🔄 Redéploiement de la nouvelle version${NC}"
echo ""

COMPOSE_FILE="$APP_DIR/docker-compose.yml"

# Vérifier que le répertoire existe
if [ ! -d "$APP_DIR" ]; then
    echo -e "${RED}❌ Le répertoire $APP_DIR n'existe pas${NC}"
    echo "Liste du contenu de /opt/docker-apps/ :"
    ls -la /opt/docker-apps/ 2>&1 || echo "Répertoire /opt/docker-apps/ n'existe pas"
    exit 1
fi

# Vérifier que le fichier docker-compose.yml existe
if [ ! -f "$COMPOSE_FILE" ]; then
    echo -e "${RED}❌ Le fichier docker-compose.yml n'existe pas dans $APP_DIR${NC}"
    exit 1
fi

# Fonction pour exécuter docker compose avec le chemin absolu
docker_compose() {
    (cd "$APP_DIR" && sudo docker compose -f "$COMPOSE_FILE" "$@")
}

# Vérifier que le fichier existe en testant la commande config
CONFIG_OUTPUT=$(docker_compose config 2>&1)
CONFIG_EXIT=$?

if [ $CONFIG_EXIT -ne 0 ]; then
    echo -e "${RED}❌ Impossible d'accéder à docker-compose.yml dans $APP_DIR${NC}"
    echo "Erreur: $CONFIG_OUTPUT"
    exit 1
fi

# Afficher la version actuelle
echo "📋 Configuration actuelle :"
echo "---"
docker_compose config 2>/dev/null | grep -A 2 "image:" || echo "⚠️ Impossible de lire la configuration"
echo "---"
echo ""

# Arrêter les conteneurs existants
echo "🛑 Arrêt des conteneurs existants..."
docker_compose down

# Télécharger la nouvelle version de l'image (si disponible dans un registry)
echo ""
echo "📥 Téléchargement de la nouvelle version de l'image..."
PULL_OUTPUT=$(docker_compose pull 2>&1)
PULL_EXIT=$?

if [ $PULL_EXIT -ne 0 ]; then
    if echo "$PULL_OUTPUT" | grep -q "access denied\|repository does not exist"; then
        echo -e "${YELLOW}⚠️ Image locale ou registry privé - utilisation de l'image locale${NC}"
    else
        echo -e "${YELLOW}⚠️ Pull échoué - utilisation de l'image locale${NC}"
    fi
else
    echo "✅ Image mise à jour"
fi

# Redémarrer les conteneurs avec la nouvelle version
echo ""
echo "🚀 Démarrage des conteneurs avec la nouvelle version..."
docker_compose up -d

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Erreur lors du démarrage des conteneurs${NC}"
    exit 1
fi

# Attendre un peu pour que les conteneurs démarrent
echo ""
echo "⏳ Attente du démarrage des conteneurs..."
sleep 5

# Vérifier le statut des conteneurs
echo ""
echo "=========================================="
echo "📊 Statut des conteneurs"
echo "=========================================="
docker_compose ps

# Afficher les logs récents
echo ""
echo "=========================================="
echo "📋 Dernières lignes des logs"
echo "=========================================="
docker_compose logs --tail=20

# Vérifier si les conteneurs sont en cours d'exécution
echo ""
if docker_compose ps | grep -q "Up"; then
    echo -e "${GREEN}✅ Redéploiement réussi !${NC}"
    echo ""
    echo "🌐 Accès : http://87.106.40.167:80"
    echo ""
    echo "📋 Commandes utiles :"
    echo "   ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167"
    echo "   docker compose -f $APP_DIR/docker-compose.yml --project-directory $APP_DIR ps"
    echo "   docker compose -f $APP_DIR/docker-compose.yml --project-directory $APP_DIR logs -f"
    echo "   docker compose -f $APP_DIR/docker-compose.yml --project-directory $APP_DIR restart"
else
    echo -e "${RED}❌ Les conteneurs ne semblent pas démarrés correctement${NC}"
    echo ""
    echo "Vérifiez les logs avec :"
    echo "   ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167"
    echo "   docker compose -f $APP_DIR/docker-compose.yml --project-directory $APP_DIR logs"
    exit 1
fi
ENDOFSCRIPT
)

# Exécuter le script sur le serveur
echo "📝 Création et exécution du script sur le serveur..."
if [ "$USE_SSHPASS" = "true" ]; then
    echo "$REMOTE_SCRIPT" | sshpass -p "3w5aMH7U" ssh $SSH_OPTIONS "$SSH_USER@$SSH_HOST" "cat > /tmp/redeploy-arammath.sh && chmod +x /tmp/redeploy-arammath.sh && bash /tmp/redeploy-arammath.sh"
else
    echo "$REMOTE_SCRIPT" | ssh $SSH_OPTIONS "$SSH_USER@$SSH_HOST" "cat > /tmp/redeploy-arammath.sh && chmod +x /tmp/redeploy-arammath.sh && bash /tmp/redeploy-arammath.sh"
fi
EXIT_CODE=$?

echo ""
if [ $EXIT_CODE -eq 0 ]; then
    echo -e "${GREEN}✅ Redéploiement terminé avec succès !${NC}"
else
    echo -e "${RED}❌ Le redéploiement a rencontré des erreurs${NC}"
    echo ""
    echo "Pour diagnostiquer :"
    echo "   ssh -i $SSH_KEY $SSH_USER@$SSH_HOST"
    echo "   docker compose -f $APP_DIR/docker-compose.yml --project-directory $APP_DIR logs"
fi

exit $EXIT_CODE

