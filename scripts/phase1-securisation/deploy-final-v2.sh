#!/bin/bash

################################################################################
# Script de Déploiement Phase 1 - VERSION FINALE
# - Accès root CONSERVÉ
# - Utilisateur admin avec TOUS les privilèges
# - Mot de passe root : 3w5aMH7U
################################################################################

set +e

SERVER_IP="87.106.40.167"
ROOT_PASS="3w5aMH7U"
NEW_USER="admin"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🚀 Déploiement Phase 1 - Configuration Complète${NC}"
echo -e "${GREEN}Serveur : $SERVER_IP${NC}"
echo -e "${YELLOW}Accès root : CONSERVÉ${NC}"
echo -e "${YELLOW}Utilisateur admin : Privilèges complets${NC}"
echo ""

# Générer les clés SSH si nécessaire
if [ ! -f "$SSH_KEY" ]; then
    echo "📝 Génération des clés SSH..."
    ssh-keygen -t ed25519 -f "$SSH_KEY" -N "" -C "ionos-vps-auto"
fi

PUB_KEY=$(cat "${SSH_KEY}.pub" 2>/dev/null)

if [ -z "$PUB_KEY" ]; then
    echo -e "${RED}❌ Erreur : Impossible de lire la clé publique${NC}"
    exit 1
fi

echo "🔑 Clé publique : ${SSH_KEY}.pub"

# Script de configuration COMPLET
REMOTE_SCRIPT=$(cat << 'ENDOFSCRIPT'
#!/bin/bash
set +e

NEW_USER="${1:-admin}"
PUB_KEY="${2}"

echo "📦 Installation des outils..."
apt-get update -qq >/dev/null 2>&1
apt-get install -y -qq openssh-server ufw fail2ban unattended-upgrades openssh-client curl wget vim nano htop >/dev/null 2>&1

echo "👤 Configuration utilisateur $NEW_USER..."
if ! id "$NEW_USER" &>/dev/null; then
    useradd -m -s /bin/bash "$NEW_USER"
    echo "Utilisateur $NEW_USER créé"
else
    echo "Utilisateur $NEW_USER existe déjà"
fi

# Donner TOUS les privilèges à admin
usermod -aG sudo "$NEW_USER"
usermod -aG adm "$NEW_USER"
usermod -aG systemd-journal "$NEW_USER"

# Sudo sans mot de passe pour TOUT
echo "$NEW_USER ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$NEW_USER"
chmod 440 "/etc/sudoers.d/$NEW_USER"

# Vérifier que sudo fonctionne
visudo -c -f /etc/sudoers.d/$NEW_USER

echo "✅ Utilisateur $NEW_USER configuré avec privilèges complets"

# Configurer les clés SSH pour admin
mkdir -p "/home/$NEW_USER/.ssh"
chmod 700 "/home/$NEW_USER/.ssh"

if [ -n "$PUB_KEY" ]; then
    echo "$PUB_KEY" > /home/$NEW_USER/.ssh/authorized_keys
    chmod 600 /home/$NEW_USER/.ssh/authorized_keys
    chown -R $NEW_USER:$NEW_USER /home/$NEW_USER/.ssh
    echo "✅ Clés SSH configurées pour $NEW_USER"
fi

# Configurer les clés SSH pour root aussi
mkdir -p /root/.ssh
chmod 700 /root/.ssh

if [ -n "$PUB_KEY" ]; then
    echo "$PUB_KEY" >> /root/.ssh/authorized_keys 2>/dev/null
    chmod 600 /root/.ssh/authorized_keys
    echo "✅ Clés SSH configurées pour root"
fi

echo "🔐 Configuration SSH..."
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S) 2>/dev/null

# GARDER l'accès root (PermitRootLogin yes) - NE PAS BLOQUER
sed -i 's/#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/PermitRootLogin no/PermitRootLogin yes/' /etc/ssh/sshd_config

# Autoriser authentification par mot de passe ET clés - NE PAS BLOQUER
sed -i 's/#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config

# S'assurer que SSH écoute sur le port 22
grep -q "^Port 22" /etc/ssh/sshd_config || sed -i 's/#*Port.*/Port 22/' /etc/ssh/sshd_config

# Sécurisations supplémentaires (sans bloquer l'accès)
grep -q "^MaxAuthTries" /etc/ssh/sshd_config || echo "MaxAuthTries 6" >> /etc/ssh/sshd_config
grep -q "^ClientAliveInterval" /etc/ssh/sshd_config || echo "ClientAliveInterval 300" >> /etc/ssh/sshd_config
grep -q "^ClientAliveCountMax" /etc/ssh/sshd_config || echo "ClientAliveCountMax 2" >> /etc/ssh/sshd_config

# Test et redémarrage SSH - MAIS NE PAS ARRÊTER LA CONNEXION ACTUELLE
if sshd -t 2>/dev/null; then
    # Redémarrer SSH de manière sûre (ne ferme pas les connexions actives)
    systemctl reload ssh 2>/dev/null || systemctl reload sshd 2>/dev/null || systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null
    echo "✅ SSH rechargé/redémarré"
else
    echo "⚠️ Erreur dans la config SSH, vérifiez manuellement"
fi

echo "🔥 Configuration UFW..."
# NE PAS désactiver UFW si déjà actif (pour ne pas bloquer)
if ! ufw status | grep -q "Status: active"; then
    ufw --force disable 2>/dev/null
    ufw default deny incoming 2>/dev/null
    ufw default allow outgoing 2>/dev/null
