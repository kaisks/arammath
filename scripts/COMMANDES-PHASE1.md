# 📋 Commandes Exactes - Phase 1 : Sécurisation Initiale

## Serveur : 87.106.40.167

Ce document contient **toutes les commandes exactes** à exécuter pour sécuriser votre serveur.

---

## 🔐 ÉTAPE 1 : Préparation sur Votre Machine Locale

### 1.1 Générer les Clés SSH (si pas déjà fait)

```bash
ssh-keygen -t ed25519 -C "votre-email@example.com" -f ~/.ssh/id_ed25519_ionos
```

**Répondez aux questions :**
- Passphrase : Recommandé (mais optionnel pour automatisation)
- Confirmer la passphrase

### 1.2 Copier les Scripts sur le Serveur

**Option A : Depuis le dossier `servers/`**

```bash
cd /Users/kaisksouri/work/servers
scp -r phase1-securisation root@87.106.40.167:/root/
```

**Option B : Avec rsync (recommandé)**

```bash
cd /Users/kaisksouri/work/servers
rsync -avz --progress phase1-securisation/ root@87.106.40.167:/root/phase1-securisation/
```

### 1.3 Copier la Clé Publique SSH sur le Serveur

```bash
ssh-copy-id -i ~/.ssh/id_ed25519_ionos.pub root@87.106.40.167
```

**Ou manuellement :**

```bash
cat ~/.ssh/id_ed25519_ionos.pub | ssh root@87.106.40.167 "mkdir -p ~/.ssh && cat >> ~/.ssh/authorized_keys && chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys"
```

---

## 🖥️ ÉTAPE 2 : Connexion au Serveur

```bash
ssh root@87.106.40.167
```

**Vérifier que vous êtes bien connecté :**

```bash
whoami
# Devrait afficher : root

hostname
# Devrait afficher le nom du serveur
```

---

## 📁 ÉTAPE 3 : Préparation des Scripts

```bash
cd /root/phase1-securisation
chmod +x *.sh
ls -la
```

**Vous devriez voir :**
- 01-create-user.sh
- 02-ssh-keys.sh
- 03-firewall.sh
- 04-fail2ban.sh
- 05-auto-updates.sh

---

## 👤 ÉTAPE 4 : Créer l'Utilisateur Non-Root

```bash
export NEW_USER="admin"
./01-create-user.sh
```

**Résultat attendu :**
```
========================================
Création de l'utilisateur admin
========================================
Création de l'utilisateur admin...
Définition d'un mot de passe temporaire...
Ajout de admin au groupe sudo...
Configuration du répertoire SSH...
Utilisateur admin créé avec succès !
```

**Vérifier :**

```bash
id admin
# Devrait afficher les informations de l'utilisateur

su - admin
sudo whoami
# Devrait afficher : root
exit  # Retourner à root
```

---

## 🔑 ÉTAPE 5 : Configurer SSH (IMPORTANT)

### 5.1 Copier Votre Clé Publique pour le Nouvel Utilisateur

**Depuis votre machine locale (dans un NOUVEAU terminal) :**

```bash
ssh-copy-id -i ~/.ssh/id_ed25519_ionos.pub root@87.106.40.167
```

**Puis copier aussi pour l'utilisateur admin :**

```bash
cat ~/.ssh/id_ed25519_ionos.pub | ssh root@87.106.40.167 "cat >> /home/admin/.ssh/authorized_keys && chown admin:admin /home/admin/.ssh/authorized_keys && chmod 600 /home/admin/.ssh/authorized_keys"
```

**Vérifier sur le serveur :**

```bash
cat /home/admin/.ssh/authorized_keys
# Doit contenir votre clé publique
```

### 5.2 Configurer SSH sur le Serveur

**⚠️ NE FERMEZ PAS CETTE SESSION ROOT !**

```bash
export NEW_USER="admin"
export SSH_PORT="22"
./02-ssh-keys.sh
```

**Répondez aux questions si demandées.**

**Résultat attendu :**
```
========================================
Configuration SSH Sécurisée
========================================
Sauvegarde de la configuration SSH...
Configuration de SSH...
Test de la configuration SSH...
Configuration SSH valide
Redémarrage du service SSH...
Service SSH redémarré avec succès
```

---

## ✅ ÉTAPE 6 : Tester la Nouvelle Connexion SSH

**Dans un NOUVEAU terminal sur votre machine locale :**

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

**Si la connexion fonctionne :**
- ✅ Vous pouvez fermer la session root
- ✅ Continuer avec les étapes suivantes en tant que `admin`

