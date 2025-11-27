#!/usr/bin/env python3
"""
Script pour vider la base de données MongoDB locale
"""

import os
from dotenv import load_dotenv
from flask import Flask
from flask_pymongo import PyMongo

# Charger les variables d'environnement
load_dotenv()

# Configuration Flask et MongoDB
app = Flask(__name__)
app.config["MONGO_URI"] = os.getenv('MONGO_URI', 'mongodb://localhost:27017/aram_ma')
mongo = PyMongo(app)
db = mongo.db

def clear_database():
    """Vider toutes les collections de la base de données"""
    print("🗑️  Vidage de la base de données 'aram_ma'...\n")
    
    # Liste des collections à vider
    collections = ['parents', 'enfants', 'sessions', 'contenus_sessions', 'lecons']
    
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

if __name__ == '__main__':
    try:
        # Confirmation
        print("⚠️  ATTENTION : Cette opération va supprimer TOUTES les données de la base 'aram_ma'")
        print("   Collections: parents, enfants, sessions, contenus_sessions, lecons")
        response = input("\n   Continuer ? (oui/non): ").strip().lower()
        
        if response in ['oui', 'o', 'yes', 'y']:
            clear_database()
        else:
            print("\n❌ Opération annulée.")
    except KeyboardInterrupt:
        print("\n\n❌ Opération annulée par l'utilisateur.")
    except Exception as e:
        print(f"\n❌ Erreur: {e}")
        import traceback
        traceback.print_exc()








