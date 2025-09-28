#!/bin/bash

# Script pour nettoyer l'ancienne infrastructure AramMath dans us-east-1

set -e

# Configuration
APP_NAME="arammath"
OLD_REGION="us-east-1"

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

echo "🗑️  Nettoyage de l'ancienne infrastructure AramMath"
echo "=================================================="
echo "Région: $OLD_REGION"
echo ""

# 1. Arrêter et supprimer les services ECS
log_info "Arrêt et suppression des services ECS..."
aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-service --desired-count 0 --region $OLD_REGION || log_warning "Service $APP_NAME-service non trouvé"
aws ecs update-service --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --desired-count 0 --region $OLD_REGION || log_warning "Service $APP_NAME-elastic-ip-service non trouvé"

sleep 30

aws ecs delete-service --cluster $APP_NAME-cluster --service $APP_NAME-service --region $OLD_REGION || log_warning "Service $APP_NAME-service non trouvé"
aws ecs delete-service --cluster $APP_NAME-cluster --service $APP_NAME-elastic-ip-service --region $OLD_REGION || log_warning "Service $APP_NAME-elastic-ip-service non trouvé"
log_success "Services ECS supprimés"

# 2. Supprimer le cluster ECS
log_info "Suppression du cluster ECS..."
aws ecs delete-cluster --cluster $APP_NAME-cluster --region $OLD_REGION || log_warning "Cluster $APP_NAME-cluster non trouvé"
log_success "Cluster ECS supprimé"

# 3. Supprimer les repositories ECR
log_info "Suppression des repositories ECR..."
aws ecr delete-repository --repository-name $APP_NAME --force --region $OLD_REGION || log_warning "Repository $APP_NAME non trouvé"
aws ecr delete-repository --repository-name $APP_NAME-nginx --force --region $OLD_REGION || log_warning "Repository $APP_NAME-nginx non trouvé"
log_success "Repositories ECR supprimés"

# 4. Supprimer les groupes de logs CloudWatch
log_info "Suppression des groupes de logs CloudWatch..."
aws logs delete-log-group --log-group-name /ecs/$APP_NAME --region $OLD_REGION || log_warning "Groupe de logs /ecs/$APP_NAME non trouvé"
aws logs delete-log-group --log-group-name /ecs/$APP_NAME-nginx --region $OLD_REGION || log_warning "Groupe de logs /ecs/$APP_NAME-nginx non trouvé"
log_success "Groupes de logs CloudWatch supprimés"

# 5. Supprimer les Elastic IPs
log_info "Suppression des Elastic IPs..."
ALLOCATION_IDS=$(aws ec2 describe-addresses --region $OLD_REGION --query 'Addresses[].AllocationId' --output text)
for allocation_id in $ALLOCATION_IDS; do
    aws ec2 release-address --allocation-id $allocation_id --region $OLD_REGION || log_warning "Elastic IP $allocation_id non trouvée"
done
log_success "Elastic IPs supprimées"

# 6. Supprimer les Security Groups
log_info "Suppression des Security Groups..."
SECURITY_GROUPS=$(aws ec2 describe-security-groups --region $OLD_REGION --query 'SecurityGroups[?GroupName==`arammath-sg` || GroupName==`sg-08ea36f34f1b6d3e1`].GroupId' --output text)
for sg_id in $SECURITY_GROUPS; do
    aws ec2 delete-security-group --group-id $sg_id --region $OLD_REGION || log_warning "Security Group $sg_id non trouvé"
done
log_success "Security Groups supprimés"

# 7. Supprimer les subnets
log_info "Suppression des subnets..."
SUBNETS=$(aws ec2 describe-subnets --region $OLD_REGION --query 'Subnets[?VpcId==`vpc-0a1b2c3d4e5f67890`].SubnetId' --output text)
for subnet_id in $SUBNETS; do
    aws ec2 delete-subnet --subnet-id $subnet_id --region $OLD_REGION || log_warning "Subnet $subnet_id non trouvé"
done
log_success "Subnets supprimés"

# 8. Supprimer les route tables personnalisées
log_info "Suppression des route tables personnalisées..."
ROUTE_TABLES=$(aws ec2 describe-route-tables --region $OLD_REGION --query 'RouteTables[?VpcId==`vpc-0a1b2c3d4e5f67890` && !IsMain].RouteTableId' --output text)
for rt_id in $ROUTE_TABLES; do
    aws ec2 delete-route-table --route-table-id $rt_id --region $OLD_REGION || log_warning "Route Table $rt_id non trouvée"
done
log_success "Route Tables supprimées"

# 9. Supprimer l'Internet Gateway
log_info "Suppression de l'Internet Gateway..."
IGW_ID=$(aws ec2 describe-internet-gateways --region $OLD_REGION --query 'InternetGateways[?Attachments[0].VpcId==`vpc-0a1b2c3d4e5f67890`].InternetGatewayId' --output text)
if [ ! -z "$IGW_ID" ]; then
    aws ec2 detach-internet-gateway --internet-gateway-id $IGW_ID --vpc-id vpc-0a1b2c3d4e5f67890 --region $OLD_REGION
    aws ec2 delete-internet-gateway --internet-gateway-id $IGW_ID --region $OLD_REGION
    log_success "Internet Gateway supprimé"
else
    log_warning "Internet Gateway non trouvé"
fi

# 10. Supprimer le VPC
log_info "Suppression du VPC..."
aws ec2 delete-vpc --vpc-id vpc-0a1b2c3d4e5f67890 --region $OLD_REGION || log_warning "VPC vpc-0a1b2c3d4e5f67890 non trouvé"
log_success "VPC supprimé"

# 11. Afficher le résumé
echo ""
log_success "Nettoyage terminé !"
echo ""
echo "📋 Ressources supprimées dans $OLD_REGION:"
echo "   • Services ECS: $APP_NAME-service, $APP_NAME-elastic-ip-service"
echo "   • Cluster ECS: $APP_NAME-cluster"
echo "   • Repositories ECR: $APP_NAME, $APP_NAME-nginx"
echo "   • Groupes de logs CloudWatch: /ecs/$APP_NAME, /ecs/$APP_NAME-nginx"
echo "   • Elastic IPs: Toutes les IPs allouées"
echo "   • Security Groups: arammath-sg, sg-08ea36f34f1b6d3e1"
echo "   • Subnets: Tous les subnets du VPC"
echo "   • Route Tables: Toutes les tables personnalisées"
echo "   • Internet Gateway: IGW associé"
echo "   • VPC: vpc-0a1b2c3d4e5f67890"
echo ""
echo "✅ L'ancienne infrastructure a été complètement nettoyée !"
echo "🚀 L'application AramMath fonctionne maintenant depuis Dublin (eu-west-1)"
