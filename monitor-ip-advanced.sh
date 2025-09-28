#!/bin/bash

# Script de monitoring avancé pour AramMath

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔍 Monitoring Avancé d'AramMath"
echo "=============================="
echo "📅 $(date)"
echo ""

# Obtenir l'IP actuelle
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
PUBLIC_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)

echo "🌐 IP publique actuelle: $PUBLIC_IP"
echo "🔗 Interface réseau: $NETWORK_INTERFACE_ID"
echo ""

# Test de connectivité détaillé
echo "🧪 Tests de connectivité:"
echo "------------------------"

# Test HTTP
echo -n "HTTP: "
if curl -I --connect-timeout 5 http://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ Accessible"
else
    echo "❌ Non accessible"
fi

# Test HTTPS
echo -n "HTTPS: "
if curl -I -k --connect-timeout 5 https://$PUBLIC_IP > /dev/null 2>&1; then
    echo "✅ Accessible"
else
    echo "❌ Non accessible"
fi

echo ""
echo "🔗 URLs d'accès:"
echo "   • HTTP: http://$PUBLIC_IP"
echo "   • HTTPS: https://$PUBLIC_IP"
echo ""

# Vérifier l'état du service
echo "📊 État du service ECS:"
echo "----------------------"
SERVICE_STATUS=$(aws ecs describe-services --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION --query 'services[0].{Status:status,RunningCount:runningCount,DesiredCount:desiredCount}' --output table)
echo "$SERVICE_STATUS"
echo ""

# Vérifier les logs récents
echo "📝 Logs récents (dernières 5 lignes):"
echo "------------------------------------"
aws logs tail /ecs/arammath --region $REGION --since 5m --follow=false | tail -5 || echo "Aucun log récent"
echo ""

echo "=============================="
