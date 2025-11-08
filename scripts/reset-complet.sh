#!/bin/bash
################################################################################
# Script : reset-complet.sh
# Description : Réinitialisation complète du serveur - Repartir à zéro
# À exécuter via Console IONOS
################################################################################

set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🔄 Réinitialisation Complète du Serveur${NC}"
echo ""

# Vérifier qu'on est root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}❌ Ce script doit être exécuté en tant que root${NC}"
    exit 1
fi

# 1. Arrêter tous les conteneurs Docker
echo "🐳 Arrêt des conteneurs Docker..."
docker stop $(docker ps -aq) 2>/dev/null
docker rm $(docker ps -aq) 2>/dev/null

# 2. Désinstaller Docker (optionnel - décommentez si nécessaire)
# echo "🗑️ Désinstallation de Docker..."
# apt-get remove -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null
# apt-get purge -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null

# 3. Réinitialiser UFW
echo "🔥 Réinitialisation UFW..."
ufw --force disable
ufw --force reset
ufw default deny incoming
ufw default allow outgoing
ufw allow 22/tcp comment 'SSH'
ufw allow 80/tcp comment 'HTTP'
ufw allow 443/tcp comment 'HTTPS'
ufw --force enable

# 4. Réinitialiser iptables
echo "🛡️ Réinitialisation iptables..."
iptables -F
iptables -X
iptables -t nat -F
iptables -t nat -X
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT
iptables -I INPUT -p tcp --dport 22 -j ACCEPT

# 5. Supprimer l'utilisateur admin (si existe)
echo "👤 Suppression de l'utilisateur admin..."
if id admin &>/dev/null; then
    # Arrêter les processus de admin
    pkill -u admin 2>/dev/null
    sleep 2
    
    # Supprimer l'utilisateur
    deluser admin 2>/dev/null
    rm -rf /home/admin 2>/dev/null
    rm -f /etc/sudoers.d/admin 2>/dev/null
    echo "✅ Utilisateur admin supprimé"
fi

# 6. Réinitialiser SSH
echo "🔐 Réinitialisation SSH..."
systemctl stop ssh 2>/dev/null || systemctl stop sshd 2>/dev/null
systemctl stop fail2ban 2>/dev/null

# Restaurer la configuration SSH par défaut
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S) 2>/dev/null

# Configuration SSH de base
cat > /etc/ssh/sshd_config << 'SSH_EOF'
# Configuration SSH de base
Port 22
PermitRootLogin yes
PasswordAuthentication yes
PubkeyAuthentication yes
X11Forwarding no
UsePAM yes
ClientAliveInterval 300
ClientAliveCountMax 2
MaxAuthTries 6
SSH_EOF

# Tester la configuration
if sshd -t; then
    systemctl start ssh 2>/dev/null || systemctl start sshd 2>/dev/null
    systemctl enable ssh 2>/dev/null || systemctl enable sshd 2>/dev/null
    echo "✅ SSH réinitialisé"
else
    echo "⚠️ Erreur dans la config SSH"
fi

# 7. Réinitialiser fail2ban
echo "🛡️ Réinitialisation fail2ban..."
systemctl stop fail2ban 2>/dev/null
rm -f /etc/fail2ban/jail.local 2>/dev/null
systemctl start fail2ban 2>/dev/null

# 8. Nettoyer les fichiers temporaires
echo "🧹 Nettoyage..."
rm -rf /tmp/docker-test 2>/dev/null
rm -rf /tmp/docker-install 2>/dev/null
rm -rf /opt/docker-test 2>/dev/null

# 9. Vérifications finales
echo ""
echo "=========================================="
echo "✅ Réinitialisation terminée !"
echo "=========================================="
echo ""
echo "📊 État actuel :"
echo ""
echo "=== SSH ==="
systemctl status ssh --no-pager 2>/dev/null | head -3 || systemctl status sshd --no-pager 2>/dev/null | head -3
echo ""
echo "=== Port 22 ==="
ss -tlnp | grep :22 || netstat -tlnp | grep :22 || echo "Port 22 non trouvé"
echo ""
echo "=== UFW ==="
ufw status | head -5
echo ""
echo "=== Utilisateurs ==="
echo "Root : $(id root 2>/dev/null | cut -d' ' -f1)"
echo "Admin : $(id admin 2>/dev/null | cut -d' ' -f1 || echo 'n\'existe pas')"
echo ""
echo "=========================================="
echo "✅ Serveur réinitialisé"
echo "=========================================="
echo ""
echo "🔑 Accès :"
echo "   - Root : sshpass -p '3w5aMH7U' ssh root@87.106.40.167"
echo "   - Ou avec clé : ssh root@87.106.40.167"
echo ""
echo "📝 Prochaines étapes :"
echo "   1. Se connecter en root"
echo "   2. Exécuter les scripts de configuration Phase 1"
echo "   3. Créer l'utilisateur admin si nécessaire"

