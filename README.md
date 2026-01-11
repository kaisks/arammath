# 🚀 AramMath - Plateforme Éducative Interactive

**AramMath** est une application web moderne d'apprentissage des mathématiques pour les enfants, avec un système de gestion pour les parents et un chatbot intelligent basé sur Claude AI.

## ✨ Fonctionnalités

### 👨‍👩‍👦 Pour les Parents
- **Authentification sécurisée** : Inscription et connexion avec mot de passe hashé
- **Dashboard moderne** : Vue d'ensemble avec statistiques
- **Gestion des enfants** : Création et suivi des profils enfants
- **Gestion des sessions** : Planification de sessions d'apprentissage personnalisées
- **Chat avec Aram** : Assistant IA pour aider les enfants en temps réel

### 👶 Pour les Enfants
- **Méthodes d'addition** : 6 techniques pédagogiques (Complément à 10, Double, Décomposition, etc.)
- **Leçons de français** : 5 leçons interactives (Poème, Verbe, Présent, Imparfait, Pluriel)
- **Exercices ludiques** : Jeux interactifs avec système de score
- **Chatbot intelligent** : Aram disponible 24/7 pour aider et expliquer

### 🤖 Chatbot Aram
- **Assistance en temps réel** : Réponses adaptées aux enfants
- **Widget flottant** : Disponible sur toutes les pages
- **Page dédiée** : Interface complète avec historique
- **Basé sur Claude AI** : Technologie Anthropic Claude

## 📋 Prérequis

- **Python** 3.10 ou supérieur
- **MongoDB** 6.0+ (local ou Atlas)
- **Clé API Anthropic** (pour le chatbot)
- **Git** (pour cloner le projet)

## 🚀 Installation

### 1. Cloner le repository
```bash
git clone https://github.com/KAISGIP/arammath.git
cd arammath
```

### 2. Créer un environnement virtuel
```bash
python3 -m venv .venv
source .venv/bin/activate  # Sur macOS/Linux
# ou
.venv\Scripts\activate  # Sur Windows
```

### 3. Installer les dépendances
```bash
pip install -r requirements.txt
```

### 4. Installer MongoDB

**Sur macOS :**
```bash
brew tap mongodb/brew
brew install mongodb-community@7.0
brew services start mongodb-community@7.0
```

**Sur Linux :**
```bash
# Voir SETUP_MONGODB.md pour les instructions complètes
```

**Ou utiliser MongoDB Atlas** (cloud, gratuit) :
1. Créer un compte sur https://www.mongodb.com/cloud/atlas
2. Créer un cluster gratuit M0
3. Obtenir l'URI de connexion

### 5. Configuration

Créer un fichier `.env` à la racine :
```bash
MONGO_URI=mongodb://localhost:27017/aram_ma
# Ou pour MongoDB Atlas :
# MONGO_URI=mongodb+srv://username:password@cluster.mongodb.net/aram_ma?retryWrites=true&w=majority

ANTHROPIC_API_KEY=votre-clé-api-anthropic

# (Optionnel) SSO / OAuth (Google)
# IMPORTANT: ajoutez aussi le Redirect URI correspondant dans Google Cloud Console.
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
```

### 🔐 SSO (Google) – Redirect URI à configurer

En développement local (port 80 dans ce projet), ajoutez ces URLs chez le provider:

- Google:
  - `http://127.0.0.1/auth/google/callback`

Si vous utilisez `http://localhost` au lieu de `127.0.0.1`, gardez la même base partout (app + provider).

### 6. Lancer l'application
```bash
python3 app.py
```

L'application sera accessible sur **http://localhost** (port 80)

## 🎯 Utilisation

### Première connexion (Parent)

1. **S'inscrire** : Aller sur http://localhost/register
   - Remplir : Nom, Prénom, Email, Mot de passe, Téléphone
   - Cliquer sur "Créer mon compte"

2. **Se connecter** : Aller sur http://localhost/login
   - Entrer Email et Mot de passe
   - Être redirigé vers le Dashboard

### Dashboard Parent

**Fonctionnalités disponibles :**
- Voir les statistiques (enfants, sessions, progression)
- Ajouter un enfant
- Créer une session d'apprentissage
- Voir les sessions récentes
- Chat avec Aram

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
4. Optionnel : Sélectionner une leçon existante
5. Enregistrer

## 📚 Contenu Pédagogique

### Mathématiques
- **Complément à 10** : Technique pour compléter à 10
- **Double** : Multiplier par 2
- **Décomposition** : Décomposer les nombres
- **Double supérieur** : Méthode avancée
- **Addition à la dizaine** : Compléter les dizaines
- **Méthode des doubles** : Pour les grands nombres

