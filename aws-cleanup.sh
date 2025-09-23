#!/bin/bash

# Script de nettoyage AWS pour AramMath
# Ce script supprime toutes les ressources AWS créées pour l'application

set -e

echo "🧹 Nettoyage des ressources AWS pour AramMath..."

# Variables de configuration
APP_NAME="arammath"
REGION="us-east-1"
ECR_REPOSITORY="arammath"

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

# Supprimer le service ECS
delete_ecs_service() {
    log_info "Suppression du service ECS..."
    
    if aws ecs describe-services --cluster $APP_NAME-cluster --services $APP_NAME-service --region $REGION &> /dev/null; then
        aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-service --desired-count 0 --region $REGION
        aws ecs wait services-stable --cluster $APP_NAME-cluster --services $APP_NAME-service --region $REGION
        aws ecs delete-service --cluster $APP_NAME-cluster --service $APP_NAME-service --region $REGION
        log_success "Service ECS supprimé"
    else
        log_warning "Le service ECS n'existe pas"
    fi
}

# Supprimer la définition de tâche ECS
delete_task_definition() {
    log_info "Suppression de la définition de tâche ECS..."
    
    TASK_DEFINITION_ARN=$(aws ecs list-task-definitions --family-prefix $APP_NAME-task --region $REGION --query 'taskDefinitionArns[0]' --output text)
    
    if [ "$TASK_DEFINITION_ARN" != "None" ] && [ "$TASK_DEFINITION_ARN" != "" ]; then
        aws ecs deregister-task-definition --task-definition $TASK_DEFINITION_ARN --region $REGION
        log_success "Définition de tâche supprimée"
    else
        log_warning "La définition de tâche n'existe pas"
    fi
}

# Supprimer le cluster ECS
delete_ecs_cluster() {
    log_info "Suppression du cluster ECS..."
    
    if aws ecs describe-clusters --clusters $APP_NAME-cluster --region $REGION &> /dev/null; then
        aws ecs delete-cluster --cluster $APP_NAME-cluster --region $REGION
        log_success "Cluster ECS supprimé"
    else
        log_warning "Le cluster ECS n'existe pas"
    fi
}

# Supprimer le repository ECR
delete_ecr_repository() {
    log_info "Suppression du repository ECR..."
    
    if aws ecr describe-repositories --repository-names $ECR_REPOSITORY --region $REGION &> /dev/null; then
        # Supprimer toutes les images
        aws ecr list-images --repository-name $ECR_REPOSITORY --region $REGION --query 'imageIds[*]' --output json > images.json
        
        if [ -s images.json ] && [ "$(cat images.json)" != "[]" ]; then
            aws ecr batch-delete-image --repository-name $ECR_REPOSITORY --image-ids file://images.json --region $REGION
        fi
        
        # Supprimer le repository
        aws ecr delete-repository --repository-name $ECR_REPOSITORY --force --region $REGION
        
        # Nettoyer le fichier temporaire
        rm -f images.json
        
        log_success "Repository ECR supprimé"
    else
        log_warning "Le repository ECR n'existe pas"
    fi
}

# Supprimer le groupe de logs CloudWatch
delete_cloudwatch_logs() {
    log_info "Suppression du groupe de logs CloudWatch..."
    
    if aws logs describe-log-groups --log-group-name "/ecs/$APP_NAME" --region $REGION &> /dev/null; then
        aws logs delete-log-group --log-group-name "/ecs/$APP_NAME" --region $REGION
        log_success "Groupe de logs supprimé"
    else
        log_warning "Le groupe de logs n'existe pas"
    fi
}

# Fonction principale
main() {
    log_info "Début du nettoyage des ressources AWS pour AramMath"
    
    delete_ecs_service
    delete_task_definition
    delete_ecs_cluster
    delete_ecr_repository
    delete_cloudwatch_logs
    
    log_success "Nettoyage terminé avec succès ! 🧹"
    echo ""
    echo "📋 Ressources supprimées:"
    echo "   • Service ECS: $APP_NAME-service"
    echo "   • Définition de tâche: $APP_NAME-task"
    echo "   • Cluster ECS: $APP_NAME-cluster"
    echo "   • Repository ECR: $ECR_REPOSITORY"
    echo "   • Groupe de logs: /ecs/$APP_NAME"
}

# Exécuter le script
main "$@"
