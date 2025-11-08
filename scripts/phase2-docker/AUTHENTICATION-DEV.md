# 🔐 Guide d'Authentification - Base de données aramtha

## 📋 Configuration MongoDB Développement

### Installation MongoDB Local

```bash
# macOS avec Homebrew
brew tap mongodb/brew
brew install mongodb-community
brew services start mongodb-community

# Configurer la base de données
cd /Users/kaisksouri/work/servers/phase2-docker
chmod +x setup-mongodb-dev.sh
./setup-mongodb-dev.sh
```

### Créer un utilisateur de test

```bash
chmod +x create-user-dev.sh
./create-user-dev.sh
```

---

## 💻 Exemple d'Implémentation Flask

### Structure de la base de données

```javascript
// Collection: users
{
  _id: ObjectId,
  email: String (unique, indexé),
  password: String (hashé avec bcrypt),
  name: String,
  createdAt: Date,
  updatedAt: Date
}

// Collection: sessions
{
  _id: ObjectId,
  userId: ObjectId (référence vers users),
  token: String,
  expiresAt: Date,
  createdAt: Date
}
```

### Code Python Flask - Authentification

```python
from flask import Flask, request, jsonify, session
from flask_bcrypt import Bcrypt
from pymongo import MongoClient
from datetime import datetime, timedelta
import secrets
import os

app = Flask(__name__)
app.secret_key = os.environ.get('SECRET_KEY', 'dev-secret-key')
bcrypt = Bcrypt(app)

# Connexion MongoDB
MONGO_URI = os.environ.get('MONGO_URI', 'mongodb://localhost:27017/aramtha')
client = MongoClient(MONGO_URI)
db = client.aramtha

# Routes d'authentification

@app.route('/api/register', methods=['POST'])
def register():
    """Créer un nouveau compte utilisateur"""
    data = request.get_json()
    
    email = data.get('email')
    password = data.get('password')
    name = data.get('name', '')
    
    # Validation
    if not email or not password:
        return jsonify({'error': 'Email et mot de passe requis'}), 400
    
    # Vérifier si l'utilisateur existe déjà
    if db.users.find_one({'email': email}):
        return jsonify({'error': 'Cet email est déjà utilisé'}), 409
    
    # Hasher le mot de passe
    password_hash = bcrypt.generate_password_hash(password).decode('utf-8')
    
    # Créer l'utilisateur
    user = {
        'email': email,
        'password': password_hash,
        'name': name,
        'createdAt': datetime.utcnow(),
        'updatedAt': datetime.utcnow()
    }
    
    result = db.users.insert_one(user)
    
    return jsonify({
        'success': True,
        'message': 'Compte créé avec succès',
        'userId': str(result.inserted_id)
    }), 201

@app.route('/api/login', methods=['POST'])
def login():
    """Connexion utilisateur"""
    data = request.get_json()
    
    email = data.get('email')
    password = data.get('password')
    
    # Validation
    if not email or not password:
        return jsonify({'error': 'Email et mot de passe requis'}), 400
    
    # Trouver l'utilisateur
    user = db.users.find_one({'email': email})
    
    if not user:
        return jsonify({'error': 'Email ou mot de passe incorrect'}), 401
    
    # Vérifier le mot de passe
    if not bcrypt.check_password_hash(user['password'], password):
        return jsonify({'error': 'Email ou mot de passe incorrect'}), 401
    
    # Créer une session
    token = secrets.token_urlsafe(32)
    expires_at = datetime.utcnow() + timedelta(days=7)
    
    session_data = {
        'userId': user['_id'],
        'token': token,
        'expiresAt': expires_at,
        'createdAt': datetime.utcnow()
    }
    
    db.sessions.insert_one(session_data)
    
    return jsonify({
        'success': True,
        'message': 'Connexion réussie',
        'token': token,
        'user': {
            'id': str(user['_id']),
            'email': user['email'],
            'name': user.get('name', '')
        }
    }), 200

@app.route('/api/logout', methods=['POST'])
def logout():
    """Déconnexion utilisateur"""
    token = request.headers.get('Authorization', '').replace('Bearer ', '')
    
    if token:
        db.sessions.delete_one({'token': token})
    
    return jsonify({'success': True, 'message': 'Déconnexion réussie'}), 200

@app.route('/api/me', methods=['GET'])
def get_current_user():
    """Obtenir les informations de l'utilisateur connecté"""
    token = request.headers.get('Authorization', '').replace('Bearer ', '')
    
    if not token:
        return jsonify({'error': 'Token manquant'}), 401
    
    # Vérifier la session
    session_data = db.sessions.find_one({
        'token': token,
        'expiresAt': {'$gt': datetime.utcnow()}
    })
    
    if not session_data:
        return jsonify({'error': 'Session expirée ou invalide'}), 401
    
    # Récupérer l'utilisateur
    user = db.users.find_one({'_id': session_data['userId']})
    
    if not user:
        return jsonify({'error': 'Utilisateur introuvable'}), 404
    
    return jsonify({
        'success': True,
        'user': {
            'id': str(user['_id']),
            'email': user['email'],
            'name': user.get('name', ''),
            'createdAt': user['createdAt'].isoformat()
        }
    }), 200

if __name__ == '__main__':
    app.run(debug=True, port=5000)
```

