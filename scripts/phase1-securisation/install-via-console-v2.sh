#!/bin/bash
################################################################################
# Script à copier-coller dans la Console IONOS
# Configuration complète avec :
# - Accès root CONSERVÉ
# - Utilisateur admin avec TOUS les privilèges
# - Mot de passe root : 3w5aMH7U
################################################################################

NEW_USER="admin"
PUB_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto"

echo "🚀 Début de la configuration..."
echo "📝 Accès root : CONSERVÉ"
echo "📝 Utilisateur admin : Privilèges complets"
echo ""

# 1. Mise à jour
echo "📦 Mise à jour du système..."
apt-get update -qq
apt-get upgrade -y -qq

# 2. Installation outils
echo "📦 Installation des outils..."
apt-get install -y openssh-server ufw fail2ban unattended-upgrades curl wget vim nano htop

# 3. SSH
echo "🔐 Démarrage SSH..."
systemctl start ssh
systemctl enable ssh

# 4. Créer admin avec TOUS les privilèges
echo "👤 Création utilisateur $NEW_USER avec privilèges complets..."
if ! id "$NEW_USER" &>/dev/null; then
    useradd -m -s /bin/bash "$NEW_USER"
fi

# Ajouter aux groupes système importants
usermod -aG sudo "$NEW_USER"
usermod -aG adm "$NEW_USER"
usermod -aG systemd-journal "$NEW_USER"

# Sudo sans mot de passe pour TOUT
echo "$NEW_USER ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$NEW_USER"
chmod 440 "/etc/sudoers.d/$NEW_USER"

# Vérifier la configuration sudo
visudo -c -f /etc/sudoers.d/$NEW_USER && echo "✅ Configuration sudo valide"

echo "✅ Utilisateur $NEW_USER créé avec privilèges complets"

# 5. Clés SSH admin
echo "🔑 Configuration clés SSH admin..."
mkdir -p "/home/$NEW_USER/.ssh"
echo "$PUB_KEY" > "/home/$NEW_USER/.ssh/authorized_keys"
chmod 700 "/home/$NEW_USER/.ssh"
chmod 600 "/home/$NEW_USER/.ssh/authorized_keys"
chown -R "$NEW_USER:$NEW_USER" "/home/$NEW_USER/.ssh"
echo "✅ Clés SSH configurées pour admin"

# 6. Clés SSH root
echo "🔑 Configuration clés SSH root..."
mkdir -p "/root/.ssh"
echo "$PUB_KEY" >> "/root/.ssh/authorized_keys"
chmod 700 "/root/.ssh"
chmod 600 "/root/.ssh/authorized_keys"
echo "✅ Clés SSH configurées pour root"

# 7. Configuration SSH - GARDER root
echo "🔐 Configuration SSH (root conservé)..."
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S)

# GARDER PermitRootLogin yes (ne PAS désactiver root)
sed -i 's/#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/PermitRootLogin no/PermitRootLogin yes/' /etc/ssh/sshd_config

# Autoriser authentification par mot de passe ET clés
sed -i 's/#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
sed -i 's/PasswordAuthentication no/PasswordAuthentication yes/' /etc/ssh/sshd_config

# Sécurisations
grep -q "^MaxAuthTries" /etc/ssh/sshd_config || echo "MaxAuthTries 3" >> /etc/ssh/sshd_config
grep -q "^ClientAliveInterval" /etc/ssh/sshd_config || echo "ClientAliveInterval 300" >> /etc/ssh/sshd_config
grep -q "^ClientAliveCountMax" /etc/ssh/sshd_config || echo "ClientAliveCountMax 2" >> /etc/ssh/sshd_config

# Test et redémarrage
if sshd -t; then
    systemctl restart ssh
    echo "✅ SSH redémarré avec succès"
else
    echo "⚠️ Erreur dans la configuration SSH"
fi

# 8. UFW
echo "🔥 Configuration UFW..."
ufw --force disable
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH'
ufw allow 80/tcp comment 'HTTP'
ufw allow 443/tcp comment 'HTTPS'
ufw --force enable
echo "✅ UFW configuré"

# 9. Fail2ban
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

systemctl enable fail2ban
systemctl restart fail2ban
echo "✅ Fail2ban configuré"

# 10. Mises à jour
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

systemctl enable unattended-upgrades
systemctl restart unattended-upgrades
echo "✅ Mises à jour automatiques configurées"

# 11. Résumé final
echo ""
echo "=========================================="
echo "✅ Configuration terminée !"
echo "=========================================="
echo ""
echo "📊 Statut :"
systemctl status ssh --no-pager | head -2
echo ""
ufw status | head -3
echo ""
sudo fail2ban-client status | head -3
echo ""
echo "👤 Utilisateur admin :"
id $NEW_USER
groups $NEW_USER
echo ""
echo "🔑 Accès SSH configuré pour :"
echo "   ✅ root (accès conservé)"
echo "   ✅ $NEW_USER (privilèges complets)"
echo ""
echo "📝 Configuration SSH :"
echo "   - PermitRootLogin: yes"
echo "   - PasswordAuthentication: yes"
echo ""
echo "✅ Vous pouvez maintenant vous connecter :"
echo "   ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167"
echo "   ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167"
echo ""
echo "💡 Utilisez l'utilisateur admin pour toutes vos opérations !"

