# 🔄 Réinitialisation Complète - Repartir à Zéro

## ⚡ Commande Unique pour Console IONOS

**Copiez-collez cette commande complète dans la Console IONOS :**

```bash
#!/bin/bash
# Réinitialisation complète

echo "🔄 Réinitialisation..."

# UFW
ufw --force disable && ufw --force reset && ufw default deny incoming && ufw default allow outgoing && ufw allow 22/tcp && ufw allow 80/tcp && ufw allow 443/tcp && ufw --force enable

# iptables
iptables -F && iptables -X && iptables -P INPUT ACCEPT && iptables -I INPUT -p tcp --dport 22 -j ACCEPT

# SSH
systemctl stop ssh 2>/dev/null || systemctl stop sshd 2>/dev/null
cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S) 2>/dev/null
cat > /etc/ssh/sshd_config << 'EOF'
Port 22
PermitRootLogin yes
PasswordAuthentication yes
PubkeyAuthentication yes
X11Forwarding no
UsePAM yes
ClientAliveInterval 300
ClientAliveCountMax 2
MaxAuthTries 6
EOF
sshd -t && systemctl start ssh && systemctl enable ssh

# Supprimer admin
pkill -u admin 2>/dev/null; sleep 2; deluser admin 2>/dev/null; rm -rf /home/admin 2>/dev/null; rm -f /etc/sudoers.d/admin 2>/dev/null

# Nettoyer Docker
docker stop $(docker ps -aq) 2>/dev/null; docker rm $(docker ps -aq) 2>/dev/null

# Nettoyer fichiers
rm -rf /tmp/docker-test /tmp/docker-install /opt/docker-test 2>/dev/null

# Vérifications
echo ""
echo "✅ Réinitialisation terminée !"
echo ""
systemctl status ssh --no-pager | head -3
ss -tlnp | grep :22
ufw status | head -3
echo ""
echo "🔑 Connexion : sshpass -p '3w5aMH7U' ssh root@87.106.40.167"
```

---

## 📋 Script Complet (Fichier)

**Ou utilisez le fichier complet :**
- `reset-complet.sh` - Script détaillé avec toutes les étapes

**Pour l'utiliser :**
```bash
# Dans la Console IONOS
bash reset-complet.sh
```

---

## ✅ Après Réinitialisation

**Le serveur sera dans un état propre :**
- ✅ SSH fonctionnel (port 22 ouvert)
- ✅ Root accessible avec mot de passe
- ✅ UFW configuré de base
- ✅ Utilisateur admin supprimé (si existait)
- ✅ Conteneurs Docker arrêtés (si existaient)

**Testez la connexion :**
```bash
sshpass -p "3w5aMH7U" ssh root@87.106.40.167
```

**Puis vous pourrez :**
1. Recréer l'utilisateur admin avec les scripts Phase 1
2. Installer Docker avec les scripts Phase 2
3. Tout configurer proprement

---

## 🎯 Résumé

**Commande rapide (une ligne) :**
```bash
ufw --force reset && ufw allow 22/tcp && ufw allow 80/tcp && ufw allow 443/tcp && ufw --force enable && iptables -F && iptables -I INPUT -p tcp --dport 22 -j ACCEPT && systemctl restart ssh && echo "✅ Réinitialisé"
```

**Script complet :** Voir `reset-complet.sh`

Copiez-collez la commande dans la Console IONOS pour tout réinitialiser !