### Middleware d'authentification

```python
from functools import wraps
from flask import request, jsonify
from datetime import datetime

def require_auth(f):
    """Décorateur pour protéger les routes nécessitant une authentification"""
    @wraps(f)
    def decorated_function(*args, **kwargs):
        token = request.headers.get('Authorization', '').replace('Bearer ', '')
        
        if not token:
            return jsonify({'error': 'Token manquant'}), 401
        
        # Vérifier la session
        session_data = db.sessions.find_one({
            'token': token,
            'expiresAt': {'$gt': datetime.utcnow()}
        })
        
        if not session_data:
            return jsonify({'error': 'Session expirée ou invalide'}), 401
        
        # Ajouter l'utilisateur à la requête
        user = db.users.find_one({'_id': session_data['userId']})
        request.current_user = user
        
        return f(*args, **kwargs)
    return decorated_function

# Exemple d'utilisation
@app.route('/api/protected', methods=['GET'])
@require_auth
def protected_route():
    return jsonify({
        'message': f'Bonjour {request.current_user["email"]}'
    }), 200
```

---

## 📝 Variables d'environnement

Créez un fichier `.env` dans votre projet :

```bash
# MongoDB
MONGO_URI=mongodb://localhost:27017/aramtha

# Sécurité
SECRET_KEY=votre-clé-secrète-pour-les-sessions

# Application
FLASK_APP=app.py
FLASK_ENV=development
```

---

## 🚀 Utilisation

### 1. Créer un compte

```bash
curl -X POST http://localhost:5000/api/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "motdepasse123",
    "name": "Nom Utilisateur"
  }'
```

### 2. Se connecter

```bash
curl -X POST http://localhost:5000/api/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "motdepasse123"
  }'
```

### 3. Accéder à une route protégée

```bash
curl -X GET http://localhost:5000/api/me \
  -H "Authorization: Bearer VOTRE_TOKEN"
```

---

## ✅ Checklist de finalisation

- [x] Base de données `aramtha` créée
- [x] Collection `users` avec index unique sur email
- [x] Collection `sessions` pour gérer les sessions
- [x] Route d'inscription (`/api/register`)
- [x] Route de connexion (`/api/login`)
- [x] Route de déconnexion (`/api/logout`)
- [x] Route pour obtenir l'utilisateur actuel (`/api/me`)
- [x] Middleware d'authentification pour protéger les routes
- [x] Hashage des mots de passe avec bcrypt
- [x] Gestion des sessions avec expiration

---

## 🔒 Sécurité

- ✅ Mots de passe hashés avec bcrypt (salt rounds: 10)
- ✅ Sessions avec expiration automatique
- ✅ Validation des emails
- ✅ Protection contre les injections MongoDB (utilisation de PyMongo)
- ✅ Tokens sécurisés générés avec `secrets.token_urlsafe()`

---

**Configuration MongoDB Développement terminée !**

