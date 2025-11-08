#!/bin/bash

################################################################################
# Script : 02-ssh-keys.sh
# Description : Configure l'authentification SSH par clés et sécurise SSH
# Auteur : Configuration Automatisée
# Date : 2024
################################################################################

set -euo pipefail

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Variables configurables
NEW_USER="${NEW_USER:-admin}"
SSH_PORT="${SSH_PORT:-22}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration SSH Sécurisée${NC}"
echo -e "${GREEN}========================================${NC}"

# Vérifier qu'on est root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Erreur : Ce script doit être exécuté en tant que root${NC}"
    exit 1
fi

# Vérifier que l'utilisateur existe
if ! id "$NEW_USER" &>/dev/null; then
    echo -e "${RED}Erreur : L'utilisateur $NEW_USER n'existe pas${NC}"
    echo "Exécutez d'abord : ./01-create-user.sh"
    exit 1
fi

# Backup de la configuration SSH actuelle
SSH_CONFIG="/etc/ssh/sshd_config"
SSH_BACKUP="/etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S)"

echo -e "${GREEN}Sauvegarde de la configuration SSH...${NC}"
cp "$SSH_CONFIG" "$SSH_BACKUP"
echo "Backup créé : $SSH_BACKUP"

# Vérifier que la clé publique existe pour le nouvel utilisateur
if [ ! -f "/home/$NEW_USER/.ssh/authorized_keys" ]; then
    echo -e "${YELLOW}Avertissement : Aucune clé publique trouvée pour $NEW_USER${NC}"
    echo "Créez le fichier avec votre clé publique avant de continuer :"
    echo "  /home/$NEW_USER/.ssh/authorized_keys"
    read -p "Continuer quand même ? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Configuration SSH sécurisée
echo -e "${GREEN}Configuration de SSH...${NC}"

# Créer une nouvelle configuration SSH
cat > /tmp/sshd_config_new << EOF
# Configuration SSH sécurisée - Générée automatiquement
# Date : $(date)

# Port SSH
Port $SSH_PORT

# Protocoles et algorithmes
Protocol 2
HostKey /etc/ssh/ssh_host_rsa_key
HostKey /etc/ssh/ssh_host_ed25519_key

# Authentification
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys

# Désactiver l'authentification par mot de passe (après test des clés)
PasswordAuthentication no
PermitEmptyPasswords no
ChallengeResponseAuthentication no
UsePAM yes

# Désactiver l'accès root direct
PermitRootLogin no

# Configuration de sécurité
X11Forwarding no
AllowTcpForwarding yes
GatewayPorts no
PermitTunnel no

# Timeouts et limites
ClientAliveInterval 300
ClientAliveCountMax 2
LoginGraceTime 60
MaxStartups 10:30:60
MaxSessions 10

# Logging
SyslogFacility AUTH
LogLevel INFO

# Performance
TCPKeepAlive yes
Compression no

# Utilisateurs autorisés (optionnel - décommentez pour restreindre)
# AllowUsers $NEW_USER

# Désactiver les options obsolètes/inutiles
UseDNS no
GSSAPIAuthentication no
EOF

# Appliquer la nouvelle configuration
cp /tmp/sshd_config_new "$SSH_CONFIG"

# Tester la configuration SSH
echo -e "${GREEN}Test de la configuration SSH...${NC}"
if sshd -t; then
    echo -e "${GREEN}Configuration SSH valide${NC}"
else
    echo -e "${RED}Erreur dans la configuration SSH !${NC}"
    echo "Restauration du backup..."
    cp "$SSH_BACKUP" "$SSH_CONFIG"
    exit 1
fi

# Redémarrer SSH
echo -e "${YELLOW}Redémarrage du service SSH...${NC}"
echo -e "${YELLOW}IMPORTANT : Gardez cette session ouverte !${NC}"
systemctl restart sshd

# Vérifier que SSH fonctionne
sleep 2
if systemctl is-active --quiet sshd; then
    echo -e "${GREEN}Service SSH redémarré avec succès${NC}"
else
    echo -e "${RED}ERREUR : SSH ne démarre pas !${NC}"
    echo "Restauration immédiate..."
    cp "$SSH_BACKUP" "$SSH_CONFIG"
    systemctl restart sshd
    exit 1
fi

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration SSH terminée !${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${YELLOW}Informations importantes :${NC}"
echo "- Port SSH : $SSH_PORT"
echo "- Accès root : DÉSACTIVÉ"
echo "- Authentification par mot de passe : DÉSACTIVÉE"
echo "- Authentification par clés : ACTIVÉE"
echo ""
echo -e "${YELLOW}Testez la connexion depuis un nouveau terminal :${NC}"
echo "ssh -p $SSH_PORT $NEW_USER@87.106.40.167"
echo ""
echo -e "${YELLOW}Si la connexion fonctionne, vous pouvez fermer cette session root${NC}"
echo -e "${YELLOW}et continuer avec les scripts suivants en tant que $NEW_USER${NC}"

