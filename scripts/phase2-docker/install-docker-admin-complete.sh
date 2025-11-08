#!/bin/bash
################################################################################
# Script : install-docker-admin-complete.sh
# À exécuter directement sur le serveur (Console IONOS)
# Crée admin si nécessaire, puis installe Docker avec admin
################################################################################

set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🐳 Installation Docker avec utilisateur admin${NC}"
echo ""

# Vérifier qu'on est root
if [ "$EUID" -ne 0 ]; then 
    echo "⚠️ Ce script doit être exécuté en tant que root"
    echo "Utilisez : sudo bash $0"
    exit 1
fi

# 1. Créer/Conditionner l'utilisateur admin
echo "👤 Configuration de l'utilisateur admin..."
if ! id admin &>/dev/null; then
    useradd -m -s /bin/bash -g users admin
    usermod -aG sudo admin
    usermod -aG adm admin
    usermod -aG systemd-journal admin
    echo "admin ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/admin
    chmod 440 /etc/sudoers.d/admin
    
    # Configurer clés SSH
    PUB_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto"
    mkdir -p /home/admin/.ssh
    echo "$PUB_KEY" > /home/admin/.ssh/authorized_keys
    chmod 700 /home/admin/.ssh
    chmod 600 /home/admin/.ssh/authorized_keys
    chown -R admin:users /home/admin/.ssh
    
    echo "✅ Utilisateur admin créé"
else
    echo "✅ Utilisateur admin existe déjà"
    # S'assurer qu'il a les bons groupes
    usermod -aG sudo admin 2>/dev/null
    usermod -aG adm admin 2>/dev/null
    usermod -aG systemd-journal admin 2>/dev/null
fi

# 2. Installation Docker (en tant que root, mais pour admin)
echo ""
echo "📦 Mise à jour du système..."
apt-get update -qq

echo "📦 Installation des prérequis..."
apt-get install -y -qq \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

echo "🔑 Ajout de la clé GPG Docker..."
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

echo "📦 Configuration du dépôt Docker..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  tee /etc/apt/sources.list.d/docker.list > /dev/null

echo "🐳 Installation de Docker..."
apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 3. Ajouter admin au groupe docker
echo "👤 Ajout de admin au groupe docker..."
usermod -aG docker admin

# 4. Démarrer Docker
echo "🚀 Démarrage de Docker..."
systemctl start docker
systemctl enable docker

# 5. Créer le répertoire de test avec les bonnes permissions
echo "📁 Création du répertoire de test..."
mkdir -p /opt/docker-test
cd /opt/docker-test

# 6. Créer docker-compose.yml
echo "📝 Création du fichier docker-compose.yml..."
cat > docker-compose.yml << 'EOF'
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
EOF

# Permissions pour admin
chown -R admin:admin /opt/docker-test

# 7. Lancer les conteneurs (avec docker compose, accessible pour admin après)
echo "🚀 Déploiement des conteneurs de test..."
docker compose up -d

# Attendre
sleep 5

# 8. Vérifier les conteneurs
echo ""
echo "=== Conteneurs en cours d'exécution ==="
docker ps

# 9. Test de connexion locale
echo ""
echo "=== Test de connexion locale ==="
sleep 2
curl -s http://localhost:8080 | head -3 && echo "✅ Nginx fonctionne" || echo "⚠️ Nginx non accessible"
curl -s http://localhost:8081 | head -3 && echo "✅ Apache fonctionne" || echo "⚠️ Apache non accessible"

# 10. Ouvrir les ports dans UFW
echo ""
echo "🔥 Ouverture des ports dans UFW..."
ufw allow 8080/tcp comment 'Docker Test Nginx'
ufw allow 8081/tcp comment 'Docker Test Apache'
ufw status | grep -E '(8080|8081)'

# 11. Vérifier que admin peut utiliser docker
echo ""
echo "=== Vérification avec admin ==="
su - admin -c "docker ps" 2>/dev/null && echo "✅ Admin peut utiliser docker" || echo "⚠️ Admin doit se reconnecter pour utiliser docker"

# 12. Résumé final
echo ""
echo "=========================================="
echo -e "${GREEN}✅ Docker installé avec admin !${NC}"
echo "=========================================="
echo ""
echo "👤 Utilisateur admin :"
id admin
groups admin
echo ""
echo "🐳 Docker :"
docker --version
docker compose version
echo ""
echo "🌐 Accès aux services de test :"
echo "   - Nginx : http://87.106.40.167:8080"
echo "   - Apache : http://87.106.40.167:8081"
echo ""
echo "📋 Commandes pour admin (après reconnexion) :"
echo "   ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167"
echo "   cd /opt/docker-test"
echo "   docker compose ps"
echo "   docker compose logs"
echo "   docker compose down"
echo ""
echo "⚠️ Note : Admin doit se déconnecter/reconnecter pour utiliser docker sans sudo"







