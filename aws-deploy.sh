#!/bin/bash

# Script de déploiement AWS pour AramMath
# Ce script configure et déploie l'application sur AWS

set -e

echo "🚀 Déploiement d'AramMath sur AWS..."

# Variables de configuration
APP_NAME="arammath"
REGION="us-east-1"
ECR_REPOSITORY="arammath"
ECR_URI=""

# Couleurs pour les messages
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonction pour afficher les messages colorés
log_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

log_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

log_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

log_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Vérifier que AWS CLI est installé
check_aws_cli() {
    log_info "Vérification d'AWS CLI..."
    if ! command -v aws &> /dev/null; then
        log_error "AWS CLI n'est pas installé. Veuillez l'installer d'abord."
        exit 1
    fi
    log_success "AWS CLI est installé"
}

# Vérifier la configuration AWS
check_aws_config() {
    log_info "Vérification de la configuration AWS..."
    if ! aws sts get-caller-identity &> /dev/null; then
        log_error "AWS n'est pas configuré. Veuillez configurer vos credentials."
        exit 1
    fi
    log_success "AWS est configuré"
}

# Créer le repository ECR
create_ecr_repository() {
    log_info "Création du repository ECR..."
    
    # Vérifier si le repository existe déjà
    if aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $REGION &> /dev/null; then
        log_warning "Le repository ECR existe déjà"
    else
        aws ecr create-repository --repository-name $ECR_REPOSITORY --region $REGION
        log_success "Repository ECR créé"
    fi
    
    # Obtenir l'URI du repository
    ECR_URI=$(aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $REGION --query 'repositories[0].repositoryUri' --output text)
    log_success "URI du repository: $ECR_URI"
}

# Construire et pousser l'image Docker
build_and_push_image() {
    log_info "Construction de l'image Docker..."
    
    # Se connecter à ECR
    aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR_URI
    
    # Construire l'image
    docker build -t $ECR_REPOSITORY .
    
    # Tagger l'image
    docker tag $ECR_REPOSITORY:latest $ECR_URI:latest
    
    # Pousser l'image
    docker push $ECR_URI:latest
    
    log_success "Image Docker construite et poussée"
}

# Créer le cluster ECS
create_ecs_cluster() {
    log_info "Création du cluster ECS..."
    
    # Vérifier si le cluster existe déjà
    if aws ecs describe-clusters --clusters $APP_NAME-cluster --region $REGION &> /dev/null; then
        log_warning "Le cluster ECS existe déjà"
    else
        aws ecs create-cluster --cluster-name $APP_NAME-cluster --region $REGION
        log_success "Cluster ECS créé"
    fi
}

# Créer la définition de tâche ECS
create_task_definition() {
    log_info "Création de la définition de tâche ECS..."
    
    # Lire les variables d'environnement du fichier .env local si disponible
    if [ -f .env ]; then
        source .env
    fi
    
    # Utiliser MongoDB Atlas ou un URI MongoDB externe si fourni
    MONGO_URI_VALUE="${MONGO_URI:-mongodb://localhost:27017/arammath}"
    ANTHROPIC_KEY_VALUE="${ANTHROPIC_API_KEY:-}"
    
    cat > task-definition.json << EOF
{
    "family": "$APP_NAME-task",
    "networkMode": "awsvpc",
    "requiresCompatibilities": ["FARGATE"],
    "cpu": "256",
    "memory": "512",
    "executionRoleArn": "arn:aws:iam::$(aws sts get-caller-identity --query Account --output text):role/ecsTaskExecutionRole",
    "containerDefinitions": [
        {
            "name": "$APP_NAME-container",
            "image": "$ECR_URI:latest",
            "portMappings": [
                {
                    "containerPort": 80,
                    "protocol": "tcp"
                }
            ],
            "essential": true,
            "environment": [
                {
                    "name": "MONGO_URI",
                    "value": "$MONGO_URI_VALUE"
                },
                {
                    "name": "ANTHROPIC_API_KEY",
                    "value": "$ANTHROPIC_KEY_VALUE"
                }
            ],
            "logConfiguration": {
                "logDriver": "awslogs",
                "options": {
                    "awslogs-group": "/ecs/$APP_NAME",
                    "awslogs-region": "$REGION",
                    "awslogs-stream-prefix": "ecs"
                }
            }
        }
    ]
}
EOF
    
    aws ecs register-task-definition --cli-input-json file://task-definition.json --region $REGION
    log_success "Définition de tâche créée"
}

