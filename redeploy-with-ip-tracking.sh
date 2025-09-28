#!/bin/bash

# Script de redéploiement avec suivi d'IP

CLUSTER_NAME="arammath-cluster"
SERVICE_NAME="arammath-elastic-ip-service-v2"
REGION="eu-west-1"

echo "🔄 Redéploiement avec Suivi d'IP"
echo "==============================="

# Obtenir l'IP avant redéploiement
echo "📊 IP avant redéploiement:"
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
OLD_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)
echo "   • Ancienne IP: $OLD_IP"

# Forcer un nouveau déploiement
echo ""
echo "🚀 Lancement du redéploiement..."
aws ecs update-service --cluster $CLUSTER_NAME --service $SERVICE_NAME --force-new-deployment --region $REGION

echo "⏳ Attente de la stabilisation..."
aws ecs wait services-stable --cluster $CLUSTER_NAME --services $SERVICE_NAME --region $REGION

# Obtenir la nouvelle IP
echo ""
echo "📊 IP après redéploiement:"
TASK_ARN=$(aws ecs list-tasks --cluster $CLUSTER_NAME --service-name $SERVICE_NAME --region $REGION --query 'taskArns[0]' --output text)
NETWORK_INTERFACE_ID=$(aws ecs describe-tasks --cluster $CLUSTER_NAME --tasks $TASK_ARN --region $REGION --query 'tasks[0].attachments[0].details[?name==`networkInterfaceId`].value' --output text)
NEW_IP=$(aws ec2 describe-network-interfaces --network-interface-ids $NETWORK_INTERFACE_ID --region $REGION --query 'NetworkInterfaces[0].Association.PublicIp' --output text)
echo "   • Nouvelle IP: $NEW_IP"

# Comparer les IPs
if [ "$OLD_IP" = "$NEW_IP" ]; then
    echo "   • ✅ IP inchangée"
else
    echo "   • 🔄 IP changée: $OLD_IP → $NEW_IP"
fi

echo ""
echo "✅ Redéploiement terminé !"
echo ""
echo "🔗 Accès à l'application:"
echo "   • HTTP: http://$NEW_IP"
echo "   • HTTPS: https://$NEW_IP"
echo ""
echo "📝 Note: L'IP peut changer lors des redéploiements."
echo "   Utilisez monitor-ip-advanced.sh pour vérifier l'IP actuelle."
