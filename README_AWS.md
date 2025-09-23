# 🚀 Déploiement AramMath sur AWS

Ce guide vous explique comment déployer l'application AramMath sur AWS en utilisant Docker, ECR (Elastic Container Registry) et ECS (Elastic Container Service).

## 📋 Prérequis

### 1. Outils requis
- **AWS CLI** : Installé et configuré
- **Docker** : Installé et en cours d'exécution
- **Git** : Pour cloner le repository

### 2. Configuration AWS
```bash
# Installer AWS CLI (si pas déjà fait)
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configurer AWS CLI
aws configure
# Entrez votre Access Key ID, Secret Access Key, et région (ex: us-east-1)
```

### 3. Permissions AWS requises
Votre utilisateur AWS doit avoir les permissions suivantes :
- **ECR** : `ecr:*`
- **ECS** : `ecs:*`
- **CloudWatch Logs** : `logs:*`
- **EC2** : `ec2:DescribeVpcs`, `ec2:DescribeSubnets`

## 🚀 Déploiement automatique

### Option 1 : Script de déploiement automatique
```bash
# Rendre le script exécutable (déjà fait)
chmod +x aws-deploy.sh

# Exécuter le déploiement
./aws-deploy.sh
```

### Option 2 : Déploiement manuel étape par étape

#### 1. Créer le repository ECR
```bash
aws ecr create-repository --repository-name arammath --region us-east-1
```

#### 2. Construire et pousser l'image Docker
```bash
# Se connecter à ECR
aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin [ECR_URI]

# Construire l'image
docker build -t arammath .

# Tagger l'image
docker tag arammath:latest [ECR_URI]:latest

# Pousser l'image
docker push [ECR_URI]:latest
```

#### 3. Créer le cluster ECS
```bash
aws ecs create-cluster --cluster-name arammath-cluster --region us-east-1
```

#### 4. Créer la définition de tâche
```bash
# Utiliser le fichier task-definition.json généré par le script
aws ecs register-task-definition --cli-input-json file://task-definition.json --region us-east-1
```

#### 5. Créer le service ECS
```bash
aws ecs create-service \
    --cluster arammath-cluster \
    --service-name arammath-service \
    --task-definition arammath-task \
    --desired-count 1 \
    --launch-type FARGATE \
    --network-configuration "awsvpcConfiguration={subnets=[subnet-xxx,subnet-yyy],assignPublicIp=ENABLED}" \
    --region us-east-1
```

## 🌐 Accès à l'application

### 1. Trouver l'IP publique
```bash
# Obtenir l'IP publique du service
aws ecs describe-services --cluster arammath-cluster --services arammath-service --region us-east-1 --query 'services[0].networkConfiguration.awsvpcConfiguration.subnets[0]'
```

### 2. Accéder à l'application
- Ouvrez votre navigateur
- Allez à `http://[IP_PUBLIQUE]:5000`
- L'application AramMath devrait être accessible !

## 📊 Surveillance et logs

### 1. Logs CloudWatch
```bash
# Voir les logs de l'application
aws logs describe-log-groups --log-group-name-prefix "/ecs/arammath" --region us-east-1
```

### 2. Métriques ECS
- Allez dans la console AWS ECS
- Sélectionnez le cluster `arammath-cluster`
- Cliquez sur le service `arammath-service`
- Consultez les métriques et logs

## 🧹 Nettoyage des ressources

### Option 1 : Script de nettoyage automatique
```bash
# Nettoyer toutes les ressources
./aws-cleanup.sh
```

### Option 2 : Nettoyage manuel
```bash
# Supprimer le service
aws ecs update-service --cluster arammath-cluster --service arammath-service --desired-count 0 --region us-east-1
aws ecs delete-service --cluster arammath-cluster --service arammath-service --region us-east-1

# Supprimer le cluster
aws ecs delete-cluster --cluster arammath-cluster --region us-east-1

# Supprimer le repository ECR
aws ecr delete-repository --repository-name arammath --force --region us-east-1

# Supprimer les logs
aws logs delete-log-group --log-group-name "/ecs/arammath" --region us-east-1
```

## 🔧 Configuration avancée

### 1. Variables d'environnement
Vous pouvez modifier les variables d'environnement dans le `Dockerfile` :
```dockerfile
ENV FLASK_ENV=production
ENV FLASK_RUN_HOST=0.0.0.0
ENV FLASK_RUN_PORT=5000
```

### 2. Ressources ECS
Modifiez les ressources dans `task-definition.json` :
```json
{
    "cpu": "256",      // CPU en unités (256 = 0.25 vCPU)
    "memory": "512"    // Mémoire en MB
}
```

### 3. Scaling automatique
Pour activer le scaling automatique, utilisez AWS Application Auto Scaling :
```bash
# Créer une politique de scaling
aws application-autoscaling register-scalable-target \
    --service-namespace ecs \
    --resource-id service/arammath-cluster/arammath-service \
    --scalable-dimension ecs:service:DesiredCount \
    --min-capacity 1 \
    --max-capacity 10 \
    --region us-east-1
```

## 🛠️ Dépannage

### Problèmes courants

#### 1. Erreur de connexion ECR
```bash
# Vérifier la configuration AWS
aws sts get-caller-identity

# Reconfigurer AWS CLI si nécessaire
aws configure
```

#### 2. Service ECS ne démarre pas
```bash
# Vérifier les logs
aws logs get-log-events --log-group-name "/ecs/arammath" --log-stream-name "ecs/arammath-container/[TASK_ID]"

# Vérifier la définition de tâche
aws ecs describe-task-definition --task-definition arammath-task
```

#### 3. Problème de réseau
```bash
# Vérifier les subnets
aws ec2 describe-subnets --filters "Name=vpc-id,Values=[VPC_ID]"

# Vérifier les groupes de sécurité
aws ec2 describe-security-groups --filters "Name=vpc-id,Values=[VPC_ID]"
```

## 📈 Optimisations

### 1. Performance
- **CPU** : Augmentez si l'application est lente
- **Mémoire** : Augmentez si l'application plante
- **Instances** : Utilisez des instances plus puissantes

### 2. Coûts
- **FARGATE** : Payez seulement ce que vous utilisez
- **Logs** : Configurez la rétention des logs
- **Images** : Nettoyez les anciennes images ECR

### 3. Sécurité
- **HTTPS** : Utilisez un Load Balancer avec certificat SSL
- **VPC** : Déployez dans un VPC privé
- **IAM** : Utilisez des rôles IAM avec permissions minimales

## 🎯 Prochaines étapes

1. **Load Balancer** : Ajoutez un Application Load Balancer
2. **HTTPS** : Configurez SSL/TLS
3. **Domain** : Utilisez Route 53 pour un domaine personnalisé
4. **Monitoring** : Ajoutez CloudWatch Alarms
5. **CI/CD** : Intégrez avec GitHub Actions ou AWS CodePipeline

## 📞 Support

Si vous rencontrez des problèmes :
1. Vérifiez les logs CloudWatch
2. Consultez la documentation AWS ECS
3. Vérifiez les permissions IAM
4. Testez localement avec Docker

---

**Aram dit : "Maintenant tu peux déployer mon application sur AWS et la partager avec le monde entier ! 🌍🚀"** 🤖✨
