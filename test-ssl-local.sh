#!/bin/bash

# Script pour tester AramMath avec SSL en local

echo "🔐 Test d'AramMath avec SSL en local"
echo "===================================="

# Vérifier que les certificats existent
if [ ! -f "ssl/cert.pem" ] || [ ! -f "ssl/key.pem" ]; then
    echo "❌ Certificats SSL manquants. Génération..."
    ./generate-ssl.sh
fi

# Arrêter les conteneurs existants
echo "🛑 Arrêt des conteneurs existants..."
docker-compose -f docker-compose.nginx.yml down

# Construire et démarrer les conteneurs
echo "🚀 Démarrage des conteneurs avec SSL..."
docker-compose -f docker-compose.nginx.yml up --build -d

# Attendre que les services soient prêts
echo "⏳ Attente du démarrage des services..."
sleep 10

# Vérifier le statut
echo "📊 Statut des conteneurs:"
docker-compose -f docker-compose.nginx.yml ps

echo ""
echo "🔗 URLs d'accès:"
echo "   • HTTP (redirige vers HTTPS): http://localhost"
echo "   • HTTPS: https://localhost"
echo ""
echo "⚠️  Note: Le navigateur affichera un avertissement de sécurité car le certificat est auto-signé."
echo "   Cliquez sur 'Avancé' puis 'Continuer vers localhost' pour accéder à l'application."
echo ""
echo "🛠️  Pour arrêter les services:"
echo "   docker-compose -f docker-compose.nginx.yml down"
