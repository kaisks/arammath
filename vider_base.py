#!/usr/bin/env python3
"""
Script pour vider la base de données MongoDB en utilisant la configuration Flask
"""

import os
import sys
from dotenv import load_dotenv

# Charger les variables d'environnement
load_dotenv()

# Importer Flask et PyMongo
from flask import Flask
from flask_pymongo import PyMongo

# Créer une application Flask
app = Flask(__name__)
app.config["MONGO_URI"] = os.getenv('MONGO_URI', 'mongodb://localhost:27017/aram_ma')

# Initialiser PyMongo
mongo = PyMongo(app)
db = mongo.db

def vider_base():
    """Vider toutes les collections"""
    print("🗑️  Vidage de la base de données 'aram_ma'...\n")
    
    collections = ['parents', 'enfants', 'sessions', 'contenus_sessions', 'lecons']
    total = 0
    
    for coll_name in collections:
        try:
            coll = db[coll_name]
            count = coll.count_documents({})
            
            if count > 0:
                result = coll.delete_many({})
                deleted = result.deleted_count
                total += deleted
                print(f"✅ {coll_name}: {deleted} document(s) supprimé(s)")
            else:
                print(f"ℹ️  {coll_name}: déjà vide")
        except Exception as e:
            print(f"⚠️  {coll_name}: erreur - {e}")
    
    print(f"\n✅ Total: {total} document(s) supprimé(s)")
    print("✅ Base de données vidée avec succès !")

if __name__ == '__main__':
    try:
        # Test de connexion
        db.list_collection_names()
        
        # Vider la base
        vider_base()
    except Exception as e:
        print(f"❌ Erreur de connexion à MongoDB: {e}")
        print("\n💡 Vérifiez que MongoDB est démarré:")
        print("   brew services start mongodb-community@7.0")
        print("\n💡 Ou vérifiez votre URI MongoDB dans .env:")
        print("   MONGO_URI=mongodb://localhost:27017/aram_ma")
        sys.exit(1)








