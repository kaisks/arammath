# 🔧 Correction "Connection Refused" SSH

## 🚨 Problème : `ssh: connect to host 87.106.40.167 port 22: Connection refused`

Ce problème signifie que SSH ne répond pas aux connexions externes. Voici comment le résoudre.

---

## 🔍 Solution Rapide (Via Console IONOS)

**Copiez-collez cette commande complète dans la Console IONOS :**

```bash
# Diagnostic et correction automatique
systemctl start ssh 2>/dev/null || systemctl start sshd 2>/dev/null
systemctl enable ssh 2>/dev/null || systemctl enable sshd 2>/dev/null
ufw allow 22/tcp
iptables -I INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null
sleep 3
systemctl status ssh --no-pager | head -5 || systemctl status sshd --no-pager | head -5
ss -tlnp | grep :22
```

---

## 📋 Script Complet de Diagnostic et Correction

**Pour un diagnostic complet, utilisez le script :**

```bash
# Via Console IONOS, copiez-collez tout le contenu de :
# phase1-securisation/diagnostic-et-fix-ssh.sh
```

**OU copiez-collez directement ceci :**

```bash
#!/bin/bash
# Diagnostic et correction SSH

# 1. Installer SSH si nécessaire
if ! command -v sshd &> /dev/null; then
    apt-get update -qq && apt-get install -y openssh-server -qq
fi

# 2. Identifier le service
SSH_SERVICE="ssh"
systemctl list-units | grep -q "sshd.service" && SSH_SERVICE="sshd"

# 3. Démarrer SSH
systemctl start $SSH_SERVICE
systemctl enable $SSH_SERVICE

# 4. Autoriser port 22
ufw allow 22/tcp 2>/dev/null
iptables -I INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null

# 5. Corriger configuration SSH si nécessaire
if ! sshd -t 2>/dev/null; then
    cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S)
    sed -i 's/#*Port.*/Port 22/' /etc/ssh/sshd_config
    sed -i 's/#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
    sed -i 's/#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
fi

# 6. Redémarrer SSH
systemctl restart $SSH_SERVICE
sleep 3

# 7. Vérifications
echo "=== Résultat ==="
systemctl status $SSH_SERVICE --no-pager | head -3
echo ""
ss -tlnp | grep :22 || netstat -tlnp | grep :22
echo ""
echo "✅ Correction terminée"
```

---

## 🔍 Diagnostic Étape par Étape

**Si vous préférez diagnostiquer manuellement :**

### Étape 1 : Vérifier que SSH est Installé et Démarré

```bash
# Vérifier l'installation
which sshd || which ssh

# Si pas installé
apt-get update
apt-get install -y openssh-server

# Démarrer SSH
systemctl start ssh
systemctl enable ssh

# Vérifier le statut
systemctl status ssh
```

### Étape 2 : Vérifier que SSH Écoute sur le Port 22

```bash
# Vérifier les ports en écoute
ss -tlnp | grep :22
# OU
netstat -tlnp | grep :22

# Si rien n'apparaît, SSH n'écoute pas
```

### Étape 3 : Vérifier UFW (Firewall)

```bash
# Vérifier le statut
ufw status

# Si actif, vérifier les règles pour le port 22
ufw status | grep 22

# Si le port 22 n'est pas autorisé
ufw allow 22/tcp
```

### Étape 4 : Vérifier iptables (Firewall Système)

```bash
# Vérifier les règles
iptables -L INPUT -n | grep 22

# Si le port 22 est bloqué, l'autoriser
iptables -I INPUT -p tcp --dport 22 -j ACCEPT
```

### Étape 5 : Vérifier la Configuration SSH

```bash
# Tester la configuration
sshd -t

# Si erreur, vérifier le fichier
cat /etc/ssh/sshd_config | grep -E "Port|PermitRootLogin|PasswordAuthentication"

# S'assurer que le port est 22
sed -i 's/#*Port.*/Port 22/' /etc/ssh/sshd_config
```

### Étape 6 : Redémarrer SSH

```bash
# Redémarrer
systemctl restart ssh

# Vérifier les logs en cas d'erreur
journalctl -u ssh -n 20 --no-pager
```

---

## ✅ Vérifications Finales

**Après avoir exécuté les corrections, vérifiez :**

```bash
# 1. SSH est actif
systemctl status ssh | grep "Active:"

# 2. Port 22 est en écoute
ss -tlnp | grep :22

# 3. UFW autorise le port 22
ufw status | grep 22

# 4. Test local
nc -zv localhost 22
```

**Si tout est OK, vous devriez voir :**
- SSH : `Active: active (running)`
- Port 22 : `LISTEN` avec `sshd`
- UFW : `22/tcp` dans les règles

---

## 🧪 Test de Connexion

**Depuis votre Mac, attendez 10-15 secondes puis testez :**

```bash
# Test avec mot de passe
sshpass -p "3w5aMH7U" ssh root@87.106.40.167

# Test avec clé SSH
ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167
```

---

## 🆘 Si Ça Ne Fonctionne Toujours Pas

1. **Vérifiez les logs SSH** :
   ```bash
   journalctl -u ssh -n 50 --no-pager
   ```

2. **Vérifiez que le serveur est accessible** :
   ```bash
   ping 87.106.40.167
   ```

3. **Vérifiez depuis l'extérieur** :
   ```bash
   nc -zv 87.106.40.167 22
   ```

4. **Consultez l'interface IONOS** pour voir si le serveur est actif

5. **Contactez le support IONOS** si le problème persiste

---

## 📝 Fichiers Utiles

- **`phase1-securisation/diagnostic-et-fix-ssh.sh`** - Script complet de diagnostic
- **`phase1-securisation/debloquer-port22.sh`** - Script simple pour débloquer le port 22

---

## ✨ Dictée à Thème : Le Monde Magique

### 🎩 Thème Magique

**Des mots liés au thème "magique" :**

- un conte de fée
- une baguette
- le chapeau
- des cartes
- le grimoire
- la potion
- un lapin
- la colombe
- des tours de magie
- une école de magie

**Des mots de la même famille :**

- un magicien – une magicienne
- un mage - la magie
- magiquement

**Des verbes liés au thème "magique" :**

- disparaître
- apparaître
- imaginer
- émerveiller
- rêver

**Des mots liés au thème "magique" :**

- le rêve
- les paillettes
- les étoiles

**Mots de même sens :**

- imaginaire, inventé, merveilleux, imaginé, extraordinaire, fantastique

**Mots de sens contraire :**

- normal, vrai, réel, naturel

