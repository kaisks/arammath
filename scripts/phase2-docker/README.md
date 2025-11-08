# 🐳 Installation Docker avec Utilisateur Admin

## 📋 Script Prêt pour Console IONOS

**Fichier :** `phase2-docker/install-docker-admin-complete.sh`

Ce script fait tout automatiquement :
1. ✅ Crée l'utilisateur admin (si nécessaire)
2. ✅ Configure les privilèges sudo pour admin
3. ✅ Installe Docker Engine et Docker Compose
4. ✅ Ajoute admin au groupe docker
5. ✅ Déploie 2 conteneurs de test (Nginx + Apache)
6. ✅ Ouvre les ports 8080 et 8081 dans UFW

---

## 🚀 Utilisation

### Via Console IONOS

1. **Connectez-vous à la Console IONOS** de votre VPS
2. **Connectez-vous en root**
3. **Copiez-collez** tout le contenu de `install-docker-admin-complete.sh`
4. **Attendez** la fin de l'installation (2-3 minutes)

### Via SSH (quand accessible)

```bash
cd /Users/kaisksouri/work/servers/phase2-docker
./deploy-docker-with-admin.sh
```

---

## ✅ Après Installation

### Testez les Services

**Depuis votre navigateur :**
- Nginx : http://87.106.40.167:8080
- Apache : http://87.106.40.167:8081

### Utiliser Docker avec Admin

**Connectez-vous avec admin :**
```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

**Commandes Docker (admin peut utiliser docker sans sudo après reconnexion) :**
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

## 📝 Fichiers Créés

- **`install-docker-admin-complete.sh`** ⭐ Script complet pour Console IONOS
- **`deploy-docker-with-admin.sh`** - Déploiement automatique via SSH
- **`install-docker.sh`** - Installation Docker uniquement
- **`docker-compose.test.yml`** - Configuration des conteneurs de test

---

## 🔍 Vérifications

**Sur le serveur :**
```bash
# Vérifier Docker
docker --version
docker compose version

# Vérifier les conteneurs
docker ps

# Vérifier les ports
ss -tlnp | grep -E '(8080|8081)'

# Vérifier UFW
ufw status | grep -E '(8080|8081)'
```

---

## 🎯 Résultat Attendu

Après l'installation :
- ✅ Docker installé et fonctionnel
- ✅ Admin peut utiliser docker (après reconnexion)
- ✅ 2 conteneurs de test en cours d'exécution
- ✅ Ports 8080 et 8081 ouverts et accessibles

Le script est prêt à être copié-collé dans la Console IONOS !







