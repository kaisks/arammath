#!/bin/bash

################################################################################
# Script : 04-fail2ban.sh
# Description : Installe et configure fail2ban pour protection brute-force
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
SSH_PORT="${SSH_PORT:-22}"
BANTIME="${BANTIME:-3600}"  # 1 heure en secondes
FINDTIME="${FINDTIME:-600}"  # 10 minutes
MAXRETRY="${MAXRETRY:-3}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Installation et Configuration Fail2ban${NC}"
echo -e "${GREEN}========================================${NC}"

# Vérifier qu'on a les privilèges sudo
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Erreur : Ce script doit être exécuté avec sudo${NC}"
    exit 1
fi

# Installer fail2ban
if ! command -v fail2ban-server &> /dev/null; then
    echo -e "${GREEN}Installation de fail2ban...${NC}"
    apt-get update
    apt-get install -y fail2ban
else
    echo -e "${GREEN}Fail2ban est déjà installé${NC}"
fi

# Créer la configuration locale
JAIL_LOCAL="/etc/fail2ban/jail.local"
JAIL_DEFAULT="/etc/fail2ban/jail.conf"

# Backup de la config existante si elle existe
if [ -f "$JAIL_LOCAL" ]; then
    cp "$JAIL_LOCAL" "${JAIL_LOCAL}.backup.$(date +%Y%m%d_%H%M%S)"
fi

# Configuration fail2ban
echo -e "${GREEN}Configuration de fail2ban...${NC}"
cat > "$JAIL_LOCAL" << EOF
[DEFAULT]
# Adresses IP à ignorer (séparées par des espaces)
ignoreip = 127.0.0.1/8 ::1

# Durée de bannissement (secondes)
bantime = $BANTIME

# Fenêtre de temps pour détecter les échecs (secondes)
findtime = $FINDTIME

# Nombre maximum de tentatives avant bannissement
maxretry = $MAXRETRY

# Backend (auto-détection)
backend = systemd

# Actions par défaut
action = %(action_)s

[sshd]
enabled = true
port = $SSH_PORT
filter = sshd
logpath = %(sshd_log)s
maxretry = $MAXRETRY
findtime = $FINDTIME
bantime = $BANTIME

# Configuration spécifique SSH
[sshd-ddos]
enabled = false
port = $SSH_PORT
filter = sshd-ddos
logpath = %(sshd_log)s
maxretry = 10

# Protection HTTP/HTTPS (pour Traefik)
[nginx-http-auth]
enabled = false
port = http,https
filter = nginx-http-auth
logpath = /var/log/nginx/error.log

# Protection générique
[recidive]
enabled = false
filter = recidive
logpath = /var/log/fail2ban.log
action = %(action_)s
bantime = 86400
findtime = 86400
maxretry = 5

# Protection contre les attaques de force brute génériques
[pam-generic]
enabled = false
filter = pam-generic
logpath = %(syslog_authpriv)s
EOF

# Créer un filtre personnalisé pour SSH (si nécessaire)
SSH_FILTER="/etc/fail2ban/filter.d/sshd-custom.conf"
if [ ! -f "$SSH_FILTER" ]; then
    cat > "$SSH_FILTER" << 'EOF'
[Definition]
failregex = ^%(__prefix_line)s(?:error: PAM: )?Authentication failure for .* from <HOST>\s*$
            ^%(__prefix_line)s(?:error: PAM: )?User not known to the underlying authentication module for .* from <HOST>\s*$
            ^%(__prefix_line)sFailed .* for .* from <HOST>(?: port \d*)?(?: ssh\d*)?(: (ruser .*|(\S+ )?.*(\S+ )?vlogger .*|.*(\S+ )?vlogger .*))?\s*$
            ^%(__prefix_line)sROOT LOGIN REFUSED.* FROM <HOST>\s*$
            ^%(__prefix_line)s[iI](?:llegal|nvalid) user .* from <HOST>\s*$
            ^%(__prefix_line)sUser .+ from <HOST> not allowed because not listed in AllowUsers\s*$
            ^%(__prefix_line)sUser .+ from <HOST> not allowed because listed in DenyUsers\s*$
            ^%(__prefix_line)sUser .+ from <HOST> not allowed because not in any group\s*$
            ^%(__prefix_line)srefused connect from \S+ \(<HOST>\)\s*$
            ^%(__prefix_line)sUser .+ from <HOST> not allowed because a group is listed in DenyGroups\s*$
            ^%(__prefix_line)sUser .+ from <HOST> not allowed because none of user's groups are listed in AllowGroups\s*$
ignoreregex =
EOF
fi

# Démarrer et activer fail2ban
echo -e "${GREEN}Démarrage de fail2ban...${NC}"
systemctl enable fail2ban
systemctl restart fail2ban

# Vérifier le statut
sleep 2
if systemctl is-active --quiet fail2ban; then
    echo -e "${GREEN}Fail2ban est actif${NC}"
else
    echo -e "${RED}Erreur : Fail2ban n'a pas démarré${NC}"
    systemctl status fail2ban
    exit 1
fi

# Afficher le statut
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration Fail2ban terminée !${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${GREEN}Statut Fail2ban :${NC}"
fail2ban-client status
echo ""
echo -e "${GREEN}Statut SSH Jail :${NC}"
fail2ban-client status sshd
echo ""
echo -e "${YELLOW}Commandes utiles :${NC}"
echo "- Voir le statut : sudo fail2ban-client status"
echo "- Voir les IP bannies : sudo fail2ban-client status sshd | grep Banned"
echo "- Débannir une IP : sudo fail2ban-client set sshd unban <IP>"
echo "- Bannir une IP manuellement : sudo fail2ban-client set sshd banip <IP>"
echo "- Voir les logs : sudo tail -f /var/log/fail2ban.log"
echo ""

