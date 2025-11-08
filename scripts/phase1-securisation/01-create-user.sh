#!/bin/bash

################################################################################
# Script : 01-create-user.sh
# Description : Crée un utilisateur non-root avec privilèges sudo
# Auteur : Configuration Automatisée
# Date : 2024
################################################################################

set -euo pipefail

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Variables configurables
NEW_USER="${NEW_USER:-admin}"
SSH_PORT="${SSH_PORT:-22}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Création de l'utilisateur ${NEW_USER}${NC}"
echo -e "${GREEN}========================================${NC}"

# Vérifier qu'on est root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Erreur : Ce script doit être exécuté en tant que root${NC}"
    exit 1
fi

# Vérifier si l'utilisateur existe déjà
if id "$NEW_USER" &>/dev/null; then
    echo -e "${YELLOW}L'utilisateur $NEW_USER existe déjà.${NC}"
    read -p "Voulez-vous continuer et configurer cet utilisateur ? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
else
    # Créer l'utilisateur
    echo -e "${GREEN}Création de l'utilisateur $NEW_USER...${NC}"
    useradd -m -s /bin/bash "$NEW_USER"
    
    # Définir un mot de passe temporaire (sera remplacé par authentification SSH)
    echo -e "${YELLOW}Définition d'un mot de passe temporaire...${NC}"
    echo "$NEW_USER:$(openssl rand -base64 32)" | chpasswd
    
    # Forcer le changement de mot de passe au prochain login
    chage -d 0 "$NEW_USER"
fi

# Ajouter au groupe sudo
echo -e "${GREEN}Ajout de $NEW_USER au groupe sudo...${NC}"
usermod -aG sudo "$NEW_USER"

# Créer le répertoire .ssh s'il n'existe pas
echo -e "${GREEN}Configuration du répertoire SSH...${NC}"
mkdir -p "/home/$NEW_USER/.ssh"
chmod 700 "/home/$NEW_USER/.ssh"

# Si une clé publique root existe, la copier
if [ -f "/root/.ssh/authorized_keys" ]; then
    echo -e "${GREEN}Copie des clés SSH autorisées...${NC}"
    cp /root/.ssh/authorized_keys "/home/$NEW_USER/.ssh/authorized_keys"
    chmod 600 "/home/$NEW_USER/.ssh/authorized_keys"
fi

# Configurer les permissions
chown -R "$NEW_USER:$NEW_USER" "/home/$NEW_USER/.ssh"

# Créer un fichier sudoers pour permettre sudo sans mot de passe (optionnel)
echo -e "${YELLOW}Configuration sudo sans mot de passe...${NC}"
echo "$NEW_USER ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$NEW_USER"
chmod 440 "/etc/sudoers.d/$NEW_USER"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Utilisateur $NEW_USER créé avec succès !${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Prochaines étapes :${NC}"
echo "1. Copiez votre clé publique SSH vers /home/$NEW_USER/.ssh/authorized_keys"
echo "2. Testez la connexion : ssh $NEW_USER@87.106.40.167"
echo "3. Exécutez le script suivant : ./02-ssh-keys.sh"
echo ""
echo -e "${YELLOW}IMPORTANT :${NC}"
echo "- Ne fermez PAS cette session root avant d'avoir testé la connexion"
echo "- Gardez cette session ouverte pendant toute la configuration"

