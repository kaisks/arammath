#!/bin/bash

# Script de monitoring de l'IP publique d'AramMath

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔍 Monitoring de l'IP publique d'AramMath"
echo "========================================"

# Obtenir l'IP actuelle
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

echo "📅 $(date)"
echo "🌐 IP publique actuelle: $PUBLIC_IP"
echo "🔗 HTTP: http://$PUBLIC_IP"
echo "🔒 HTTPS: https://$PUBLIC_IP"
echo ""

# Test de connectivité
if curl -I --connect-timeout 5 http://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ HTTP: Accessible"
else
    echo "❌ HTTP: Non accessible"
fi

if curl -I -k --connect-timeout 5 https://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ HTTPS: Accessible"
else
    echo "❌ HTTPS: Non accessible"
fi

echo "========================================"