fi

# Autoriser le port 22 AVANT d'activer UFW (pour ne pas se bloquer)
ufw allow 22/tcp comment 'SSH' 2>/dev/null
ufw allow 80/tcp comment 'HTTP' 2>/dev/null
ufw allow 443/tcp comment 'HTTPS' 2>/dev/null

# Activer UFW seulement si pas déjà actif
if ! ufw status | grep -q "Status: active"; then
    ufw --force enable 2>/dev/null
fi
echo "✅ UFW configuré"

echo "🛡️ Configuration fail2ban..."
cat > /etc/fail2ban/jail.local << 'EOF'
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3

[sshd]
enabled = true
port = 22
filter = sshd
logpath = %(sshd_log)s
maxretry = 3
EOF

systemctl enable fail2ban 2>/dev/null
systemctl restart fail2ban 2>/dev/null
echo "✅ Fail2ban configuré"

echo "🔄 Configuration mises à jour..."
cat > /etc/apt/apt.conf.d/50unattended-upgrades << 'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
    "${distro_id}:${distro_codename}-updates";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::Automatic-Reboot "false";
EOF

cat > /etc/apt/apt.conf.d/20auto-upgrades << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOF

systemctl enable unattended-upgrades 2>/dev/null
systemctl restart unattended-upgrades 2>/dev/null
echo "✅ Mises à jour automatiques configurées"

echo ""
echo "✅ Configuration terminée !"
ENDOFSCRIPT
)

# Connexion et exécution
echo "📤 Connexion au serveur..."
CONNECTED=false

if sshpass -p "$ROOT_PASS" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 \
    root@"$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion root avec mot de passe réussie"
    CONNECTED=true
    
    echo "$REMOTE_SCRIPT" | sshpass -p "$ROOT_PASS" ssh -o StrictHostKeyChecking=no \
        root@"$SERVER_IP" "cat > /tmp/setup.sh && chmod +x /tmp/setup.sh && /tmp/setup.sh $NEW_USER '$PUB_KEY'"
        
elif ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
    root@"$SERVER_IP" "echo 'OK'" 2>/dev/null; then
    echo "✅ Connexion root avec clé SSH réussie"
    CONNECTED=true
    
    echo "$REMOTE_SCRIPT" | ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" \
        root@"$SERVER_IP" "cat > /tmp/setup.sh && chmod +x /tmp/setup.sh && /tmp/setup.sh $NEW_USER '$PUB_KEY'"
else
    echo -e "${RED}❌ Impossible de se connecter au serveur${NC}"
    echo ""
    echo "Vérifiez :"
    echo "  1. Le serveur est accessible"
    echo "  2. Le mot de passe root : $ROOT_PASS"
    echo "  3. Le port SSH (22) est ouvert"
    echo ""
    echo "Essayez : sshpass -p \"$ROOT_PASS\" ssh root@$SERVER_IP"
    exit 1
fi

if [ "$CONNECTED" = true ]; then
    echo ""
    echo "⏳ Attente du redémarrage des services..."
    sleep 5
    
    # Tests de connexion
    echo "🧪 Tests de connexion..."
    
    # Test admin
    if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=10 -i "$SSH_KEY" \
        "$NEW_USER@$SERVER_IP" "echo '✅ Admin OK' && id && sudo whoami && sudo -l" 2>/dev/null; then
        echo ""
        echo -e "${GREEN}========================================${NC}"
        echo -e "${GREEN}✅ Déploiement réussi !${NC}"
        echo -e "${GREEN}========================================${NC}"
        echo ""
        echo -e "${YELLOW}Connexions disponibles :${NC}"
        echo ""
        echo "1. En tant que ROOT (accès conservé) :"
        echo "   ssh -i $SSH_KEY root@$SERVER_IP"
        echo "   OU"
        echo "   sshpass -p \"$ROOT_PASS\" ssh root@$SERVER_IP"
        echo ""
        echo "2. En tant que ADMIN (recommandé pour opérations) :"
        echo "   ssh -i $SSH_KEY $NEW_USER@$SERVER_IP"
        echo ""
        echo -e "${GREEN}✅ L'utilisateur admin a TOUS les privilèges (sudo NOPASSWD)${NC}"
        echo ""
        
        # Validation
        echo "📊 Validation de la configuration..."
        ssh -o StrictHostKeyChecking=no -i "$SSH_KEY" "$NEW_USER@$SERVER_IP" << 'VALIDATE'
echo "=== Utilisateur ==="
id
groups
echo ""
echo "=== Privilèges Sudo ==="
sudo -l | head -3
echo ""
echo "=== Services ==="
sudo systemctl status ssh --no-pager | head -2
sudo ufw status | head -3
sudo fail2ban-client status 2>/dev/null | head -2
echo ""
echo "=== SSH Config ==="
sudo sshd -T | grep -E "(PermitRootLogin|PasswordAuthentication)" | head -2
VALIDATE
        
    else
        echo -e "${YELLOW}⚠️  Connexion admin à vérifier${NC}"
        echo "Testez manuellement : ssh -i $SSH_KEY $NEW_USER@$SERVER_IP"
    fi
fi

echo ""
echo -e "${YELLOW}ℹ️  Rappel :${NC}"
echo "   - Accès root : CONSERVÉ (PermitRootLogin yes)"
echo "   - Utilisateur admin : Privilèges complets sudo"
echo "   - Utilisez admin pour toutes vos opérations quotidiennes"

