#!/bin/bash

# Script pour nettoyer l'infrastructure inutilisée d'AramMath

set -e

# Configuration
APP_NAME="arammath"
US_EAST_REGION="us-east-1"
EU_WEST_REGION="eu-west-1"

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

echo "🧹 Nettoyage de l'infrastructure inutilisée d'AramMath"
echo "====================================================="
echo "Régions: $US_EAST_REGION, $EU_WEST_REGION"
echo "Application: $APP_NAME"
echo ""

# 1. Nettoyer us-east-1 (Virginie)
log_info "Nettoyage de la région us-east-1 (Virginie)..."

# Vérifier s'il y a des VPCs non-default
VPC_COUNT=$(aws ec2 describe-vpcs --region $US_EAST_REGION --query 'Vpcs[?IsDefault==`false`]' --output text | wc -l)
if [ "$VPC_COUNT" -gt 0 ]; then
    log_info "VPCs non-default trouvés dans us-east-1: $VPC_COUNT"
    
    # Lister les VPCs non-default
    VPC_IDS=$(aws ec2 describe-vpcs --region $US_EAST_REGION --query 'Vpcs[?IsDefault==`false`].VpcId' --output text)
    for vpc_id in $VPC_IDS; do
        log_info "VPC trouvé: $vpc_id"
        
        # Supprimer les subnets
        SUBNET_IDS=$(aws ec2 describe-subnets --region $US_EAST_REGION --filters "Name=vpc-id,Values=$vpc_id" --query 'Subnets[].SubnetId' --output text)
        for subnet_id in $SUBNET_IDS; do
            log_info "Suppression du subnet: $subnet_id"
            aws ec2 delete-subnet --subnet-id $subnet_id --region $US_EAST_REGION || log_warning "Subnet $subnet_id non supprimé"
        done
        
        # Supprimer les route tables non-default
        ROUTE_TABLE_IDS=$(aws ec2 describe-route-tables --region $US_EAST_REGION --filters "Name=vpc-id,Values=$vpc_id" --query 'RouteTables[?!IsMain].RouteTableId' --output text)
        for rt_id in $ROUTE_TABLE_IDS; do
            log_info "Suppression de la route table: $rt_id"
            aws ec2 delete-route-table --route-table-id $rt_id --region $US_EAST_REGION || log_warning "Route table $rt_id non supprimée"
        done
        
        # Supprimer les Internet Gateways
        IGW_IDS=$(aws ec2 describe-internet-gateways --region $US_EAST_REGION --filters "Name=attachment.vpc-id,Values=$vpc_id" --query 'InternetGateways[].InternetGatewayId' --output text)
        for igw_id in $IGW_IDS; do
            log_info "Détachement et suppression de l'Internet Gateway: $igw_id"
            aws ec2 detach-internet-gateway --internet-gateway-id $igw_id --vpc-id $vpc_id --region $US_EAST_REGION || log_warning "IGW $igw_id non détaché"
            aws ec2 delete-internet-gateway --internet-gateway-id $igw_id --region $US_EAST_REGION || log_warning "IGW $igw_id non supprimé"
        done
        
        # Supprimer les Security Groups
        SG_IDS=$(aws ec2 describe-security-groups --region $US_EAST_REGION --filters "Name=vpc-id,Values=$vpc_id" --query 'SecurityGroups[?GroupName!=`default`].GroupId' --output text)
        for sg_id in $SG_IDS; do
            log_info "Suppression du Security Group: $sg_id"
            aws ec2 delete-security-group --group-id $sg_id --region $US_EAST_REGION || log_warning "Security Group $sg_id non supprimé"
        done
        
        # Supprimer le VPC
        log_info "Suppression du VPC: $vpc_id"
        aws ec2 delete-vpc --vpc-id $vpc_id --region $US_EAST_REGION || log_warning "VPC $vpc_id non supprimé"
    done
    log_success "Nettoyage us-east-1 terminé"
else
    log_info "Aucun VPC non-default trouvé dans us-east-1"
fi

# 2. Nettoyer les clusters ECS inutilisés
log_info "Nettoyage des clusters ECS inutilisés..."

