# 🚀 Déploiement Arammath sur le Serveur

## 📋 Informations

**Serveur** : 87.106.40.167  
**Application** : Arammath  
**Répertoire** : `/opt/docker-apps/arammath`

---

## 🎯 Déploiement Rapide

### Option 1 : Déploiement Automatisé (Recommandé)

**Utilisez le script de déploiement complet :**

```bash
cd /Users/kaisksouri/work/servers/phase2-docker
./deploy-arammath-port80.sh
```

Ce script :
- Construit l'image Docker depuis `/Users/kaisksouri/arammath`
- Transfère l'image sur le serveur
- Déploie automatiquement sur le port 80

### Option 2 : Redéploiement Rapide

**Pour redéployer une nouvelle version :**

```bash
cd /Users/kaisksouri/work/servers/phase2-docker
./redeploy-arammath.sh
```

---

## ⚙️ Configuration

**Le script `deploy-arammath-port80.sh` utilise automatiquement :**
- Le répertoire local : `/Users/kaisksouri/arammath`
- Le Dockerfile présent dans ce répertoire
- Les variables d'environnement depuis `.env` si disponible

**Pour personnaliser :**
Modifiez le script `deploy-arammath-port80.sh` et changez :
```bash
LOCAL_APP_DIR="/Users/kaisksouri/arammath"
```

---

## 📝 Fichiers de Configuration

### docker-compose.yml

Le fichier `docker-compose.arammath.yml` est un template que vous pouvez utiliser.

**Variables à adapter :**
- `image` : Image Docker d'Arammath
- `ports` : Ports d'exposition (par défaut 3000:80)
- `environment` : Variables d'environnement
- `volumes` : Volumes de données

### Exemple de Configuration Complète

```yaml
version: '3.8'

services:
  arammath:
    image: votre-registry/arammath:latest
    container_name: arammath
    restart: unless-stopped
    ports:
      - "3000:3000"  # Adaptez selon votre application
    environment:
      - NODE_ENV=production
      - DATABASE_URL=postgresql://user:pass@db:5432/arammath
      - SECRET_KEY=votre-secret-key
    volumes:
      - ./data:/app/data
      - ./logs:/app/logs
    networks:
      - arammath-network
    depends_on:
      - database  # Si vous avez une base de données

  database:  # Exemple de base de données
    image: postgres:15-alpine
    container_name: arammath-db
    environment:
      - POSTGRES_DB=arammath
      - POSTGRES_USER=arammath
      - POSTGRES_PASSWORD=votre-mot-de-passe
    volumes:
      - arammath-db-data:/var/lib/postgresql/data
    networks:
      - arammath-network

networks:
  arammath-network:
    driver: bridge

volumes:
  arammath-db-data:
```

---

## 🚀 Déploiement Manuel

**Si vous préférez déployer manuellement :**

```bash
# 1. Se connecter au serveur
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167

# 2. Créer le répertoire
mkdir -p /opt/docker-apps/arammath
cd /opt/docker-apps/arammath

# 3. Créer docker-compose.yml
nano docker-compose.yml
# Collez votre configuration

# 4. Créer les répertoires
mkdir -p data logs

# 5. Créer .env
nano .env
# Ajoutez vos variables d'environnement

# 6. Démarrer
docker compose up -d

# 7. Ouvrir le port
sudo ufw allow 3000/tcp
```

---

## ✅ Après Déploiement

### Vérifications

```bash
# Voir les conteneurs
docker compose ps

# Voir les logs
docker compose logs -f

# Vérifier les logs d'un service spécifique
docker compose logs arammath

# Vérifier le statut
docker compose ps
```

### Accès

- **URL** : http://87.106.40.167:3000
- **Logs** : `docker compose logs -f` dans `/opt/docker-apps/arammath`

---

## 🔧 Gestion de l'Application

### Mettre à Jour

```bash
cd /opt/docker-apps/arammath
docker compose pull
docker compose up -d
```

### Redémarrer

```bash
docker compose restart
```

### Arrêter

```bash
docker compose down
```

### Sauvegarder les Données

```bash
# Sauvegarder les volumes
docker run --rm -v arammath-data:/data -v $(pwd):/backup alpine tar czf /backup/arammath-backup-$(date +%Y%m%d).tar.gz /data
```

---

## 📝 Fichiers Disponibles

- **`deploy-arammath-port80.sh`** ⭐ - Script de déploiement complet (recommandé)
- **`redeploy-arammath.sh`** - Script de redéploiement rapide
- **`docker-compose.arammath.yml`** - Template docker-compose

---

## ⚠️ Notes Importantes

1. **Modifiez l'image Docker** dans le script avant de déployer
2. **Adaptez les ports** selon votre application
3. **Ajoutez les variables d'environnement** nécessaires
4. **Configurez les volumes** pour persister les données
5. **Vérifiez les labels Traefik** si vous utilisez Traefik

---

**Le script est prêt ! Modifiez l'image Docker et déployez !**







