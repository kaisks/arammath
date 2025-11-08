#!/bin/bash

################################################################################
# Script : create-user-dev.sh
# Description : Créer un utilisateur de test dans MongoDB local
# Identifiant : email
################################################################################

set +e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

DB_NAME="aramtha"
MONGO_PORT="27017"

echo -e "${BLUE}👤 Création d'un utilisateur de test${NC}"
echo ""

# Demander l'email
read -p "📧 Email de l'utilisateur : " USER_EMAIL

if [ -z "$USER_EMAIL" ]; then
    echo -e "${RED}❌ L'email est requis${NC}"
    exit 1
fi

# Vérifier le format de l'email (basique)
if [[ ! "$USER_EMAIL" =~ ^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$ ]]; then
    echo -e "${YELLOW}⚠️  Format d'email invalide, continuation quand même...${NC}"
fi

# Demander le mot de passe
read -sp "🔒 Mot de passe : " USER_PASSWORD
echo ""

if [ -z "$USER_PASSWORD" ]; then
    echo -e "${RED}❌ Le mot de passe est requis${NC}"
    exit 1
fi

# Demander le nom (optionnel)
read -p "👤 Nom (optionnel) : " USER_NAME

# Générer un hash de mot de passe (bcrypt)
echo ""
echo "🔐 Génération du hash du mot de passe..."

# Utiliser Node.js ou Python pour générer le hash bcrypt
if command -v node &> /dev/null; then
    PASSWORD_HASH=$(node -e "const bcrypt = require('bcrypt'); bcrypt.hash('$USER_PASSWORD', 10).then(hash => console.log(hash));" 2>/dev/null)
    
    if [ -z "$PASSWORD_HASH" ]; then
        echo -e "${YELLOW}⚠️  bcrypt non disponible, installation...${NC}"
        npm install bcrypt 2>/dev/null
        PASSWORD_HASH=$(node -e "const bcrypt = require('bcrypt'); bcrypt.hash('$USER_PASSWORD', 10).then(hash => console.log(hash));")
    fi
elif command -v python3 &> /dev/null; then
    PASSWORD_HASH=$(python3 -c "import bcrypt; print(bcrypt.hashpw('$USER_PASSWORD'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8'))" 2>/dev/null)
    
    if [ $? -ne 0 ]; then
        echo -e "${YELLOW}⚠️  bcrypt non disponible, installation...${NC}"
        pip3 install bcrypt 2>/dev/null
        PASSWORD_HASH=$(python3 -c "import bcrypt; print(bcrypt.hashpw('$USER_PASSWORD'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8'))")
    fi
else
    echo -e "${YELLOW}⚠️  Node.js ou Python3 requis pour générer le hash${NC}"
    echo "Le mot de passe sera stocké en clair (non recommandé pour la production)"
    PASSWORD_HASH="$USER_PASSWORD"
fi

# Créer l'utilisateur dans MongoDB
echo ""
echo "📝 Création de l'utilisateur dans MongoDB..."

mongosh mongodb://localhost:$MONGO_PORT/$DB_NAME --quiet << EOF
// Vérifier si l'utilisateur existe déjà
var existingUser = db.users.findOne({ email: "$USER_EMAIL" });

if (existingUser) {
    print("⚠️  Un utilisateur avec cet email existe déjà");
    print("Email: " + existingUser.email);
    print("Créé le: " + existingUser.createdAt);
} else {
    // Créer le nouvel utilisateur
    var user = {
        email: "$USER_EMAIL",
        password: "$PASSWORD_HASH",
        name: "$USER_NAME" || "",
        createdAt: new Date(),
        updatedAt: new Date()
    };
    
    var result = db.users.insertOne(user);
    
    if (result.insertedId) {
        print("✅ Utilisateur créé avec succès");
        print("ID: " + result.insertedId);
        print("Email: " + "$USER_EMAIL");
    } else {
        print("❌ Erreur lors de la création de l'utilisateur");
    }
}
EOF

if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo -e "${GREEN}✅ Utilisateur créé !${NC}"
    echo "=========================================="
    echo ""
    echo "📋 Informations :"
    echo "   • Email : $USER_EMAIL"
    echo "   • Base de données : $DB_NAME"
    echo ""
    echo "📋 Pour vous connecter :"
    echo "   • Utilisez l'email comme identifiant"
    echo "   • URI MongoDB : mongodb://localhost:$MONGO_PORT/$DB_NAME"
else
    echo -e "${RED}❌ Erreur lors de la création de l'utilisateur${NC}"
    exit 1
fi

