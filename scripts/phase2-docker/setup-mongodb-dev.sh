#!/bin/bash

################################################################################
# Script : setup-mongodb-dev.sh
# Description : Configuration MongoDB pour le développement local
# Base de données : aramtha
# Utilisateur : identifié par email
################################################################################

set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

DB_NAME="aramtha"
MONGO_PORT="27017"

echo -e "${BLUE}🍃 Configuration MongoDB pour le développement${NC}"
echo "Base de données : $DB_NAME"
echo ""

# Vérifier si MongoDB est installé
if ! command -v mongosh &> /dev/null && ! command -v mongo &> /dev/null; then
    echo -e "${YELLOW}⚠️  MongoDB n'est pas installé${NC}"
    echo ""
    echo "Installation de MongoDB..."
    
    # Pour macOS avec Homebrew
    if command -v brew &> /dev/null; then
        echo "Installation via Homebrew..."
        brew tap mongodb/brew
        brew install mongodb-community
        brew services start mongodb-community
        sleep 5
    else
        echo -e "${RED}❌ Homebrew n'est pas installé${NC}"
        echo "Installez MongoDB manuellement : https://www.mongodb.com/docs/manual/installation/"
        exit 1
    fi
fi

# Vérifier que MongoDB est démarré
echo "🔍 Vérification que MongoDB est démarré..."
if command -v mongosh &> /dev/null; then
    MONGO_CMD="mongosh"
elif command -v mongo &> /dev/null; then
    MONGO_CMD="mongo"
else
    echo -e "${RED}❌ MongoDB n'est pas accessible${NC}"
    exit 1
fi

# Tester la connexion
if ! $MONGO_CMD --eval "db.adminCommand('ping')" --quiet > /dev/null 2>&1; then
    echo -e "${YELLOW}⚠️  MongoDB ne répond pas, tentative de démarrage...${NC}"
    
    # Essayer de démarrer MongoDB
    if command -v brew &> /dev/null; then
        brew services start mongodb-community
        sleep 5
    fi
    
    # Vérifier à nouveau
    if ! $MONGO_CMD --eval "db.adminCommand('ping')" --quiet > /dev/null 2>&1; then
        echo -e "${RED}❌ Impossible de se connecter à MongoDB${NC}"
        echo "Démarrez MongoDB manuellement :"
        echo "  brew services start mongodb-community"
        exit 1
    fi
fi

echo -e "${GREEN}✅ MongoDB est accessible${NC}"

# Créer la base de données et les collections nécessaires
echo ""
echo "📝 Création de la base de données et configuration..."

# Script MongoDB pour créer la base et les collections
$MONGO_CMD --quiet << 'MONGOEOF'
// Basculer vers la base de données
use aramtha

// Créer une collection users si elle n'existe pas
db.createCollection("users")
db.createCollection("sessions")

// Créer des index pour optimiser les recherches par email
db.users.createIndex({ email: 1 }, { unique: true })
db.users.createIndex({ createdAt: 1 })

// Créer un index pour les sessions
db.sessions.createIndex({ userId: 1 })
db.sessions.createIndex({ expiresAt: 1 }, { expireAfterSeconds: 0 })

print("✅ Base de données 'aramtha' créée")
print("✅ Collections 'users' et 'sessions' créées")
print("✅ Index créés pour optimiser les recherches")
MONGOEOF

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ Base de données et collections créées${NC}"
else
    echo -e "${RED}❌ Erreur lors de la création de la base de données${NC}"
    exit 1
fi

# Demander à l'utilisateur s'il veut créer un utilisateur de test
echo ""
echo "=========================================="
echo "📋 Configuration terminée !"
echo "=========================================="
echo ""
echo "📋 Informations de connexion :"
echo "   • Base de données : $DB_NAME"
echo "   • Host : localhost"
echo "   • Port : $MONGO_PORT"
echo "   • URI : mongodb://localhost:$MONGO_PORT/$DB_NAME"
echo ""
echo "📋 Structure créée :"
echo "   • Collection : users (avec index unique sur email)"
echo "   • Collection : sessions (avec index sur userId et expiration)"
echo ""
echo "📋 Schema suggéré pour les utilisateurs :"
echo "   {"
echo "     email: String (unique, indexé),"
echo "     password: String (hashé),"
echo "     name: String,"
echo "     createdAt: Date,"
echo "     updatedAt: Date"
echo "   }"
echo ""
echo "📋 Pour créer un utilisateur de test, exécutez :"
echo "   mongosh mongodb://localhost:$MONGO_PORT/$DB_NAME"
echo "   db.users.insertOne({"
echo "     email: 'test@example.com',"
echo "     password: '\$2b\$10\$...', // Mot de passe hashé"
echo "     name: 'Test User',"
echo "     createdAt: new Date(),"
echo "     updatedAt: new Date()"
echo "   })"
echo ""
echo -e "${GREEN}✅ Configuration MongoDB développement terminée !${NC}"

