#!/bin/bash

################################################################################
# Script : connect-admin.sh
# Description : Script pour configurer et tester la connexion avec admin
################################################################################

SERVER_IP="87.106.40.167"
ROOT_PASS="3w5aMH7U"
NEW_USER="admin"
SSH_KEY="$HOME/.ssh/id_ed25519_ionos"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}🔐 Configuration de la Connexion Admin${NC}"
echo ""

# 1. Vérifier/Générer les clés SSH
if [ ! -f "$SSH_KEY" ]; then
    echo "📝 Génération des clés SSH..."
    ssh-keygen -t ed25519 -f "$SSH_KEY" -N "" -C "ionos-vps"
    echo -e "${GREEN}✅ Clés générées${NC}"
else
    echo -e "${GREEN}✅ Clés SSH existantes trouvées${NC}"
fi

# 2. Afficher la clé publique
echo ""
echo -e "${YELLOW}Votre clé publique :${NC}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
cat "${SSH_KEY}.pub"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# 3. Tester la connexion avec admin
echo -e "${YELLOW}Tentative de connexion avec $NEW_USER...${NC}"
if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o PasswordAuthentication=no \
    -i "$SSH_KEY" "$NEW_USER@$SERVER_IP" "echo '✅ Connexion réussie !' && id" 2>/dev/null; then
    echo ""
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}✅ Connexion avec admin fonctionne !${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo "Vous pouvez maintenant vous connecter avec :"
    echo "  ssh -i $SSH_KEY $NEW_USER@$SERVER_IP"
    echo ""
    exit 0
fi

# 4. Si la connexion échoue, aider à configurer
echo -e "${YELLOW}⚠️  La connexion automatique a échoué${NC}"
echo ""
echo "Configuration manuelle nécessaire :"
echo ""
echo "1. Connectez-vous en root :"
echo "   sshpass -p \"$ROOT_PASS\" ssh root@$SERVER_IP"
echo ""
echo "2. Sur le serveur, exécutez :"
echo "   mkdir -p /home/$NEW_USER/.ssh"
echo "   nano /home/$NEW_USER/.ssh/authorized_keys"
echo ""
echo "3. Collez votre clé publique (affichée ci-dessus), sauvegardez"
echo ""
echo "4. Configurez les permissions :"
echo "   chmod 700 /home/$NEW_USER/.ssh"
echo "   chmod 600 /home/$NEW_USER/.ssh/authorized_keys"
echo "   chown -R $NEW_USER:$NEW_USER /home/$NEW_USER/.ssh"
echo ""
echo "5. Déconnectez-vous et testez :"
echo "   ssh -i $SSH_KEY $NEW_USER@$SERVER_IP"
echo ""

# 5. Option : Essayer de configurer automatiquement
read -p "Voulez-vous essayer de configurer automatiquement ? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    PUB_KEY=$(cat "${SSH_KEY}.pub")
    echo ""
    echo "📤 Configuration de la clé sur le serveur..."
    
    if sshpass -p "$ROOT_PASS" ssh -o StrictHostKeyChecking=no root@"$SERVER_IP" << EOF 2>/dev/null; then
mkdir -p /home/$NEW_USER/.ssh
echo '$PUB_KEY' > /home/$NEW_USER/.ssh/authorized_keys
chmod 700 /home/$NEW_USER/.ssh
chmod 600 /home/$NEW_USER/.ssh/authorized_keys
chown -R $NEW_USER:$NEW_USER /home/$NEW_USER/.ssh
echo "Configuration terminée"
EOF
        echo -e "${GREEN}✅ Clé configurée sur le serveur${NC}"
        echo ""
        echo "⏳ Attente de 3 secondes..."
        sleep 3
        
        # Tester la connexion
        if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -i "$SSH_KEY" \
            "$NEW_USER@$SERVER_IP" "echo '✅ Connexion réussie !' && id" 2>/dev/null; then
            echo ""
            echo -e "${GREEN}========================================${NC}"
            echo -e "${GREEN}✅ Connexion avec admin fonctionne !${NC}"
            echo -e "${GREEN}========================================${NC}"
        else
            echo -e "${YELLOW}⚠️  La connexion automatique a échoué${NC}"
            echo "Essayez manuellement ou vérifiez la configuration SSH sur le serveur"
        fi
    else
        echo -e "${RED}❌ Impossible de se connecter en root${NC}"
        echo "Connectez-vous manuellement et suivez les instructions ci-dessus"
    fi
fi

