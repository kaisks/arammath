#!/bin/bash

# Script pour sauvegarder l'IP actuelle

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

# Obtenir l'IP actuelle
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

# Sauvegarder dans un fichier
echo "$PUBLIC_IP" > current-ip.txt
echo "📅 $(date)" >> current-ip.txt

echo "💾 IP sauvegardée: $PUBLIC_IP"
echo "📁 Fichier: current-ip.txt"
echo ""
echo "🔗 Accès:"
echo "   • HTTP: http://$PUBLIC_IP"
echo "   • HTTPS: https://$PUBLIC_IP"
