#!/bin/bash

# Script pour générer un certificat SSL auto-signé pour AramMath

echo "🔐 Génération du certificat SSL pour AramMath..."

# Créer le répertoire SSL
mkdir -p ssl

# Générer la clé privée
openssl genrsa -out ssl/key.pem 2048

# Générer le certificat auto-signé
openssl req -new -x509 -key ssl/key.pem -out ssl/cert.pem -days 365 -subj "/C=FR/ST=France/L=Paris/O=AramMath/OU=Education/CN=arammath.local"

# Ajuster les permissions
chmod 600 ssl/key.pem
chmod 644 ssl/cert.pem

echo "✅ Certificat SSL généré avec succès !"
echo "📁 Fichiers créés :"
echo "   - ssl/cert.pem (certificat)"
echo "   - ssl/key.pem (clé privée)"
echo ""
echo "⚠️  Note : Ce certificat est auto-signé et générera un avertissement dans le navigateur."
echo "   Pour la production, utilisez un certificat signé par une autorité de certification."
