# Configuration du Chatbot Aram avec Claude

## Installation des dépendances

Le chatbot utilise l'API Claude d'Anthropic. Pour installer les dépendances :

```bash
pip3 install anthropic==0.18.1
```

Ou si vous utilisez un environnement virtuel :

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt
```

## Configuration de la clé API

L'application est maintenant configurée pour charger la clé API depuis un fichier `.env`.

### Méthode 1 : Fichier .env (Recommandé) ✅

1. **Obtenez votre clé API** sur [https://console.anthropic.com/](https://console.anthropic.com/)

2. **Éditez le fichier `.env`** à la racine du projet et ajoutez votre clé :
   ```bash
   nano .env
   ```
   
   Ou utilisez cette commande :
   ```bash
   echo 'ANTHROPIC_API_KEY="votre-clé-api-ici"' > .env
   ```
   
   Le fichier `.env` doit contenir :
   ```
   ANTHROPIC_API_KEY=votre-clé-api-ici
   ```

3. **Redémarrez l'application** pour que les changements prennent effet.

### Méthode 2 : Variable d'environnement système

**Sur macOS/Linux :**
```bash
export ANTHROPIC_API_KEY="votre-clé-api-ici"
```

**Pour que la variable persiste, ajoutez-la à votre fichier `~/.zshrc` ou `~/.bashrc` :**
```bash
echo 'export ANTHROPIC_API_KEY="votre-clé-api-ici"' >> ~/.zshrc
source ~/.zshrc
```

### Vérification

Pour vérifier que la clé est bien configurée :
```bash
python3 -c "from dotenv import load_dotenv; import os; load_dotenv(); print('Clé configurée:', 'Oui' if os.getenv('ANTHROPIC_API_KEY') else 'Non')"
```

## Lancer l'application

```bash
python3 app.py
```

Puis accédez à : http://localhost:5000/chat

## Fonctionnalités

Le chatbot Aram :
- ✅ Répond aux questions des enfants de manière amicale et encourageante
- ✅ Aide avec les méthodes d'addition (complément à 10, double, etc.)
- ✅ Aide avec le français (poèmes, vocabulaire, grammaire)
- ✅ Utilise un langage simple et adapté aux enfants
- ✅ Maintient l'historique de conversation
- ✅ Interface moderne et intuitive
- ✅ **Widget flottant disponible sur toutes les pages**
- ✅ Page dédiée au chat complète

## Notes

- Le chatbot utilise le modèle Claude 3.5 Sonnet
- L'historique est limité aux 10 derniers messages pour optimiser les coûts
- Le prompt système est optimisé pour aider les enfants de 6 à 10 ans