### Français
- **Leçon 5** : Poème de rentrée (CP)
- **Leçon 8** : Le verbe (Tous niveaux)
- **Leçon 9** : Le présent (CE1)
- **Leçon 11** : L'imparfait (CE2)
- **Leçon 25** : Le pluriel (CE1)

## 🗄️ Structure de la Base de Données

### Collections MongoDB

**parents** : Comptes parents
```json
{
  "nom": "Dupont",
  "prenom": "Marie",
  "email": "marie@example.com",
  "password_hash": "...",
  "telephone": "...",
  "date_creation": "...",
  "active": true
}
```

**enfants** : Profils enfants
```json
{
  "parent_id": "...",
  "nom": "Lucas",
  "prenom": "Dupont",
  "age": 7,
  "niveau": "CE1",
  "avatar": "...",
  "date_creation": "...",
  "active": true
}
```

**sessions** : Sessions d'apprentissage
```json
{
  "enfant_id": "...",
  "parent_id": "...",
  "titre": "Session mathématiques",
  "description": "...",
  "matiere": "Math",
  "nombre_exercices": 10,
  "statut": "planifiee",
  "valide_par_parent": false
}
```

**lecons** : Contenu pédagogique
```json
{
  "numero": 5,
  "titre": "Poème de rentrée",
  "matiere": "Français",
  "niveau": "CP",
  "description": "...",
  "contenu": "...",
  "exercices": [...]
}
```

## 🔧 Développement

### Structure du projet
```
aram_ma/
├── app.py                 # Application Flask principale
├── models.py              # Modèles MongoDB
├── requirements.txt       # Dépendances Python
├── Dockerfile            # Configuration Docker
├── .env                  # Variables d'environnement
├── static/               # Fichiers statiques (CSS, JS)
│   ├── css/
│   └── js/
├── templates/            # Templates HTML
└── scripts/              # Scripts de déploiement
    ├── aws-deploy.sh
    ├── aws-cleanup.sh
    └── deploy-port80.sh
```

### Technologies utilisées
- **Backend** : Flask 2.3.3
- **Base de données** : MongoDB (PyMongo)
- **Authentification** : Bcrypt, Flask Sessions
- **AI Chatbot** : Anthropic Claude API
- **Frontend** : HTML5, CSS3, JavaScript

## ☁️ Déploiement AWS

### Prérequis
- AWS CLI configuré
- Docker installé
- Permissions AWS (ECR, ECS, EC2, CloudWatch)

### Déployer
```bash
./aws-deploy.sh
```

### Nettoyer les ressources
```bash
./aws-cleanup.sh
```

### Déploiement avec ALB (port 80)
```bash
./deploy-port80.sh
```

**Note** : Pour un déploiement AWS fonctionnel, vous aurez besoin de :
- MongoDB Atlas (recommandé) ou un NAT Gateway
- VPC avec subnets dans 2 zones de disponibilité

## 🔐 Sécurité

- Mots de passe hashés avec Bcrypt
- Sessions Flask sécurisées
- Protection des routes avec `@login_required`
- Validation des données d'entrée
- Conversion ObjectId pour JSON sécurisée

## 📊 API Endpoints

### Public
- `GET /` : Page d'accueil
- `GET /login` : Page de connexion
- `GET /register` : Page d'inscription
- `GET /chat` : Page de chat avec Aram
- `GET /api/lecons` : Liste des leçons
- `GET /api/lecons/<numero>` : Détails d'une leçon
- `POST /api/chat` : Envoyer un message au chatbot

### Protégé (requiert authentification)
- `GET /dashboard/parent` : Dashboard parent
- `GET /enfants/create` : Formulaire création enfant
- `POST /enfants/create` : Créer un enfant
- `GET /sessions/create` : Formulaire création session
- `POST /sessions/create` : Créer une session

## 🤝 Contribution

1. Fork le projet
2. Créer une branche (`git checkout -b feature/AmazingFeature`)
3. Commit les changements (`git commit -m 'Add AmazingFeature'`)
4. Push vers la branche (`git push origin feature/AmazingFeature`)
5. Ouvrir une Pull Request

## 📝 Licence

Ce projet est sous licence MIT.

## 👨‍💻 Auteur

**KAISGIP**
- GitHub: [@KAISGIP](https://github.com/KAISGIP)

## 🆘 Support

Pour toute question ou problème :
1. Vérifier la documentation dans les fichiers `.md`
2. Consulter les logs de l'application
3. Vérifier la configuration MongoDB et les variables d'environnement

## 🎉 Remerciements

- Anthropic pour l'API Claude
- MongoDB pour la base de données
- La communauté Flask

---

**Aram dit : "Bienvenue sur AramMath ! Je suis là pour t'aider à apprendre les mathématiques en t'amusant ! 🚀🤖"**

