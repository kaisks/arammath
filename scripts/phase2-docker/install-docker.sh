#!/bin/bash

################################################################################
# Script : install-docker.sh
# Description : Installation de Docker Engine et Docker Compose
# Utilisateur : admin ou root
################################################################################

set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🐳 Installation de Docker${NC}"
echo ""

# Vérifier qu'on est root ou sudo
if [ "$EUID" -ne 0 ]; then 
    echo "Utilisation de sudo..."
    SUDO_CMD="sudo"
else
    SUDO_CMD=""
fi

# 1. Mettre à jour le système
echo "📦 Mise à jour du système..."
$SUDO_CMD apt-get update -qq

# 2. Installer les prérequis
echo "📦 Installation des prérequis..."
$SUDO_CMD apt-get install -y -qq \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

# 3. Ajouter la clé GPG officielle de Docker
echo "🔑 Ajout de la clé GPG Docker..."
$SUDO_CMD install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | $SUDO_CMD gpg --dearmor -o /etc/apt/keyrings/docker.gpg
$SUDO_CMD chmod a+r /etc/apt/keyrings/docker.gpg

# 4. Ajouter le dépôt Docker
echo "📦 Configuration du dépôt Docker..."
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
  $SUDO_CMD tee /etc/apt/sources.list.d/docker.list > /dev/null

# 5. Installer Docker Engine, Docker Compose et plugins
echo "🐳 Installation de Docker..."
$SUDO_CMD apt-get update -qq
$SUDO_CMD apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 6. Ajouter l'utilisateur courant au groupe docker (si pas root)
CURRENT_USER=$(whoami)
if [ "$CURRENT_USER" != "root" ]; then
    echo "👤 Ajout de $CURRENT_USER au groupe docker..."
    $SUDO_CMD usermod -aG docker "$CURRENT_USER"
    echo "⚠️  Vous devez vous déconnecter et reconnecter pour que les changements prennent effet"
fi

# 7. Démarrer et activer Docker
echo "🚀 Démarrage de Docker..."
$SUDO_CMD systemctl start docker
$SUDO_CMD systemctl enable docker

# 8. Vérifier l'installation
echo ""
echo "=========================================="
echo "✅ Installation terminée !"
echo "=========================================="
echo ""
echo "📊 Vérification :"
$SUDO_CMD docker --version
$SUDO_CMD docker compose version
echo ""
$SUDO_CMD systemctl status docker --no-pager | head -3
echo ""
echo "🧪 Test :"
$SUDO_CMD docker run --rm hello-world
echo ""
echo "✅ Docker est prêt !"







