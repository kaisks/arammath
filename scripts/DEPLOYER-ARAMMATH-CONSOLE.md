# 🚀 Déploiement Arammath - Commande Console IONOS

## ⚡ Commande Complète à Copier-Coller

**Copiez-collez cette commande complète dans la Console IONOS :**

```bash
#!/bin/bash
# Déploiement Arammath complet

APP_DIR="/opt/docker-apps/arammath"
ARAMMATH_IMAGE="nginx:alpine"  # ⚠️ REMPLACEZ par votre image Arammath
APP_PORT="3000"

echo "🚀 Déploiement Arammath..."

# Créer admin si nécessaire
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

# Installer Docker si nécessaire
if ! command -v docker &> /dev/null; then
    echo "Installation Docker..."
    apt-get update -qq
    apt-get install -y -qq ca-certificates curl gnupg lsb-release
    install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    chmod a+r /etc/apt/keyrings/docker.gpg
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null
    apt-get update -qq
    apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    usermod -aG docker admin
    systemctl start docker
    systemctl enable docker
    echo "✅ Docker installé"
fi

# Créer le répertoire
mkdir -p "$APP_DIR"
cd "$APP_DIR"

# Créer docker-compose.yml
cat > docker-compose.yml << COMPOSE_EOF
version: '3.8'

services:
  arammath:
    image: $ARAMMATH_IMAGE
    container_name: arammath
    restart: unless-stopped
    ports:
      - "$APP_PORT:80"
    environment:
      - NODE_ENV=production
    volumes:
      - ./data:/app/data
      - ./logs:/app/logs
    networks:
      - arammath-network

networks:
  arammath-network:
    driver: bridge
COMPOSE_EOF

mkdir -p data logs
chown -R admin:admin "$APP_DIR" 2>/dev/null || chown -R admin:users "$APP_DIR"

# Déployer
docker compose down 2>/dev/null
docker compose pull 2>/dev/null
docker compose up -d

sleep 5

# Vérifications
echo ""
echo "=== Conteneurs ==="
docker compose ps

echo ""
echo "=== Logs ==="
docker compose logs --tail=10

# Ouvrir le port
ufw allow $APP_PORT/tcp comment 'Arammath' 2>/dev/null

echo ""
echo "✅ Arammath déployé !"
echo "🌐 Accès : http://87.106.40.167:$APP_PORT"
```

---

## 📝 Après Déploiement

**Testez l'application :**
- URL : http://87.106.40.167:3000

**Gérer l'application :**
```bash
cd /opt/docker-apps/arammath
docker compose ps
docker compose logs -f
docker compose restart
```

---

## ⚠️ Important

**Modifiez l'image Docker** dans la commande avant de l'exécuter :
- Remplacez `nginx:alpine` par votre image Arammath réelle

**Nouveau mot de passe root :** `3w5aMH7U` (mis à jour dans tous les scripts)







