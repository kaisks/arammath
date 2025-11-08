# 🔧 Configuration Finale - Serveur Réinstallé

## 📋 Informations
- **Serveur** : 87.106.40.167
- **Mot de passe root** : `3w5aMH7U`
- **Utilisateur admin** : Privilèges complets (sudo NOPASSWD)
- **Accès root** : CONSERVÉ (PermitRootLogin yes)

---

## 🎯 Configuration Souhaitée

✅ **Accès root** : Conservé (vous pouvez toujours vous connecter en root)  
✅ **Utilisateur admin** : Privilèges complets pour toutes les opérations  
✅ **Double accès** : root pour urgence, admin pour usage quotidien

---

## 🚀 Méthode 1 : Via Console IONOS (Recommandé)

### Étape 1 : Accéder à la Console IONOS

1. **Connectez-vous à votre interface IONOS**
2. **Allez dans votre VPS**
3. **Ouvrez la Console/KVM/VNC**
4. **Connectez-vous au serveur** (utilisateur `root`)

### Étape 2 : Copier-Coller le Script Complet

**Copiez TOUT le contenu du fichier :**
```
/Users/kaisksouri/work/servers/phase1-securisation/install-via-console-v2.sh
```

**OU copiez directement ceci dans la console :**

```bash
NEW_USER="admin"
PUB_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto"

echo "🚀 Configuration serveur..."

apt-get update -qq && apt-get upgrade -y -qq
apt-get install -y openssh-server ufw fail2ban unattended-upgrades curl wget vim nano htop

systemctl start ssh && systemctl enable ssh

if ! id "$NEW_USER" &>/dev/null; then
    useradd -m -s /bin/bash "$NEW_USER"
fi

usermod -aG sudo "$NEW_USER"
usermod -aG adm "$NEW_USER"
usermod -aG systemd-journal "$NEW_USER"

echo "$NEW_USER ALL=(ALL) NOPASSWD: ALL" > "/etc/sudoers.d/$NEW_USER"
chmod 440 "/etc/sudoers.d/$NEW_USER"

mkdir -p "/home/$NEW_USER/.ssh"
echo "$PUB_KEY" > "/home/$NEW_USER/.ssh/authorized_keys"
chmod 700 "/home/$NEW_USER/.ssh"
chmod 600 "/home/$NEW_USER/.ssh/authorized_keys"
chown -R "$NEW_USER:$NEW_USER" "/home/$NEW_USER/.ssh"

mkdir -p "/root/.ssh"
echo "$PUB_KEY" >> "/root/.ssh/authorized_keys"
chmod 700 "/root/.ssh"
chmod 600 "/root/.ssh/authorized_keys"

cp /etc/ssh/sshd_config /etc/ssh/sshd_config.backup.$(date +%Y%m%d_%H%M%S)
sed -i 's/#*PermitRootLogin.*/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/PermitRootLogin no/PermitRootLogin yes/' /etc/ssh/sshd_config
sed -i 's/#*PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config
grep -q "^MaxAuthTries" /etc/ssh/sshd_config || echo "MaxAuthTries 3" >> /etc/ssh/sshd_config
sshd -t && systemctl restart ssh

ufw --force disable
ufw default deny incoming && ufw default allow outgoing
ufw allow 22/tcp && ufw allow 80/tcp && ufw allow 443/tcp
ufw --force enable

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

systemctl enable fail2ban && systemctl restart fail2ban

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

systemctl enable unattended-upgrades && systemctl restart unattended-upgrades

echo ""
echo "✅ Configuration terminée !"
echo "Connexions disponibles :"
echo "  ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167"
echo "  ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167"
```

### Étape 3 : Attendre la Fin (2-3 minutes)

Le script va :
- ✅ Installer tous les outils
- ✅ Créer l'utilisateur admin avec privilèges complets
- ✅ Configurer les clés SSH pour root ET admin
- ✅ Configurer SSH (root conservé)
- ✅ Configurer UFW, fail2ban, mises à jour

---

## 🚀 Méthode 2 : Via SSH (Si accessible)

