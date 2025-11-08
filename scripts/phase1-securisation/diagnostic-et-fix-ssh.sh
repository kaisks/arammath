#!/bin/bash
################################################################################
# Script : diagnostic-et-fix-ssh.sh
# Description : Diagnostic complet et correction du problème SSH
# À exécuter via Console IONOS
################################################################################

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🔍 Diagnostic et Correction SSH${NC}"
echo ""

# 1. Diagnostic SSH
echo "=== DIAGNOSTIC SSH ==="
echo ""

# Vérifier si SSH est installé
if ! command -v sshd &> /dev/null && ! command -v ssh &> /dev/null; then
    echo -e "${RED}❌ SSH n'est pas installé${NC}"
    echo "Installation..."
    apt-get update -qq
    apt-get install -y openssh-server -qq
else
    echo -e "${GREEN}✅ SSH est installé${NC}"
fi

# Identifier le service SSH
SSH_SERVICE=""
if systemctl list-units | grep -q "ssh.service"; then
    SSH_SERVICE="ssh"
elif systemctl list-units | grep -q "sshd.service"; then
    SSH_SERVICE="sshd"
else
    SSH_SERVICE="ssh"
fi

echo "Service SSH détecté : $SSH_SERVICE"
echo ""

# Statut SSH
echo "=== Statut SSH ==="
systemctl status $SSH_SERVICE --no-pager | head -5
echo ""

# 2. Démarrer SSH si nécessaire
if ! systemctl is-active --quiet $SSH_SERVICE; then
    echo -e "${YELLOW}🚀 Démarrage SSH...${NC}"
    systemctl start $SSH_SERVICE
    systemctl enable $SSH_SERVICE
    sleep 2
fi

# 3. Vérifier la configuration SSH
echo "=== Configuration SSH ==="
SSH_CONFIG="/etc/ssh/sshd_config"
if [ -f "$SSH_CONFIG" ]; then
    echo "Fichier de configuration : $SSH_CONFIG"
    grep -E "^Port|^#Port|^PermitRootLogin|^#PermitRootLogin|^PasswordAuthentication|^#PasswordAuthentication" $SSH_CONFIG | head -6
else
    echo -e "${RED}❌ Fichier de configuration SSH introuvable${NC}"
fi
echo ""

# 4. Vérifier que SSH écoute
echo "=== Ports en écoute ==="
if ss -tlnp 2>/dev/null | grep -q ":22 "; then
    echo -e "${GREEN}✅ SSH écoute sur le port 22${NC}"
    ss -tlnp | grep ":22 "
else
    echo -e "${RED}❌ SSH n'écoute PAS sur le port 22${NC}"
    echo "Vérification avec netstat..."
    netstat -tlnp 2>/dev/null | grep ":22 " || echo "Aucun service sur le port 22"
fi
echo ""

# 5. Diagnostic UFW
echo "=== Diagnostic UFW ==="
if command -v ufw &> /dev/null; then
    UFW_STATUS=$(ufw status | head -1)
    echo "Statut UFW : $UFW_STATUS"
    
    if echo "$UFW_STATUS" | grep -q "active"; then
        echo "Règles pour le port 22 :"
        ufw status | grep 22 || echo -e "${RED}❌ Port 22 non autorisé dans UFW${NC}"
        
        # Autoriser le port 22
        echo ""
        echo -e "${YELLOW}🔓 Autorisation du port 22 dans UFW...${NC}"
        ufw allow 22/tcp
        echo "✅ Port 22 autorisé"
    else
        echo -e "${YELLOW}UFW est désactivé${NC}"
    fi
else
    echo "UFW n'est pas installé"
fi
echo ""

# 6. Diagnostic iptables
echo "=== Diagnostic iptables ==="
if command -v iptables &> /dev/null; then
    echo "Règles iptables pour le port 22 :"
    iptables -L INPUT -n | grep 22 || echo -e "${YELLOW}Aucune règle spécifique pour le port 22${NC}"
    
    # Autoriser le port 22
    echo ""
    echo -e "${YELLOW}🔓 Autorisation du port 22 dans iptables...${NC}"
    iptables -I INPUT -p tcp --dport 22 -j ACCEPT
    echo "✅ Port 22 autorisé"
else
    echo "iptables non disponible"
fi
echo ""

# 7. Tester la configuration SSH
echo "=== Test Configuration SSH ==="
if sshd -t 2>/dev/null; then
    echo -e "${GREEN}✅ Configuration SSH valide${NC}"
else
    echo -e "${RED}❌ Erreur dans la configuration SSH${NC}"
    echo "Correction de la configuration..."
    # Restaurer une configuration de base
    cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S)
    
    # Configuration minimale
    sed -i 's/#*Port.*/Port 22/' /etc/ssh/sshd_config
    sed -i 's/#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
    sed -i 's/#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
    
    if sshd -t; then
        echo -e "${GREEN}✅ Configuration corrigée${NC}"
    fi
fi
echo ""

# 8. Redémarrer SSH
echo "=== Redémarrage SSH ==="
systemctl restart $SSH_SERVICE
sleep 3

# Vérifier que SSH a démarré
if systemctl is-active --quiet $SSH_SERVICE; then
    echo -e "${GREEN}✅ SSH redémarré avec succès${NC}"
else
    echo -e "${RED}❌ Erreur lors du redémarrage SSH${NC}"
    echo "Logs :"
    journalctl -u $SSH_SERVICE -n 10 --no-pager
fi
echo ""

# 9. Vérifications finales
echo "=========================================="
echo "=== VÉRIFICATIONS FINALES ==="
echo "=========================================="
echo ""

echo "=== Statut SSH ==="
systemctl status $SSH_SERVICE --no-pager | head -5
echo ""

echo "=== Port 22 en écoute ==="
ss -tlnp | grep ":22 " || netstat -tlnp | grep ":22 " || echo -e "${RED}❌ Port 22 non en écoute${NC}"
echo ""

echo "=== UFW ==="
ufw status | grep 22 || echo "UFW désactivé ou port 22 non trouvé"
echo ""

echo "=== Test de connexion locale ==="
if nc -zv localhost 22 2>/dev/null; then
    echo -e "${GREEN}✅ Port 22 accessible localement${NC}"
else
    echo -e "${RED}❌ Port 22 non accessible localement${NC}"
fi
echo ""

# 10. Résumé et instructions
echo "=========================================="
echo -e "${GREEN}✅ Diagnostic terminé${NC}"
echo "=========================================="
echo ""
echo "📋 Résumé :"
echo "  - SSH service : $SSH_SERVICE"
echo "  - Statut : $(systemctl is-active $SSH_SERVICE || echo 'inactif')"
echo "  - Port 22 : $(ss -tlnp | grep -q ':22 ' && echo 'en écoute' || echo 'non en écoute')"
echo "  - UFW : $(ufw status | grep -q 'active' && echo 'actif' || echo 'inactif')"
echo ""
echo "🧪 Testez depuis votre Mac :"
echo "  sshpass -p '3w5aMH7U' ssh root@87.106.40.167"
echo "  ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167"
echo ""
echo "⏳ Attendez 10-15 secondes avant de tester la connexion"

