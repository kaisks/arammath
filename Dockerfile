# Dockerfile pour AramMath
FROM python:3.9-slim

# Définir le répertoire de travail
WORKDIR /app

# Copier les fichiers de requirements
COPY requirements.txt .

# Installer les dépendances
RUN pip install --no-cache-dir -r requirements.txt

# Copier le code de l'application
COPY . .

# Exposer le port 80
EXPOSE 80

# Variables d'environnement
ENV FLASK_APP=app.py
ENV FLASK_ENV=production
ENV FLASK_RUN_HOST=0.0.0.0
ENV PORT=80

# Note: MONGO_URI et ANTHROPIC_API_KEY doivent être définis dans la task definition ECS
ENV MONGO_URI=${MONGO_URI:-mongodb://localhost:27017/arammath}

# Commande pour démarrer l'application
CMD ["python", "app.py"]
