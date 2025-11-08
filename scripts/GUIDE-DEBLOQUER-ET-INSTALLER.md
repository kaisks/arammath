# 🔧 Débloquer SSH et Installer Docker - Guide Complet

## 🚨 Problème : Connection Refused sur le Port 22

Le serveur refuse les connexions SSH. Voici comment débloquer et installer Docker avec admin.

---

## 🔓 Étape 1 : Débloquer le Port 22 SSH

### Via Console IONOS

1. **Connectez-vous à votre interface IONOS**
2. **Ouvrez la Console/KVM/VNC** de votre VPS
3. **Connectez-vous au serveur** (utilisateur `root`)

### Commandes à Exécuter (Copiez-Collez)

```bash
# Démarrer SSH
systemctl start ssh 2>/dev/null || systemctl start sshd 2>/dev/null
systemctl enable ssh 2>/dev/null || systemctl enable sshd 2>/dev/null

# Autoriser le port 22 dans UFW
ufw allow 22/tcp

# Autoriser le port 22 dans iptables
iptables -I INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null

# Redémarrer SSH
systemctl restart ssh 2>/dev/null || systemctl restart sshd 2>/dev/null

# Vérifier
systemctl status ssh --no-pager | head -3 || systemctl status sshd --no-pager | head -3
ss -tlnp | grep :22
ufw status | grep 22

echo "✅ Port 22 débloqué !"
```

### Attendre 10 secondes puis tester depuis votre Mac

```bash
sshpass -p "3w5aMH7U" ssh root@87.106.40.167
```

Si ça fonctionne, passez à l'étape 2.

---

## 🐳 Étape 2 : Installer Docker avec Admin

### Option A : Via Console IONOS (Tout en Un)

**Copiez-collez ce script complet dans la Console IONOS :**

Le fichier complet est : `phase2-docker/install-docker-admin-complete.sh`

**OU copiez directement ceci :**

```bash
#!/bin/bash
# Installation Docker complète avec admin

# 1. Créer admin si nécessaire
if ! id admin &>/dev/null; then
    useradd -m -s /bin/bash -g users admin
    usermod -aG sudo admin
    usermod -aG adm admin
    usermod -aG systemd-journal admin
    echo "admin ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/admin
    chmod 440 /etc/sudoers.d/admin
    
    PUB_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto"
    mkdir -p /home/admin/.ssh
    echo "$PUB_KEY" > /home/admin/.ssh/authorized_keys
    chmod 700 /home/admin/.ssh
    chmod 600 /home/admin/.ssh/authorized_keys
    chown -R admin:users /home/admin/.ssh
    echo "✅ Admin créé"
fi

# 2. Installation Docker
apt-get update -qq
apt-get install -y -qq ca-certificates curl gnupg lsb-release

install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
chmod a+r /etc/apt/keyrings/docker.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

apt-get update -qq
apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# 3. Ajouter admin au groupe docker
usermod -aG docker admin

# 4. Démarrer Docker
systemctl start docker
systemctl enable docker

# 5. Créer conteneurs de test
mkdir -p /opt/docker-test
cd /opt/docker-test

cat > docker-compose.yml << 'EOF'
version: '3.8'
services:
  test-nginx:
    image: nginx:alpine
    container_name: docker-test-nginx
    ports:
      - "8080:80"
    restart: unless-stopped
    networks:
      - test-network
  test-apache:
    image: httpd:alpine
    container_name: docker-test-apache
    ports:
      - "8081:80"
    restart: unless-stopped
    networks:
      - test-network
networks:
  test-network:
    driver: bridge
EOF

chown -R admin:admin /opt/docker-test

# 6. Lancer les conteneurs
docker compose up -d

# 7. Ouvrir les ports
ufw allow 8080/tcp
ufw allow 8081/tcp

# 8. Vérifications
echo ""
echo "=========================================="
echo "✅ Installation terminée !"
echo "=========================================="
echo ""
docker --version
docker compose version
echo ""
docker ps
echo ""
echo "🌐 Accès :"
echo "   http://87.106.40.167:8080 (Nginx)"
echo "   http://87.106.40.167:8081 (Apache)"
```

### Option B : Via SSH (Après Déblocage)

**Une fois SSH débloqué, depuis votre Mac :**

```bash
cd /Users/kaisksouri/work/servers/phase2-docker
./deploy-docker-with-admin.sh
```

---

## ✅ Après Installation

### Tester les Services

**Depuis votre navigateur :**
- Nginx : http://87.106.40.167:8080
- Apache : http://87.106.40.167:8081

### Utiliser Docker avec Admin

**Connectez-vous avec admin :**
```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

**Commandes Docker :**
```bash
cd /opt/docker-test

# Voir les conteneurs
docker compose ps

# Voir les logs
docker compose logs

# Arrêter
docker compose down

# Redémarrer
docker compose up -d
```

---

## 🆘 Dépannage

### Si SSH reste bloqué après les commandes

**Via Console IONOS :**
```bash
# Vérifier que SSH fonctionne
systemctl status ssh

# Si SSH ne démarre pas
journalctl -u ssh -n 20

# Vérifier la configuration
sshd -t

# Vérifier UFW
ufw status verbose
```

### Si Docker ne s'installe pas

**Vérifier les logs :**
```bash
# Voir les erreurs d'installation
apt-get update
apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# Vérifier les logs Docker
journalctl -u docker -n 20
```

---

## 📝 Résumé

1. **Débloquer SSH** → Via Console IONOS (commandes ci-dessus)
2. **Installer Docker** → Via Console IONOS (script complet ci-dessus)
3. **Tester** → http://87.106.40.167:8080 et http://87.106.40.167:8081

Tout est prêt à être copié-collé dans la Console IONOS !







