#!/usr/bin/env python3
"""
Script simple pour vider la base de données MongoDB
"""

from pymongo import MongoClient

try:
    # Connexion à MongoDB
    client = MongoClient('mongodb://localhost:27017/', serverSelectionTimeoutMS=5000)
    
    # Test de connexion
    client.server_info()
    
    # Sélectionner la base de données
    db = client['aram_ma']
    
    # Collections à vider
    collections = ['parents', 'enfants', 'sessions', 'contenus_sessions', 'lecons']
    
    print("🗑️  Vidage de la base de données 'aram_ma'...\n")
    
    total_deleted = 0
    
    for collection_name in collections:
        collection = db[collection_name]
        count = collection.count_documents({})
        
        if count > 0:
            result = collection.delete_many({})
            deleted = result.deleted_count
            total_deleted += deleted
            print(f"✅ {collection_name}: {deleted} document(s) supprimé(s)")
        else:
            print(f"ℹ️  {collection_name}: déjà vide")
    
    print(f"\n✅ Total: {total_deleted} document(s) supprimé(s)")
    print("✅ Base de données vidée avec succès !")
    
    client.close()
    
except Exception as e:
    print(f"❌ Erreur: {e}")
    print("\n💡 Vérifiez que MongoDB est démarré:")
    print("   brew services start mongodb-community@7.0")
    import sys
    sys.exit(1)








