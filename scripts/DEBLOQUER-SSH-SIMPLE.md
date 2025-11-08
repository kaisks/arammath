# 🚨 DÉBLOQUER SSH - COMMANDES EXACTES

## ⚡ Solution Rapide (Console IONOS)

**Copiez-collez TOUT ce bloc d'un coup dans la Console IONOS :**

```bash
#!/bin/bash
# Déblocage SSH complet

echo "🔓 Déblocage du port 22 SSH..."

# 1. Démarrer SSH
systemctl start ssh 2>/dev/null || systemctl start sshd 2>/dev/null
systemctl enable ssh 2>/dev/null || systemctl enable sshd 2>/dev/null

# 2. Autoriser port 22 dans UFW
ufw allow 22/tcp 2>/dev/null

# 3. Autoriser port 22 dans iptables
iptables -I INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null
iptables-save > /etc/iptables/rules.v4 2>/dev/null || iptables-save > /etc/iptables.rules 2>/dev/null || true

# 4. Vérifier que SSH écoute
if ! ss -tlnp | grep -q ":22 "; then
    echo "SSH n'écoute pas, redémarrage..."
    systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null
    sleep 2
fi

# 5. Redémarrer SSH
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null

# 6. Attendre
sleep 3

# 7. Vérifications
echo ""
echo "=========================================="
echo "✅ Vérifications :"
echo "=========================================="
echo ""
echo "=== Statut SSH ==="
systemctl status ssh --no-pager 2>/dev/null | head -3 || systemctl status sshd --no-pager 2>/dev/null | head -3
echo ""
echo "=== Port 22 ==="
ss -tlnp | grep :22 || netstat -tlnp | grep :22 || echo "Port 22 non trouvé"
echo ""
echo "=== UFW ==="
ufw status | grep 22 || echo "UFW : Port 22 non trouvé"
echo ""
echo "=== iptables ==="
iptables -L INPUT -n | grep 22 || echo "iptables : Port 22 non trouvé"
echo ""
echo "=========================================="
echo "✅ Commande terminée"
echo "=========================================="
echo ""
echo "⏳ Attendez 10 secondes puis testez depuis votre Mac :"
echo "   sshpass -p '3w5aMH7U' ssh root@87.106.40.167"
```

---

## 🔍 Diagnostic si Ça Ne Fonctionne Pas

**Si après avoir exécuté les commandes ci-dessus, SSH ne fonctionne toujours pas :**

```bash
# 1. Vérifier que SSH est installé
which sshd || which ssh

# Si pas installé
apt-get update
apt-get install -y openssh-server

# 2. Vérifier la configuration SSH
sshd -t

# 3. Vérifier les logs
journalctl -u ssh -n 30 --no-pager
# OU
journalctl -u sshd -n 30 --no-pager

# 4. Vérifier que rien n'écoute déjà sur le port 22
netstat -tlnp | grep :22
ss -tlnp | grep :22

# 5. Vérifier le firewall système
iptables -L -n -v
```

---

## 🆘 Solution de Secours

**Si rien ne fonctionne, réinstallez SSH :**

```bash
# Réinstaller SSH
apt-get update
apt-get install --reinstall openssh-server

# Reconfigurer SSH
systemctl start ssh
systemctl enable ssh

# Autoriser port 22
ufw allow 22/tcp
iptables -I INPUT -p tcp --dport 22 -j ACCEPT

# Redémarrer
systemctl restart ssh
```

---

## ✅ Après Déblocage

**Testez depuis votre Mac :**

```bash
# Test 1 : Avec mot de passe
sshpass -p "3w5aMH7U" ssh root@87.106.40.167

# Test 2 : Avec clé SSH
ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167

# Test 3 : Avec admin (si créé)
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

---

## 📝 Checklist

- [ ] Console IONOS ouverte
- [ ] Commandes ci-dessus exécutées
- [ ] Attendu 10 secondes
- [ ] Testé depuis Mac : `sshpass -p "3w5aMH7U" ssh root@87.106.40.167`
- [ ] Si ça fonctionne → Installer Docker avec admin

---

**Copiez-collez le premier bloc de commandes dans la Console IONOS, attendez 10 secondes, puis testez !**







