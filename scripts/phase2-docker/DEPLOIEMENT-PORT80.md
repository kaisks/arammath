# 🚀 Déploiement Automatisé d'Arammath sur Port 80

## 📋 Description

Ce script automatise complètement le déploiement de l'application Arammath sur le serveur en port 80. Il :

1. ✅ Construit l'image Docker depuis le code source local
2. ✅ Transfère l'image sur le serveur
3. ✅ Configure docker-compose avec le port 80
4. ✅ Gère les variables d'environnement (MONGO_URI, ANTHROPIC_API_KEY)
5. ✅ Ouvre le port 80 dans le firewall
6. ✅ Démarre l'application automatiquement

## 🎯 Prérequis

### Sur votre machine locale (Mac)

- **Docker Desktop** installé et démarré
- **SSH** configuré avec la clé `~/.ssh/id_ed25519_ionos`
- Accès au répertoire `/Users/kaisksouri/arammath`

### Sur le serveur

- **Docker** installé et démarré
- **Docker Compose** installé
- **UFW** configuré (pour le firewall)
- Accès SSH avec l'utilisateur `admin` ou `root`

## 🚀 Utilisation

### Déploiement Simple

```bash
cd /Users/kaisksouri/work/servers/phase2-docker
./deploy-arammath-port80.sh
```

Le script va :
1. Construire l'image Docker localement
2. La transférer sur le serveur
3. La déployer automatiquement sur le port 80

### Configuration des Variables d'Environnement

Créez un fichier `.env` dans `/Users/kaisksouri/arammath/` avec vos variables :

```bash
# Fichier: /Users/kaisksouri/arammath/.env
MONGO_URI=mongodb://localhost:27017/arammath
# OU pour MongoDB Atlas :
# MONGO_URI=mongodb+srv://user:password@cluster.mongodb.net/arammath

ANTHROPIC_API_KEY=votre-clé-api-anthropic
```

Le script chargera automatiquement ces variables et les transmettra au conteneur.

## 📝 Ce que fait le script

### Étape 1 : Construction de l'image Docker
- Construit l'image depuis le Dockerfile dans `/Users/kaisksouri/arammath/`
- Tag l'image comme `arammath:latest`

### Étape 2 : Sauvegarde de l'image
- Sauvegarde l'image en format tar.gz
- Compression pour réduire la taille du transfert

### Étape 3 : Transfert vers le serveur
- Transfère l'image sur le serveur via SCP
- Nettoyage automatique du fichier temporaire local

### Étape 4 : Déploiement sur le serveur
- Charge l'image Docker sur le serveur
- Crée le répertoire `/opt/docker-apps/arammath`
- Génère le fichier `docker-compose.yml`
- Configure les variables d'environnement
- Démarre les conteneurs

### Étape 5 : Configuration du firewall
- Ouvre le port 80 dans UFW
- Configure les règles de sécurité

### Étape 6 : Vérification
- Vérifie que le conteneur est en cours d'exécution
- Affiche les logs et le statut

## 🌐 Accès à l'application

Après le déploiement réussi, l'application est accessible à :

```
http://87.106.40.167:80
```

Ou simplement :

```
http://87.106.40.167
```

## 📋 Commandes Utiles

### Se connecter au serveur

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

### Voir les logs de l'application

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167 'cd /opt/docker-apps/arammath && docker compose logs -f'
```

### Redémarrer l'application

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167 'cd /opt/docker-apps/arammath && docker compose restart'
```

### Arrêter l'application

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167 'cd /opt/docker-apps/arammath && docker compose down'
```

### Mettre à jour l'application

Pour mettre à jour l'application après avoir modifié le code :

```bash
cd /Users/kaisksouri/work/servers/phase2-docker
./deploy-arammath-port80.sh
```

Le script reconstruira l'image et redéploiera automatiquement.

## 🔧 Configuration Avancée

### Modifier le port

Si vous souhaitez déployer sur un autre port, modifiez les variables dans le script :

```bash
DEPLOY_PORT="80"      # Port sur le serveur
CONTAINER_PORT="80"   # Port dans le conteneur
```

### Modifier le serveur

Pour déployer sur un autre serveur, modifiez :

```bash
SERVER_IP="87.106.40.167"
SSH_USER="admin"
```

### Modifier le répertoire local

Pour utiliser un autre répertoire local :

```bash
LOCAL_APP_DIR="/Users/kaisksouri/arammath"
```

## ⚠️ Notes Importantes

1. **Port 80** : Le port 80 nécessite généralement les privilèges root. Docker Compose gère cela automatiquement.

2. **Variables d'environnement** : Assurez-vous que `MONGO_URI` pointe vers une base de données MongoDB accessible depuis le serveur.

3. **Première exécution** : La première exécution peut prendre plusieurs minutes car elle doit construire et transférer l'image complète.

4. **Mises à jour** : Pour mettre à jour l'application, il suffit de relancer le script. Il arrêtera automatiquement les anciens conteneurs et déploiera la nouvelle version.

5. **Logs** : Les logs sont disponibles dans `/opt/docker-apps/arammath/logs/` sur le serveur et via `docker compose logs`.

## 🐛 Dépannage

### Erreur : "Docker n'est pas installé localement"

Installez Docker Desktop pour Mac : https://www.docker.com/products/docker-desktop

### Erreur : "Impossible de se connecter au serveur"

Vérifiez :
- Que la clé SSH `~/.ssh/id_ed25519_ionos` existe
- Que vous pouvez vous connecter manuellement : `ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167`
- Que le port SSH (22) est ouvert

### Erreur : "Le conteneur n'est pas en cours d'exécution"

Vérifiez les logs :
```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167 'cd /opt/docker-apps/arammath && docker compose logs'
```

### Erreur : "Port 80 déjà utilisé"

Si un autre service utilise le port 80 :
1. Identifiez le processus : `sudo lsof -i :80`
2. Arrêtez-le ou modifiez le port dans le script

### L'application ne démarre pas

Vérifiez :
- Que MongoDB est accessible (si MONGO_URI pointe vers un serveur distant)
- Que les variables d'environnement sont correctes
- Les logs du conteneur pour plus de détails

## 📁 Structure des Fichiers

```
/Users/kaisksouri/work/servers/phase2-docker/
├── deploy-arammath-port80.sh    # Script de déploiement principal
├── docker-compose.arammath.yml  # Template docker-compose
└── DEPLOIEMENT-ARAMMATH.md      # Documentation générale

/opt/docker-apps/arammath/       # Sur le serveur
├── docker-compose.yml           # Configuration générée
├── .env                         # Variables d'environnement
├── data/                        # Données persistantes
└── logs/                        # Logs de l'application
```

## ✅ Checklist de Déploiement

- [ ] Docker Desktop installé et démarré sur Mac
- [ ] Accès SSH au serveur configuré
- [ ] Fichier `.env` créé avec MONGO_URI et ANTHROPIC_API_KEY (optionnel)
- [ ] Exécution du script : `./deploy-arammath-port80.sh`
- [ ] Vérification de l'accès : `http://87.106.40.167`
- [ ] Vérification des logs en cas de problème

---

**Le script est prêt ! Lancez simplement : `./deploy-arammath-port80.sh`** 🚀


