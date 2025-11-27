#!/usr/bin/env python3
"""
Script pour vérifier et corriger les problèmes de mot de passe
"""

import sys
import os
from dotenv import load_dotenv

# Charger les variables d'environnement
load_dotenv()

# Configuration MongoDB
from flask import Flask
from flask_pymongo import PyMongo

app = Flask(__name__)
app.config["MONGO_URI"] = os.getenv('MONGO_URI', 'mongodb://localhost:27017/aram_ma')
mongo = PyMongo(app)
db = mongo.db

from models import Parent

def check_users():
    """Vérifier les utilisateurs dans la base de données"""
    print("🔍 Vérification des utilisateurs dans la base de données...\n")
    
    users = list(db.parents.find({}))
    
    if not users:
        print("❌ Aucun utilisateur trouvé dans la base de données.")
        return
    
    print(f"✅ {len(users)} utilisateur(s) trouvé(s)\n")
    
    for user in users:
        email = user.get('email', 'N/A')
        password_hash = user.get('password_hash', '')
        
        print(f"📧 Email: {email}")
        print(f"   Hash: {password_hash[:50]}..." if password_hash else "   ❌ Pas de hash trouvé")
        print(f"   Type du hash: {type(password_hash)}")
        
        # Tester la création d'un objet Parent
        try:
            parent = Parent.from_dict(user)
            print(f"   ✅ Objet Parent créé avec succès")
            print(f"   Hash dans objet: {parent.password_hash[:50] if parent.password_hash else 'None'}...")
        except Exception as e:
            print(f"   ❌ Erreur lors de la création: {e}")
        
        print()

if __name__ == '__main__':
    try:
        check_users()
    except Exception as e:
        print(f"❌ Erreur: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)








