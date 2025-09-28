#!/bin/bash

# Script de redéploiement du service AramMath

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔄 Redéploiement du service AramMath"
echo "==================================="

# Forcer un nouveau déploiement
aws ecs update-service --cluster $CLUSTER_NAME --service $SERVICE_NAME --force-new-deployment --region $REGION

echo "⏳ Attente de la stabilisation..."
aws ecs wait services-stable --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION

echo "✅ Service redéployé avec succès !"
echo ""

# Obtenir la nouvelle IP
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

echo "🌐 Nouvelle IP: $PUBLIC_IP"
echo "🔗 HTTP: http://$PUBLIC_IP"
echo "🔒 HTTPS: https://$PUBLIC_IP"