**Si la connexion ne fonctionne PAS :**
- ❌ **NE FERMEZ PAS** la session root
- ❌ Vérifiez les étapes précédentes
- ❌ Consultez la section "Dépannage" ci-dessous

---

## 🔥 ÉTAPE 7 : Configurer le Firewall UFW

**Sur le serveur (avec l'utilisateur admin si connexion OK) :**

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
cd /root/phase1-securisation

export SSH_PORT="22"
sudo ./03-firewall.sh
```

**Répondez aux questions :**
- Autoriser Portainer (port 9000) ? `y` ou `n` selon vos besoins
- Confirmer l'activation d'UFW ? `y`

**Vérifier :**

```bash
sudo ufw status verbose
```

---

## 🛡️ ÉTAPE 8 : Installer Fail2ban

```bash
sudo ./04-fail2ban.sh
```

**Vérifier :**

```bash
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

---

## 🔄 ÉTAPE 9 : Configurer les Mises à Jour Automatiques

```bash
sudo ./05-auto-updates.sh
```

**Répondez aux questions :**
- Activer le redémarrage automatique ? `y` ou `n`
- Si `y`, quelle heure ? (ex: `02:00`)

**Vérifier :**

```bash
cat /etc/apt/apt.conf.d/20auto-upgrades
cat /etc/apt/apt.conf.d/50unattended-upgrades | grep -E "(Automatic-Reboot|Allowed-Origins)"
```

---

## ✅ VALIDATION FINALE

Exécutez ces commandes pour vérifier que tout est correct :

```bash
# 1. Vérifier l'utilisateur
id admin
sudo -l

# 2. Vérifier SSH
sudo sshd -T | grep -E "(PasswordAuthentication|PermitRootLogin|Port)"
# Résultat attendu :
# PasswordAuthentication no
# PermitRootLogin no
# Port 22

# 3. Vérifier UFW
sudo ufw status verbose
# Doit montrer : Status: active
# Ports 22, 80, 443 doivent être ouverts

# 4. Vérifier Fail2ban
sudo fail2ban-client status
sudo fail2ban-client status sshd
# Doit montrer : Status: active

# 5. Vérifier les mises à jour
sudo systemctl status unattended-upgrades
```

---

## 🔧 DÉPANNAGE RAPIDE

### Problème : Impossible de se connecter avec le nouvel utilisateur

```bash
# Depuis la session root (si toujours ouverte)
# Vérifier les permissions
ls -la /home/admin/.ssh/
# Doit être : drwx------ et -rw-------

# Corriger si nécessaire
chmod 700 /home/admin/.ssh
chmod 600 /home/admin/.ssh/authorized_keys
chown -R admin:admin /home/admin/.ssh

# Vérifier les logs SSH
sudo tail -20 /var/log/auth.log
```

### Problème : UFW bloque votre connexion

```bash
# Via console IONOS ou session root restante
sudo ufw disable
sudo ufw allow 22/tcp
sudo ufw enable
```

### Problème : Fail2ban vous a banni

```bash
# Trouver votre IP
curl ifconfig.me

# Débannir votre IP
sudo fail2ban-client set sshd unban <VOTRE_IP>
```

---

## 📝 CONFIGURATION SSH LOCALE (Optionnel)

Pour simplifier les connexions futures, ajoutez à `~/.ssh/config` :

```bash
cat >> ~/.ssh/config << 'EOF'

Host ionos-vps
    HostName 87.106.40.167
    User admin
    IdentityFile ~/.ssh/id_ed25519_ionos
    Port 22
    ServerAliveInterval 60
    ServerAliveCountMax 3
EOF

chmod 600 ~/.ssh/config
```

Ensuite, connectez-vous simplement avec :

```bash
ssh ionos-vps
```

---

## 🎉 Phase 1 Terminée !

Vous avez maintenant un serveur sécurisé avec :
- ✅ Utilisateur non-root avec sudo
- ✅ SSH sécurisé (clés uniquement)
- ✅ Firewall configuré
- ✅ Protection fail2ban
- ✅ Mises à jour automatiques

**Prochaine étape :** Passer à la Phase 2 - Installation Docker

```bash
cd /root/phase2-docker
cat README.md
```

---

## 📞 Commandes de Référence Rapide

```bash
# Se connecter au serveur
ssh ionos-vps  # ou ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167

# Voir le statut UFW
sudo ufw status verbose

# Voir les IP bannies par fail2ban
sudo fail2ban-client status sshd | grep Banned

# Voir les logs SSH
sudo tail -f /var/log/auth.log

# Voir les mises à jour en cours
sudo tail -f /var/log/unattended-upgrades/unattended-upgrades.log
```