# Créer le groupe de logs CloudWatch
create_cloudwatch_logs() {
    log_info "Création du groupe de logs CloudWatch..."
    
    if aws logs describe-log-groups --log-group-name-prefix "/ecs/$APP_NAME" --region $REGION &> /dev/null; then
        log_warning "Le groupe de logs existe déjà"
    else
        aws logs create-log-group --log-group-name "/ecs/$APP_NAME" --region $REGION
        log_success "Groupe de logs créé"
    fi
}

# Créer le service ECS
create_ecs_service() {
    log_info "Création du service ECS..."
    
    # Obtenir le VPC (d'abord chercher un VPC par défaut, sinon prendre le premier)
    VPC_ID=$(aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text --region $REGION)
    
    # Si pas de VPC par défaut, prendre le premier VPC disponible
    if [ "$VPC_ID" = "None" ] || [ -z "$VPC_ID" ]; then
        VPC_ID=$(aws ec2 describe-vpcs --query 'Vpcs[0].VpcId' --output text --region $REGION)
    fi
    
    # Obtenir les subnets (convertir les espaces en virgules)
    SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --query 'Subnets[].SubnetId' --output text --region $REGION)
    # Convertir les espaces en espaces simples pour la syntaxe AWS CLI
    SUBNET_ARRAY=$(echo $SUBNET_IDS | tr '\t' ' ')
    
    # Vérifier si le service existe déjà
    SERVICE_EXISTS=$(aws ecs describe-services --cluster $APP_NAME-cluster --services $APP_NAME-service --region $REGION 2>&1 | grep -c "ServiceNotFoundException" || echo "1")
    
    if [ "$SERVICE_EXISTS" = "0" ]; then
        log_warning "Le service ECS existe déjà, mise à jour..."
        aws ecs update-service \
            --cluster $APP_NAME-cluster \
            --service $APP_NAME-service \
            --task-definition $APP_NAME-task \
            --region $REGION --force-new-deployment
        log_success "Service ECS mis à jour"
    else
        # Créer le service
        aws ecs create-service \
            --cluster $APP_NAME-cluster \
            --service-name $APP_NAME-service \
            --task-definition $APP_NAME-task \
            --desired-count 1 \
            --launch-type FARGATE \
            --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_ARRAY],assignPublicIp=ENABLED}" \
            --region $REGION
        
        log_success "Service ECS créé"
    fi
    
    # Attendre que le service soit stable
    log_info "Attente de la stabilisation du service..."
    sleep 10
}

# Afficher les informations de déploiement
show_deployment_info() {
    log_success "Déploiement terminé !"
    echo ""
    echo "📋 Informations de déploiement:"
    echo "   • Application: $APP_NAME"
    echo "   • Région: $REGION"
    echo "   • Repository ECR: $ECR_URI"
    echo "   • Cluster ECS: $APP_NAME-cluster"
    echo "   • Service: $APP_NAME-service"
    echo ""
    echo "🔗 Pour accéder à l'application:"
    echo "   1. Allez dans la console AWS ECS"
    echo "   2. Sélectionnez le cluster '$APP_NAME-cluster'"
    echo "   3. Cliquez sur le service '$APP_NAME-service'"
    echo "   4. Notez l'IP publique du service"
    echo "   5. Accédez à http://[IP_PUBLIQUE]:5000"
    echo ""
    echo "📊 Pour surveiller l'application:"
    echo "   • Logs: CloudWatch Logs (/ecs/$APP_NAME)"
    echo "   • Métriques: CloudWatch Metrics"
    echo "   • Service: ECS Console"
}

# Fonction principale
main() {
    log_info "Début du déploiement d'AramMath sur AWS"
    
    check_aws_cli
    check_aws_config
    create_ecr_repository
    build_and_push_image
    create_cloudwatch_logs
    create_ecs_cluster
    create_task_definition
    create_ecs_service
    show_deployment_info
    
    log_success "Déploiement terminé avec succès ! 🎉"
}

# Exécuter le script
main "$@"