**Si SSH fonctionne déjà, depuis votre Mac :**

```bash
cd /Users/kaisksouri/work/servers/phase1-securisation
./deploy-final-v2.sh
```

Ce script utilise le mot de passe `3w5aMH7U` et configure tout automatiquement.

---

## ✅ Après Configuration

### Tests de Connexion

**Depuis votre Mac :**

```bash
# 1. Connexion root (pour urgence/maintenance)
ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167

# 2. Connexion admin (pour usage quotidien) ⭐ RECOMMANDÉ
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

### Vérifier les Privilèges Admin

**Connecté avec admin, testez :**

```bash
# Vérifier l'utilisateur
whoami
# Devrait afficher : admin

# Vérifier les groupes
groups
# Devrait inclure : sudo adm systemd-journal

# Vérifier sudo sans mot de passe
sudo whoami
# Devrait afficher : root (sans demander de mot de passe)

# Voir tous les privilèges sudo
sudo -l
# Devrait afficher : (ALL) NOPASSWD: ALL
```

---

## 📝 Utilisation Recommandée

### 🔴 Utiliser ROOT pour :
- Maintenance système urgente
- Modifications critiques de configuration
- Accès de secours si admin ne fonctionne pas

### 🟢 Utiliser ADMIN pour :
- **TOUTES les opérations quotidiennes** ⭐
- Installation de logiciels (`sudo apt install ...`)
- Gestion Docker (`sudo docker ...`)
- Modifications de fichiers (`sudo nano ...`)
- Toutes les commandes nécessitant sudo

**Exemple avec admin :**
```bash
ssh admin@87.106.40.167
sudo apt update
sudo apt install docker.io
sudo systemctl start docker
sudo docker ps
# Toutes ces commandes fonctionnent SANS mot de passe
```

---

## 🎯 Configuration SSH Locale (Recommandé)

**Sur votre Mac, créez des alias :**

```bash
cat >> ~/.ssh/config << 'EOF'

Host ionos-root
    HostName 87.106.40.167
    User root
    IdentityFile ~/.ssh/id_ed25519_ionos
    Port 22

Host ionos-admin
    HostName 87.106.40.167
    User admin
    IdentityFile ~/.ssh/id_ed25519_ionos
    Port 22

Host ionos-vps
    HostName 87.106.40.167
    User admin
    IdentityFile ~/.ssh/id_ed25519_ionos
    Port 22
EOF

chmod 600 ~/.ssh/config
```

**Ensuite :**
```bash
ssh ionos-vps      # Se connecte avec admin (usage quotidien)
ssh ionos-root     # Se connecte avec root (urgence)
ssh ionos-admin    # Se connecte avec admin (identique à ionos-vps)
```

---

## 📊 Vérifications Finales

**Sur le serveur (connecté avec admin) :**

```bash
# Vérifier SSH
sudo sshd -T | grep -E "(PermitRootLogin|PasswordAuthentication)"
# Doit afficher :
# PermitRootLogin yes
# PasswordAuthentication yes

# Vérifier UFW
sudo ufw status
# Doit montrer : Status: active
# Ports 22, 80, 443 ouverts

# Vérifier fail2ban
sudo fail2ban-client status
# Doit montrer : Status: active

# Vérifier l'utilisateur admin
id admin
groups admin
sudo -l
```

---

## 🎉 Résumé

✅ **Mot de passe root** : `3w5aMH7U` (mis à jour dans tous les scripts)  
✅ **Accès root** : Conservé (PermitRootLogin yes)  
✅ **Utilisateur admin** : Privilèges complets (sudo NOPASSWD)  
✅ **Utilisation recommandée** : Utiliser admin pour tout, root pour urgence  

**Fichiers mis à jour :**
- `deploy-final-v2.sh` - Déploiement automatique
- `install-via-console-v2.sh` - Script console IONOS
- `deploy-avec-root.sh` - Ancien script (mot de passe mis à jour)
- `connect-admin.sh` - Script connexion (mot de passe mis à jour)

