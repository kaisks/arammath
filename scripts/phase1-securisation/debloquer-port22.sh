#!/bin/bash
################################################################################
# Script : debloquer-port22.sh
# Description : Débloque le port 22 pour permettre les connexions SSH depuis l'extérieur
# À exécuter via Console IONOS si SSH est bloqué
################################################################################

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}🔓 Déblocage du port 22 SSH${NC}"
echo ""

# 1. Démarrer SSH s'il n'est pas actif
echo "🔐 Vérification SSH..."
if ! systemctl is-active --quiet ssh && ! systemctl is-active --quiet sshd; then
    echo "Démarrage SSH..."
    systemctl start ssh 2>/dev/null || systemctl start sshd 2>/dev/null
    systemctl enable ssh 2>/dev/null || systemctl enable sshd 2>/dev/null
fi

# 2. Autoriser le port 22 dans UFW
echo "🔥 Configuration UFW..."
ufw allow 22/tcp 2>/dev/null
echo "Port 22 autorisé dans UFW"

# 3. Autoriser le port 22 dans iptables (si utilisé)
echo "🛡️ Configuration iptables..."
if command -v iptables &> /dev/null; then
    iptables -I INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null
    echo "Port 22 autorisé dans iptables"
fi

# 4. Redémarrer SSH
echo "🔄 Redémarrage SSH..."
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null

# 5. Attendre un peu
sleep 2

# 6. Vérifications
echo ""
echo "=========================================="
echo "✅ Port 22 débloqué !"
echo "=========================================="
echo ""
echo "📊 Vérifications :"
echo ""
echo "=== SSH Status ==="
systemctl status ssh --no-pager 2>/dev/null | head -3 || systemctl status sshd --no-pager 2>/dev/null | head -3
echo ""
echo "=== UFW Rules ==="
ufw status | grep 22
echo ""
echo "=== Port Listening ==="
ss -tlnp | grep :22 || netstat -tlnp | grep :22
echo ""
echo "✅ Vous pouvez maintenant vous connecter :"
echo "   ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167"
echo "   sshpass -p '3w5aMH7U' ssh root@87.106.40.167"

