# 🚀 Déploiement AramMath sur AWS

## ⚠️ Configuration MongoDB requise

Pour déployer l'application sur AWS, vous avez **3 options** :

### Option 1 : MongoDB Atlas (Recommandé) ✅

1. **Créer un compte MongoDB Atlas** : https://www.mongodb.com/cloud/atlas/register
2. **Créer un cluster gratuit** (M0 - Shared)
3. **Créer un utilisateur** avec mot de passe
4. **Ajouter votre IP** aux whitelist (ou 0.0.0.0/0 pour tester)
5. **Obtenir l'URI de connexion** : `mongodb+srv://username:password@cluster.mongodb.net/arammath?retryWrites=true&w=majority`

**Ajouter dans le fichier `.env` :**
```bash
MONGO_URI=mongodb+srv://username:password@cluster.mongodb.net/arammath?retryWrites=true&w=majority
```

### Option 2 : MongoDB sur EC2

Si vous choisissez cette option, vous devrez :
1. Lancer une instance EC2
2. Installer MongoDB dessus
3. Configurer un Security Group pour permettre l'accès depuis ECS
4. Utiliser l'IP privée de l'instance : `mongodb://IP_PRIVATE:27017/arammath`

### Option 3 : Migrer vers DocumentDB (AWS)

Service MongoDB compatible géré par AWS (payant).

---

## 🚀 Déploiement AWS

### 1. Préparer MongoDB Atlas

**Important** : Sans MongoDB Atlas, l'application ne pourra pas se connecter à la base !

### 2. Exécuter le déploiement

```bash
# Rendre le script exécutable
chmod +x aws-deploy.sh

# Lancer le déploiement
./aws-deploy.sh
```

### 3. Vérifier le déploiement

```bash
# Vérifier le service ECS
aws ecs describe-services --cluster arammath-cluster --services arammath-service --region us-east-1

# Voir les logs
aws logs tail /ecs/arammath --follow --region us-east-1
```

### 4. Accéder à l'application

1. Aller dans la console AWS ECS
2. Sélectionner le cluster `arammath-cluster`
3. Cliquer sur le service `arammath-service`
4. Noter l'IP publique de la tâche
5. Accéder à `http://[IP_PUBLIQUE]:5000`

---

## 🔧 Mise à jour

Pour mettre à jour l'application :

```bash
# Construire et pousser la nouvelle image
docker build -t arammath .
docker tag arammath:latest 851357740092.dkr.ecr.us-east-1.amazonaws.com/arammath:latest
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 851357740092.dkr.ecr.us-east-1.amazonaws.com
docker push 851357740092.dkr.ecr.us-east-1.amazonaws.com/arammath:latest

# Forcer le redéploiement
aws ecs update-service --cluster arammath-cluster --service arammath-service --force-new-deployment --region us-east-1
```

---

## 📊 Coûts estimés

- **ECR** : Gratuit pour 500MB/mois
- **ECS Fargate** : ~$15-20/mois (1 instance 256 CPU / 512 MB)
- **CloudWatch Logs** : ~$1-3/mois
- **Data Transfer** : Variables selon l'usage
- **MongoDB Atlas** : Gratuit (cluster M0)

**Total** : ~$20-25/mois

---

## 🧹 Nettoyage

Pour supprimer toutes les ressources AWS :

```bash
# Arrêter le service
aws ecs update-service --cluster arammath-cluster --service arammath-service --desired-count 0 --region us-east-1
aws ecs delete-service --cluster arammath-cluster --service arammath-service --region us-east-1

# Supprimer le cluster
aws ecs delete-cluster --cluster arammath-cluster --region us-east-1

# Supprimer le repository ECR
aws ecr delete-repository --repository-name arammath --force --region us-east-1

# Supprimer les logs
aws logs delete-log-group --log-group-name /ecs/arammath --region us-east-1
```

---

**Aram dit : "Avant de déployer sur AWS, assure-toi d'avoir un MongoDB Atlas configuré ! 🚀"** 🤖✨

