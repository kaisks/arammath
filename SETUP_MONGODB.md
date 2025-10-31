# Configuration MongoDB pour AramMath

## Installation MongoDB

### Sur macOS avec Homebrew
```bash
brew tap mongodb/brew
brew install mongodb-community@7.0
```

### Démarrer MongoDB
```bash
brew services start mongodb-community@7.0
```

### Vérifier que MongoDB fonctionne
```bash
mongosh
```

Vous devriez voir :
```
Current Mongosh Log ID: ...
Connecting to: mongodb://127.0.0.1:27017/?directConnection=true&serverSelectionTimeoutMS=2000
Using MongoDB: ...
```

## Configuration de l'application

Mettez à jour votre fichier `.env` :

```bash
MONGO_URI=mongodb://localhost:27017/arammath
```

## Structure de la base de données

### Collections

1. **parents** - Données des parents
   - nom, prenom, email
   - password_hash (bcrypt)
   - telephone
   - date_creation, active

2. **enfants** - Données des enfants
   - parent_id (référence vers parents)
   - nom, prenom, age
   - niveau (CP, CE1, CE2, CM1, CM2)
   - avatar
   - date_creation, active

3. **sessions** - Sessions d'apprentissage
   - enfant_id, parent_id
   - titre, description, matiere
   - contenu_exercices (JSON)
   - nombre_exercices
   - statut (planifiee, en_cours, terminee)
   - score, score_max
   - notes_parent, valide_par_parent

4. **contenus_session** - Contenu détaillé des sessions
   - session_id
   - type_contenu, ordre
   - titre, description
   - donnees (JSON)
   - complete, score

## Tests

Pour tester la connexion :

```python
from app import db
print(db.list_collection_names())
```

## Alternatives

### MongoDB Atlas (Cloud - Gratuit)
Si vous ne voulez pas installer MongoDB localement :
1. Créez un compte sur https://www.mongodb.com/cloud/atlas/register
2. Créez un cluster gratuit
3. Obtenez votre URI de connexion
4. Ajoutez-la dans `.env` :

```bash
MONGO_URI=mongodb+srv://username:password@cluster.mongodb.net/arammath?retryWrites=true&w=majority
```

### Docker
Si vous avez Docker :
```bash
docker run -d -p 27017:27017 --name mongodb mongo:latest
```

## Utilisation

L'application créera automatiquement les collections à la première utilisation.

Pour réinitialiser la base :
```bash
mongosh
use arammath
db.dropDatabase()
```

