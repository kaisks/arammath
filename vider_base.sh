#!/bin/bash

# Script pour vider la base de données MongoDB locale

echo "🗑️  Vidage de la base de données 'aram_ma'..."
echo ""

# Vérifier si MongoDB est accessible
if ! command -v mongosh &> /dev/null && ! command -v mongo &> /dev/null; then
    echo "❌ mongosh/mongo non trouvé. Utilisation de Python..."
    
    python3 << 'PYEOF'
import sys
from pymongo import MongoClient

try:
    client = MongoClient('mongodb://localhost:27017/', serverSelectionTimeoutMS=2000)
    client.server_info()  # Test de connexion
    
    db = client['aram_ma']
    
    collections = ['parents', 'enfants', 'sessions', 'contenus_sessions', 'lecons']
    total = 0
    
    print('🗑️  Vidage de la base de données aram_ma...\n')
    
    for coll_name in collections:
        coll = db[coll_name]
        count = coll.count_documents({})
        if count > 0:
            result = coll.delete_many({})
            deleted = result.deleted_count
            total += deleted
            print(f'✅ {coll_name}: {deleted} document(s) supprimé(s)')
        else:
            print(f'ℹ️  {coll_name}: déjà vide')
    
    print(f'\n✅ Total: {total} document(s) supprimé(s)')
    print('✅ Base de données vidée avec succès !')
    
    client.close()
except Exception as e:
    print(f'❌ Erreur: {e}')
    print('💡 Vérifiez que MongoDB est démarré: brew services start mongodb-community@7.0')
    sys.exit(1)
PYEOF

else
    # Utiliser mongosh ou mongo
    if command -v mongosh &> /dev/null; then
        MONGO_CMD="mongosh"
    else
        MONGO_CMD="mongo"
    fi
    
    $MONGO_CMD --quiet << 'MONGOEOF'
use aram_ma

print("🗑️  Vidage de la base de données 'aram_ma'...")
print("")

var collections = ['parents', 'enfants', 'sessions', 'contenus_sessions', 'lecons'];
var total = 0;

collections.forEach(function(collName) {
    var count = db[collName].countDocuments({});
    if (count > 0) {
        var result = db[collName].deleteMany({});
        var deleted = result.deletedCount;
        total += deleted;
        print("✅ " + collName + ": " + deleted + " document(s) supprimé(s)");
    } else {
        print("ℹ️  " + collName + ": déjà vide");
    }
});

print("");
print("✅ Total: " + total + " document(s) supprimé(s)");
print("✅ Base de données vidée avec succès !");
MONGOEOF

fi








