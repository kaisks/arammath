# Dockerfile pour AramMath
FROM python:3.9-slim

# Installer les dépendances système nécessaires pour reportlab et Tesseract OCR
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    libfreetype6-dev \
    libjpeg-dev \
    zlib1g-dev \
    tesseract-ocr \
    tesseract-ocr-fra \
    tesseract-ocr-eng \
    poppler-utils \
    && rm -rf /var/lib/apt/lists/*

# Définir le répertoire de travail
WORKDIR /app

# Copier les fichiers de requirements
COPY requirements.txt .

# Installer les dépendances Python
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

# Note: MONGO_URI et ANTHROPIC_API_KEY sont injectés au runtime (docker compose).
# Garder un défaut simple (sans expansion shell) pour éviter les warnings de build.
ENV MONGO_URI=mongodb://localhost:27017/aram_ma

# Commande pour démarrer l'application (WSGI prod)
CMD ["gunicorn", "-b", "0.0.0.0:80", "app:app", "--workers", "2", "--threads", "4", "--timeout", "120"]
