# 🔐 Comment Se Connecter avec Admin - Guide Simple

## 🎯 Méthode la Plus Simple (Une fois configuré)

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

## 📋 Votre Clé Publique (À copier sur le serveur)

Votre clé publique SSH est :

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto
```

**Gardez cette clé !** Vous devrez la copier sur le serveur.

---

## 🔧 Configuration Initiale (Si première connexion)

### Option 1 : Via Console IONOS (KVM/VNC) ⭐ RECOMMANDÉ

Si vous ne pouvez pas vous connecter en SSH :

1. **Connectez-vous à votre interface IONOS**
2. **Ouvrez la Console VPS** (KVM/VNC)
3. **Connectez-vous directement au serveur** (pas besoin de SSH)
4. **Exécutez ces commandes sur le serveur :**

```bash
# Créer le répertoire SSH pour admin
mkdir -p /home/admin/.ssh

# Créer le fichier authorized_keys
nano /home/admin/.ssh/authorized_keys

# Collez votre clé publique (ci-dessus), puis :
# Ctrl+X, Y, Enter pour sauvegarder

# Configurer les permissions
chmod 700 /home/admin/.ssh
chmod 600 /home/admin/.ssh/authorized_keys
chown -R admin:admin /home/admin/.ssh

# Vérifier
cat /home/admin/.ssh/authorized_keys
```

### Option 2 : Via SSH Root (Si accessible)

```bash
# 1. Se connecter en root
sshpass -p "UVo8SFow" ssh root@87.106.40.167

# 2. Sur le serveur, exécutez :
mkdir -p /home/admin/.ssh
nano /home/admin/.ssh/authorized_keys

# 3. Collez votre clé publique :
# ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto

# 4. Sauvegardez (Ctrl+X, Y, Enter)

# 5. Configurez les permissions
chmod 700 /home/admin/.ssh
chmod 600 /home/admin/.ssh/authorized_keys
chown -R admin:admin /home/admin/.ssh

# 6. Déconnectez-vous
exit

# 7. Testez avec admin
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

### Option 3 : Configuration Automatique (Script)

**Depuis votre machine locale :**

```bash
cd /Users/kaisksouri/work/servers/phase1-securisation
./connect-admin.sh

# Quand il demande, choisissez "y" pour configuration automatique
```

---

## ✅ Test de Connexion

Une fois la clé configurée, testez :

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

**Si ça fonctionne, vous verrez :**
- Connexion sans mot de passe
- Prompt : `admin@votre-serveur:~$`

**Testez ensuite :**
```bash
whoami        # Devrait afficher : admin
sudo whoami   # Devrait afficher : root
```

---

## 🔧 Configuration SSH Locale (Facultatif mais Recommandé)

Pour éviter de taper `-i ~/.ssh/id_ed25519_ionos` à chaque fois :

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

**Ensuite, connectez-vous simplement :**
```bash
ssh ionos-vps
```

---

## 🚨 Dépannage

### Erreur : "Connection refused"

**Solutions :**
1. Vérifiez que le serveur est démarré dans l'interface IONOS
2. Vérifiez le port SSH : `nc -zv 87.106.40.167 22`
3. Utilisez la Console IONOS (KVM/VNC) pour accéder directement

### Erreur : "Permission denied (publickey)"

**Causes possibles :**
- La clé publique n'est pas sur le serveur
- Les permissions sont incorrectes
- L'utilisateur admin n'existe pas

**Solutions :**
```bash
# Via Console IONOS, vérifiez :
ls -la /home/admin/.ssh/
# Doit être : drwx------ et -rw-------

# Si les permissions sont incorrectes :
chmod 700 /home/admin/.ssh
chmod 600 /home/admin/.ssh/authorized_keys
chown -R admin:admin /home/admin/.ssh

# Vérifiez le contenu :
cat /home/admin/.ssh/authorized_keys
# Doit contenir votre clé publique
```

### Erreur : "admin@... : Permission denied"

**Solution :**
```bash
# L'utilisateur admin n'existe peut-être pas
# Créez-le via Console IONOS :

useradd -m -s /bin/bash admin
usermod -aG sudo admin
echo "admin ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/admin
chmod 440 /etc/sudoers.d/admin
```

### UFW bloque peut-être l'accès

**Via Console IONOS :**
```bash
sudo ufw status
sudo ufw allow 22/tcp
sudo ufw reload
```

---

## 📝 Checklist de Connexion

- [ ] Clé SSH générée : `~/.ssh/id_ed25519_ionos`
- [ ] Clé publique copiée dans `/home/admin/.ssh/authorized_keys` sur le serveur
- [ ] Permissions correctes : 700 pour `.ssh`, 600 pour `authorized_keys`
- [ ] Propriétaire correct : `admin:admin`
- [ ] Test de connexion : `ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167`
- [ ] Sudo fonctionne : `sudo whoami` retourne `root`

---

## 🎯 Résumé Ultra-Rapide

1. **Copiez votre clé publique** (affichée ci-dessus)
2. **Via Console IONOS**, connectez-vous au serveur
3. **Exécutez :**
   ```bash
   mkdir -p /home/admin/.ssh
   echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto' > /home/admin/.ssh/authorized_keys
   chmod 700 /home/admin/.ssh
   chmod 600 /home/admin/.ssh/authorized_keys
   chown -R admin:admin /home/admin/.ssh
   ```
4. **Depuis votre Mac**, connectez-vous :
   ```bash
   ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
   ```

---

**Votre clé publique à copier :**
```
ssh-ed25519 AAAAC3NzaC1lZDI1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto
```

