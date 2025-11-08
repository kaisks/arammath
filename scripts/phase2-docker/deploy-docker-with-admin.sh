#!/bin/bash

################################################################################
# Script : deploy-docker-with-admin.sh
# Description : Installation Docker avec l'utilisateur admin
# Serveur : 87.106.40.167
################################################################################

set +e

SERVER_IP="87.106.40.167"
ROOT_PASS="3w5aMH7U"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"
NEW_USER="admin"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🐳 Installation Docker avec utilisateur admin${NC}"
echo "Serveur : $SERVER_IP"
echo ""

# Script à exécuter sur le serveur avec admin
REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

echo "🐳 Installation Docker..."

# Vérifier qu'on peut utiliser sudo
if ! sudo -n true 2>/dev/null; then
    echo "⚠️ Sudo nécessite un mot de passe. Vérifiez la configuration."
fi

# 1. Mise à jour
echo "📦 Mise à jour du système..."
sudo apt-get update -qq

# 2. Installer les prérequis
echo "📦 Installation des prérequis..."
sudo apt-get install -y -qq \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

# 3. Ajouter la clé GPG Docker
echo "🔑 Ajout de la clé GPG Docker..."
sudo install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

# 4. Ajouter le dépôt Docker
echo "📦 Configuration du dépôt Docker..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 5. Installer Docker
echo "🐳 Installation de Docker..."
sudo apt-get update -qq
sudo apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 6. Ajouter l'utilisateur admin au groupe docker
echo "👤 Ajout de admin au groupe docker..."
sudo usermod -aG docker admin

# 7. Démarrer Docker
echo "🚀 Démarrage de Docker..."
sudo systemctl start docker
sudo systemctl enable docker

# 8. Vérifier l'installation
echo ""
echo "=== Docker Installé ==="
docker --version 2>/dev/null || sudo docker --version
docker compose version 2>/dev/null || sudo docker compose version

# 9. Créer le répertoire de test
echo ""
echo "📁 Création du répertoire de test..."
mkdir -p /opt/docker-test
cd /opt/docker-test

# 10. Créer docker-compose.yml
echo "📝 Création du fichier docker-compose.yml..."
cat > docker-compose.yml << 'COMPOSE_EOF'
version: '3.8'

services:
  test-nginx:
    image: nginx:alpine
    container_name: docker-test-nginx
    ports:
      - "8080:80"
    restart: unless-stopped
    networks:
      - test-network

  test-apache:
    image: httpd:alpine
    container_name: docker-test-apache
    ports:
      - "8081:80"
    restart: unless-stopped
    networks:
      - test-network

networks:
  test-network:
    driver: bridge
COMPOSE_EOF

# 11. Lancer les conteneurs (avec sudo pour la première fois)
echo "🚀 Déploiement des conteneurs de test..."
sudo docker compose up -d

# Attendre
sleep 5

# 12. Vérifier les conteneurs
echo ""
echo "=== Conteneurs en cours d'exécution ==="
sudo docker ps

# 13. Test de connexion locale
echo ""
echo "=== Test de connexion locale ==="
sleep 2
curl -s http://localhost:8080 | head -3 && echo "✅ Nginx fonctionne" || echo "⚠️ Nginx non accessible"
curl -s http://localhost:8081 | head -3 && echo "✅ Apache fonctionne" || echo "⚠️ Apache non accessible"

# 14. Ouvrir les ports dans UFW
echo ""
echo "🔥 Ouverture des ports dans UFW..."
sudo ufw allow 8080/tcp comment 'Docker Test Nginx'
sudo ufw allow 8081/tcp comment 'Docker Test Apache'
sudo ufw status | grep -E '(8080|8081)'

# 15. Résumé
echo ""
echo "=========================================="
echo "✅ Docker déployé avec succès !"
echo "=========================================="
echo ""
echo "🌐 Accès aux services :"
echo "   - Nginx : http://87.106.40.167:8080"
echo "   - Apache : http://87.106.40.167:8081"
echo ""
echo "📋 Commandes (avec admin) :"
echo "   cd /opt/docker-test"
echo "   docker compose ps"
echo "   docker compose logs"
echo "   docker compose down"
ENDOFSCRIPT
)

# Essayer de se connecter avec admin
echo "📤 Connexion avec admin..."
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    "$NEW_USER@$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion admin réussie"
    CONNECTED=true
    SSH_CMD="ssh -o StrictHostKeyChecking=no -i \"$SSH_KEY\" $NEW_USER@$SERVER_IP"
    
    # Exécuter le script
    echo "$REMOTE_SCRIPT" | eval $SSH_CMD "cat > /tmp/install-docker.sh && chmod +x /tmp/install-docker.sh && bash /tmp/install-docker.sh"
    
elif sshpass -p "$ROOT_PASS" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    root@"$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion root réussie - Création de admin d'abord..."
    
    # Créer admin si n'existe pas
    sshpass -p "$ROOT_PASS" ssh -o StrictHostKeyChecking=no root@"$SERVER_IP" << 'CREATE_ADMIN'
if ! id admin &>/dev/null; then
    useradd -m -s /bin/bash -g users admin
    usermod -aG sudo admin
    usermod -aG adm admin
    usermod -aG systemd-journal admin
    echo "admin ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/admin
    chmod 440 /etc/sudoers.d/admin
    
    PUB_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto"
    mkdir -p /home/admin/.ssh
    echo "$PUB_KEY" > /home/admin/.ssh/authorized_keys
    chmod 700 /home/admin/.ssh
    chmod 600 /home/admin/.ssh/authorized_keys
    chown -R admin:users /home/admin/.ssh
    
    echo "✅ Admin créé"
fi
CREATE_ADMIN
    
    sleep 2
    
    # Maintenant connecter avec admin
    echo "📤 Connexion avec admin..."
    if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
        "$NEW_USER@$SERVER_IP" "echo 'OK'" 2>/dev/null; then
        echo "✅ Connexion admin réussie"
        CONNECTED=true
        SSH_CMD="ssh -o StrictHostKeyChecking=no -i \"$SSH_KEY\" $NEW_USER@$SERVER_IP"
        
        # Exécuter le script avec admin
        echo "$REMOTE_SCRIPT" | eval $SSH_CMD "cat > /tmp/install-docker.sh && chmod +x /tmp/install-docker.sh && bash /tmp/install-docker.sh"
    else
        echo -e "${RED}❌ Impossible de se connecter avec admin${NC}"
        exit 1
    fi
else
    echo -e "${RED}❌ Impossible de se connecter au serveur${NC}"
    exit 1
fi

echo ""
echo -e "${GREEN}✅ Installation terminée !${NC}"
echo ""
echo "🌐 Testez les services :"
echo "   http://87.106.40.167:8080 (Nginx)"
echo "   http://87.106.40.167:8081 (Apache)"

