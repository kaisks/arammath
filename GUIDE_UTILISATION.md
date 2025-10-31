# Guide d'utilisation AramMath

## 🚀 Démarrage rapide

### 1. Prérequis
- Python 3.10+
- MongoDB installé et lancé
- Variables d'environnement configurées

### 2. Installation
```bash
# Activer l'environnement virtuel
source .venv/bin/activate

# Installer les dépendances
pip install -r requirements.txt

# Démarrer MongoDB (si pas déjà lancé)
brew services start mongodb-community@7.0
```

### 3. Configuration
Fichier `.env` :
```
MONGO_URI=mongodb://localhost:27017/arammath
ANTHROPIC_API_KEY=votre-clé-api-anthropic
```

### 4. Lancement
```bash
python3 app.py
```

L'application sera accessible sur http://localhost:5000

## 👨‍👩‍👦 Utilisation Parent

### Première connexion

1. **S'inscrire**
   - Aller sur http://localhost:5000/register
   - Remplir : Nom, Prénom, Email, Mot de passe, Téléphone
   - Cliquer sur "Créer mon compte"

2. **Se connecter**
   - Aller sur http://localhost:5000/login
   - Entrer Email et Mot de passe
   - Être redirigé vers le Dashboard

### Dashboard Parent

**Statistiques affichées :**
- Nombre d'enfants inscrits
- Nombre de sessions créées
- Nombre de sessions terminées
- Progression moyenne

**Actions disponibles :**
- Ajouter un enfant
- Créer une session
- Chat avec Aram
- Voir les sessions récentes

### Créer un enfant

1. Cliquer sur "Ajouter un enfant"
2. Remplir :
   - Nom et Prénom
   - Âge (5-12 ans)
   - Niveau (CP, CE1, CE2, CM1, CM2)
   - Avatar
3. Enregistrer

### Créer une session

1. Cliquer sur "Créer une session"
2. Sélectionner l'enfant
3. Définir :
   - Titre de la session
   - Description
   - Matière (Math, Français, Anglais)
   - Nombre d'exercices (1-20)
   - Niveau de difficulté
4. **Optionnel** : Sélectionner une leçon existante
5. Enregistrer

### Leçons disponibles

**Français :**
- Leçon 5 : Poème de rentrée (CP)
- Leçon 8 : Le verbe (Tous niveaux)
- Leçon 9 : Le présent (CE1)
- Leçon 11 : L'imparfait (CE2)
- Leçon 25 : Le pluriel (CE1)

## 🤖 Chat avec Aram

### Page dédiée
- Aller sur http://localhost:5000/chat
- Interface complète avec historique

### Widget flottant
- Disponent sur toutes les pages
- Bouton rond en bas à droite
- Cliquer pour ouvrir le chat
- Bouton X pour fermer

### Utilisation
- Écrire votre question
- Appuyer sur Entrée ou cliquer sur l'icône envoyer
- Aram répond en temps réel
- Langage adapté aux enfants

## 📚 Méthodes d'apprentissage

### Mathématiques
- **Complément à 10** : Technique pour compléter à 10
- **Double** : Multiplier par 2
- **Décomposition** : Décomposer les nombres
- **Double supérieur** : Méthode avancée
- **Addition à la dizaine** : Compléter les dizaines
- **Méthode des doubles** : Pour les grands nombres

### Français
- **Poème de rentrée** : Récitation
- **Le verbe** : Identifier les verbes
- **Le présent** : Conjugaison au présent
- **L'imparfait** : Conjugaison à l'imparfait
- **Le pluriel** : Formation du pluriel

## 🎮 Jeux interactifs

### Jeux mathématiques
- Exercices d'addition aléatoires
- Système de score
- Encouragements d'Aram

### Jeux français
- Exercices de conjugaison
- Trouver le verbe
- Formation du pluriel
- Jeu chrono poème

## 📊 Suivi de progression

Le parent peut :
- Voir les statistiques de chaque enfant
- Suivre le nombre de sessions
- Consulter les scores
- Valider les sessions terminées

## 🔧 Administration

### Base de données MongoDB

**Collections disponibles :**
- `parents` : Comptes parents
- `enfants` : Profils enfants
- `sessions` : Sessions d'apprentissage
- `lecons` : Contenu pédagogique

**Accéder à MongoDB :**
```bash
mongosh
use arammath
db.parents.find()
```

### API REST

**Endpoints disponibles :**
- `GET /api/lecons` : Liste toutes les leçons
- `GET /api/lecons/<numero>` : Détails d'une leçon
- `POST /api/chat` : Envoyer un message au chatbot
- `GET /api/methode/<id>` : Obtenir une méthode math

## 🐛 Résolution de problèmes

### MongoDB ne démarre pas
```bash
brew services restart mongodb-community@7.0
```

### Erreur de connexion
```bash
mongosh
# Vérifier que MongoDB répond
```

### Module manquant
```bash
pip install -r requirements.txt
```

### Réinitialiser la base
```bash
mongosh
use arammath
db.dropDatabase()
```

## 📝 Notes importantes

- Le chatbot nécessite une clé API Anthropic
- Les leçons sont stockées en MongoDB
- L'historique de chat n'est pas persisté
- Les sessions peuvent être planifiées pour validation future
- Le système supporte plusieurs enfants par parent

## 🎯 Prochaines évolutions

- Interface enfant interactive
- Exercices dynamiques
- Graphiques de progression
- Export de rapports
- Notifications email

