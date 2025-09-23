#!/bin/bash

# Script de déploiement AWS avec SSL pour AramMath
# Ce script déploie l'application avec Nginx et certificat SSL

set -e

# Configuration
APP_NAME="arammath"
REGION="us-east-1"
ECR_URI="851357740092.dkr.ecr.us-east-1.amazonaws.com"

# Couleurs pour les logs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Fonctions de logging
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

# Vérifier que Docker est en cours d'exécution
check_docker() {
    if ! docker info > /dev/null 2>&1; then
        log_error "Docker n'est pas en cours d'exécution. Veuillez démarrer Docker."
        exit 1
    fi
    log_success "Docker est en cours d'exécution"
}

# Générer les certificats SSL s'ils n'existent pas
generate_ssl_certificates() {
    if [ ! -f "ssl/cert.pem" ] || [ ! -f "ssl/key.pem" ]; then
        log_info "Génération des certificats SSL..."
        ./generate-ssl.sh
    else
        log_success "Certificats SSL déjà présents"
    fi
}

# Construire et pousser l'image AramMath
build_and_push_arammath() {
    log_info "Construction de l'image AramMath..."
    
    # Se connecter à ECR
    aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $ECR_URI
    
    # Construire l'image
    docker build -t $APP_NAME .
    
    # Tagger l'image
    docker tag $APP_NAME:latest $ECR_URI/$APP_NAME:latest
    
    # Pousser l'image
    docker push $ECR_URI/$APP_NAME:latest
    
    log_success "Image AramMath construite et poussée"
}

# Construire et pousser l'image Nginx avec SSL
build_and_push_nginx() {
    log_info "Construction de l'image Nginx avec SSL..."
    
    # Construire l'image Nginx
    docker build -f Dockerfile.nginx -t $APP_NAME-nginx .
    
    # Tagger l'image
    docker tag $APP_NAME-nginx:latest $ECR_URI/$APP_NAME-nginx:latest
    
    # Pousser l'image
    docker push $ECR_URI/$APP_NAME-nginx:latest
    
    log_success "Image Nginx construite et poussée"
}

# Créer le repository ECR pour Nginx
create_ecr_nginx() {
    log_info "Création du repository ECR pour Nginx..."
    
    if aws ecr describe-repositories --repository-names $APP_NAME-nginx --region $REGION &> /dev/null; then
        log_warning "Le repository ECR pour Nginx existe déjà"
    else
        aws ecr create-repository --repository-name $APP_NAME-nginx --region $REGION
        log_success "Repository ECR pour Nginx créé"
    fi
}

# Créer le groupe de logs CloudWatch
create_cloudwatch_logs() {
    log_info "Création des groupes de logs CloudWatch..."
    
    # Logs pour AramMath
    if aws logs describe-log-groups --log-group-name-prefix "/ecs/$APP_NAME" --region $REGION &> /dev/null; then
        log_warning "Le groupe de logs AramMath existe déjà"
    else
        aws logs create-log-group --log-group-name "/ecs/$APP_NAME" --region $REGION
        log_success "Groupe de logs AramMath créé"
    fi
    
    # Logs pour Nginx
    if aws logs describe-log-groups --log-group-name-prefix "/ecs/$APP_NAME-nginx" --region $REGION &> /dev/null; then
        log_warning "Le groupe de logs Nginx existe déjà"
    else
        aws logs create-log-group --log-group-name "/ecs/$APP_NAME-nginx" --region $REGION
        log_success "Groupe de logs Nginx créé"
    fi
}

# Créer le service ECS avec SSL
create_ecs_service_ssl() {
    log_info "Création du service ECS avec SSL..."
    
    # Obtenir l'ARN du VPC par défaut
    VPC_ID=$(aws ec2 describe-vpcs --filters "Name=is-default,Values=true" --query 'Vpcs[0].VpcId' --output text --region $REGION)
    
    # Obtenir les subnets
    SUBNET_IDS=$(aws ec2 describe-subnets --filters "Name=vpc-id,Values=$VPC_ID" --query 'Subnets[].SubnetId' --output text --region $REGION)
    
    # Convertir les IDs de subnets en format array
    SUBNET_ARRAY=$(echo $SUBNET_IDS | tr ' ' ',')
    
    # Créer le service avec la nouvelle définition de tâche
    aws ecs create-service \
        --cluster $APP_NAME-cluster \
        --service-name $APP_NAME-service-ssl \
        --task-definition $APP_NAME-nginx-task \
        --desired-count 1 \
        --launch-type FARGATE \
        --network-configuration "awsvpcConfiguration={subnets=[$SUBNET_ARRAY],assignPublicIp=ENABLED}" \
        --region $REGION
    
    log_success "Service ECS avec SSL créé"
}

# Afficher les informations de déploiement
show_deployment_info() {
    log_success "Déploiement SSL terminé !"
    echo ""
    echo "📋 Informations de déploiement:"
    echo "   • Application: $APP_NAME"
    echo "   • Région: $REGION"
    echo "   • Repository ECR AramMath: $ECR_URI/$APP_NAME"
    echo "   • Repository ECR Nginx: $ECR_URI/$APP_NAME-nginx"
    echo "   • Cluster ECS: $APP_NAME-cluster"
    echo "   • Service: $APP_NAME-service-ssl"
    echo ""
    echo "🔐 SSL Configuration:"
    echo "   • Certificat: Auto-signé (développement)"
    echo "   • Ports: 80 (HTTP → HTTPS redirect), 443 (HTTPS)"
    echo "   • Protocoles: TLSv1.2, TLSv1.3"
    echo ""
    echo "🔗 Pour accéder à l'application:"
    echo "   1. Allez dans la console AWS ECS"
    echo "   2. Sélectionnez le cluster '$APP_NAME-cluster'"
    echo "   3. Cliquez sur le service '$APP_NAME-service-ssl'"
    echo "   4. Notez l'IP publique du service"
    echo "   5. Accédez via https://IP_PUBLIQUE (avec avertissement SSL)"
    echo ""
    echo "⚠️  Note: Le certificat est auto-signé, le navigateur affichera un avertissement."
    echo "   Pour la production, utilisez un certificat signé par une CA."
}

# Fonction principale
main() {
    echo "🚀 Déploiement AramMath avec SSL sur AWS"
    echo "========================================"
    
    check_docker
    generate_ssl_certificates
    create_ecr_nginx
    build_and_push_arammath
    build_and_push_nginx
    create_cloudwatch_logs
    create_ecs_service_ssl
    show_deployment_info
}

# Exécuter le script
main "$@"
