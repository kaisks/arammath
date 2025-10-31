# AramMath - Système CRUD avec MongoDB

## 🎯 Architecture complète

### Collections MongoDB
- **parents** : Gestion des comptes parents
- **enfants** : Profils des enfants
- **sessions** : Sessions d'apprentissage planifiées
- **contenus_session** : Détails des exercices dans chaque session

## 🚀 Installation et démarrage

### 1. Installer les dépendances
```bash
python3 -m pip install --user -r requirements.txt
```

### 2. Installer MongoDB
Voir `SETUP_MONGODB.md` pour les instructions détaillées.

**Option rapide (macOS) :**
```bash
brew install mongodb-community@7.0
brew services start mongodb-community@7.0
```

### 3. Configurer l'environnement
Mettre à jour le fichier `.env` :
```bash
MONGO_URI=mongodb://localhost:27017/arammath
ANTHROPIC_API_KEY=votre-clé-api
```

### 4. Démarrer l'application
```bash
python3 app.py
```

Accédez à : http://localhost:5000

## 📋 Fonctionnalités

### ✅ Implémenté

1. **Authentification parent**
   - `/login` - Connexion
   - `/register` - Inscription
   - `/logout` - Déconnexion
   - Sessions Flask pour la gestion des connexions

2. **Dashboard Parent** (`/dashboard/parent`)
   - Vue d'ensemble des enfants
   - Statistiques (nombre d'enfants, sessions, progression)
   - Actions rapides
   - Liste des sessions récentes

3. **Gestion des Enfants**
   - `/enfants/create` - Créer un profil d'enfant
   - Champs : nom, prénom, âge, niveau, avatar

4. **Gestion des Sessions**
   - `/sessions/create` - Créer une session
   - Champs : enfant, titre, description, matière, nombre d'exercices, niveau

5. **Chatbot intégré**
   - Interface chat disponible sur toutes les pages
   - Widget flottant
   - Page dédiée `/chat`

### 🔄 À développer

1. **Interface enfant**
   - Page dédiée pour chaque enfant
   - Sessions à faire
   - Exercices interactifs
   - Progression en temps réel

2. **Gestion avancée des sessions**
   - Modifier une session
   - Supprimer une session
   - Suivre la progression
   - Valider la session

3. **Exercices interactifs**
   - Génération automatique d'exercices
   - Correction en temps réel
   - Feedback adapté

4. **Rapports et statistiques**
   - Graphiques de progression
   - Rapports par matière
   - Historique complet

## 🎨 Interface utilisateur

### Pages publiques
- **Accueil** : Présentation d'Aram
- **Méthodes** : Différentes méthodes d'apprentissage
- **Jeux** : Exercices ludiques
- **Chatbot** : Aide en temps réel

### Pages parent (authentifiées)
- **Dashboard** : Vue d'ensemble
- **Mes enfants** : Liste et gestion des enfants
- **Sessions** : Création et suivi des sessions
- **Chat** : Communication avec Aram

### Navigation adaptative
- Si **non connecté** : Menu public + boutons Connexion/Inscription
- Si **connecté** : Menu parent + Dashboard + Déconnexion

## 🗄️ Structure des données

### Parent
```json
{
  "nom": "Dupont",
  "prenom": "Marie",
  "email": "marie@example.com",
  "password_hash": "bcrypt_hash",
  "telephone": "0612345678",
  "date_creation": "2024-10-31T...",
  "active": true
}
```

### Enfant
```json
{
  "parent_id": "ObjectId",
  "nom": "Martin",
  "prenom": "Lucas",
  "age": 8,
  "niveau": "CE1",
  "avatar": "robot",
  "date_creation": "2024-10-31T...",
  "active": true
}
```

### Session
```json
{
  "enfant_id": "ObjectId",
  "parent_id": "ObjectId",
  "titre": "Additions niveau CE1",
  "description": "Session de révision",
  "matiere": "Math",
  "contenu_exercices": "{...}",
  "nombre_exercices": 5,
  "statut": "planifiee",
  "score": 0,
  "score_max": 0,
  "valide_par_parent": false
}
```

## 🔐 Sécurité

- ✅ Mots de passe hashés avec bcrypt
- ✅ Sessions Flask pour l'authentification
- ✅ Protection des routes avec décorateur `@login_required`
- ✅ Validation des données d'entrée

## 📝 Prochaines étapes

1. Ajouter la validation des sessions par le parent
2. Créer l'interface enfant interactive
3. Implémenter les exercices dynamiques
4. Ajouter les graphiques de progression
5. Optimiser les requêtes MongoDB
6. Ajouter les tests unitaires

## 🐛 Dépannage

### MongoDB ne démarre pas
```bash
brew services restart mongodb-community@7.0
mongod --config /opt/homebrew/etc/mongod.conf
```

### Erreur de connexion
Vérifiez que MongoDB est actif :
```bash
mongosh
```

### Réinitialiser la base de données
```bash
mongosh
use arammath
db.dropDatabase()
```

## 📞 Support

Pour toute question :
- Consultez `SETUP_MONGODB.md` pour MongoDB
- Consultez `CHAT_SETUP.md` pour le chatbot
- Vérifiez les logs Flask dans la console