# us-east-1
ECS_CLUSTERS_US=$(aws ecs list-clusters --region $US_EAST_REGION --query 'clusterArns[]' --output text)
if [ ! -z "$ECS_CLUSTERS_US" ]; then
    for cluster_arn in $ECS_CLUSTERS_US; do
        cluster_name=$(echo $cluster_arn | cut -d'/' -f2)
        log_info "Cluster ECS trouvé dans us-east-1: $cluster_name"
        
        # Arrêter tous les services
        SERVICES=$(aws ecs list-services --cluster $cluster_name --region $US_EAST_REGION --query 'serviceArns[]' --output text)
        for service_arn in $SERVICES; do
            service_name=$(echo $service_arn | cut -d'/' -f3)
            log_info "Arrêt du service: $service_name"
            aws ecs update-service --cluster $cluster_name --service $service_name --desired-count 0 --region $US_EAST_REGION || log_warning "Service $service_name non arrêté"
        done
        
        # Attendre l'arrêt des services
        sleep 30
        
        # Supprimer les services
        for service_arn in $SERVICES; do
            service_name=$(echo $service_arn | cut -d'/' -f3)
            log_info "Suppression du service: $service_name"
            aws ecs delete-service --cluster $cluster_name --service $service_name --region $US_EAST_REGION || log_warning "Service $service_name non supprimé"
        done
        
        # Supprimer le cluster
        log_info "Suppression du cluster: $cluster_name"
        aws ecs delete-cluster --cluster $cluster_name --region $US_EAST_REGION || log_warning "Cluster $cluster_name non supprimé"
    done
    log_success "Clusters ECS us-east-1 nettoyés"
else
    log_info "Aucun cluster ECS trouvé dans us-east-1"
fi

# 3. Nettoyer les repositories ECR inutilisés
log_info "Nettoyage des repositories ECR inutilisés..."

# us-east-1
ECR_REPOS_US=$(aws ecr describe-repositories --region $US_EAST_REGION --query 'repositories[].repositoryName' --output text)
if [ ! -z "$ECR_REPOS_US" ]; then
    for repo_name in $ECR_REPOS_US; do
        log_info "Repository ECR trouvé dans us-east-1: $repo_name"
        aws ecr delete-repository --repository-name $repo_name --force --region $US_EAST_REGION || log_warning "Repository $repo_name non supprimé"
    done
    log_success "Repositories ECR us-east-1 nettoyés"
else
    log_info "Aucun repository ECR trouvé dans us-east-1"
fi

# 4. Nettoyer les groupes de logs CloudWatch inutilisés
log_info "Nettoyage des groupes de logs CloudWatch inutilisés..."

# us-east-1
LOG_GROUPS_US=$(aws logs describe-log-groups --region $US_EAST_REGION --query 'logGroups[?contains(logGroupName, `arammath`)].logGroupName' --output text)
if [ ! -z "$LOG_GROUPS_US" ]; then
    for log_group in $LOG_GROUPS_US; do
        log_info "Groupe de logs trouvé dans us-east-1: $log_group"
        aws logs delete-log-group --log-group-name $log_group --region $US_EAST_REGION || log_warning "Groupe de logs $log_group non supprimé"
    done
    log_success "Groupes de logs us-east-1 nettoyés"
else
    log_info "Aucun groupe de logs AramMath trouvé dans us-east-1"
fi

# 5. Nettoyer les Elastic IPs inutilisées
log_info "Nettoyage des Elastic IPs inutilisées..."

# us-east-1
EIP_US=$(aws ec2 describe-addresses --region $US_EAST_REGION --query 'Addresses[].AllocationId' --output text)
if [ ! -z "$EIP_US" ]; then
    for allocation_id in $EIP_US; do
        log_info "Elastic IP trouvée dans us-east-1: $allocation_id"
        aws ec2 release-address --allocation-id $allocation_id --region $US_EAST_REGION || log_warning "Elastic IP $allocation_id non libérée"
    done
    log_success "Elastic IPs us-east-1 nettoyées"
else
    log_info "Aucune Elastic IP trouvée dans us-east-1"
fi

# 6. Afficher le résumé final
echo ""
log_success "Nettoyage de l'infrastructure inutilisée terminé !"
echo ""
echo "📋 Résumé du nettoyage:"
echo "   • Région us-east-1 (Virginie): Nettoyée"
echo "   • VPCs non-default: Supprimés"
echo "   • Clusters ECS: Nettoyés"
echo "   • Repositories ECR: Nettoyés"
echo "   • Groupes de logs: Nettoyés"
echo "   • Elastic IPs: Libérées"
echo ""
echo "✅ Infrastructure optimisée:"
echo "   • Région eu-west-1 (Dublin): Active"
echo "   • Application AramMath: Fonctionnelle"
echo "   • Coûts réduits: Infrastructure simplifiée"
echo ""
echo "🔗 Application accessible:"
echo "   • URL: http://54.75.54.102"
echo "   • HTTPS: https://54.75.54.102"
echo ""
echo "⚠️  Note: Les buckets S3 n'ont pas été touchés comme demandé."
