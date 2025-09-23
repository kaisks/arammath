# 🔐 Configuration SSL pour AramMath

## Vue d'ensemble

AramMath utilise maintenant HTTPS avec un certificat SSL pour sécuriser les communications entre le navigateur et l'application.

## Configuration SSL

### Certificats Auto-signés (Développement)

Pour le développement local, des certificats auto-signés sont générés automatiquement :

```bash
# Générer les certificats SSL
./generate-ssl.sh
```

**Fichiers générés :**
- `ssl/cert.pem` - Certificat public
- `ssl/key.pem` - Clé privée

### Configuration Nginx

Le fichier `nginx.conf` est configuré pour :

1. **Redirection HTTP → HTTPS** : Toutes les requêtes HTTP sont automatiquement redirigées vers HTTPS
2. **Support HTTPS** : Écoute sur le port 443 avec SSL
3. **Sécurité renforcée** : Headers de sécurité et configuration SSL optimisée

```nginx
# Redirection HTTP vers HTTPS
server {
    listen 80;
    return 301 https://$host$request_uri;
}

# Serveur HTTPS
server {
    listen 443 ssl http2;
    ssl_certificate /etc/nginx/ssl/cert.pem;
    ssl_certificate_key /etc/nginx/ssl/key.pem;
    # ... configuration SSL sécurisée
}
```

## Test Local

### 1. Générer les certificats
```bash
./generate-ssl.sh
```

### 2. Démarrer avec SSL
```bash
./test-ssl-local.sh
```

### 3. Accéder à l'application
- **HTTP** : http://localhost (redirige vers HTTPS)
- **HTTPS** : https://localhost

⚠️ **Avertissement de sécurité** : Le navigateur affichera un avertissement car le certificat est auto-signé. Cliquez sur "Avancé" puis "Continuer vers localhost".

## Déploiement AWS avec SSL

### 1. Déploiement automatique
```bash
./aws-deploy-ssl.sh
```

### 2. Configuration ECS
- **Ports exposés** : 80 (HTTP), 443 (HTTPS)
- **Certificats** : Inclus dans l'image Docker Nginx
- **Redirection** : HTTP → HTTPS automatique

### 3. Accès à l'application
- **HTTPS** : https://IP_PUBLIQUE
- **HTTP** : http://IP_PUBLIQUE (redirige vers HTTPS)

## Sécurité

### Headers de Sécurité
- `Strict-Transport-Security` : Force HTTPS
- `X-Frame-Options` : Protection contre le clickjacking
- `X-Content-Type-Options` : Protection MIME sniffing
- `X-XSS-Protection` : Protection XSS
- `Referrer-Policy` : Contrôle des référents

### Configuration SSL
- **Protocoles** : TLSv1.2, TLSv1.3
- **Chiffrements** : ECDHE-RSA avec AES-GCM
- **Session cache** : Optimisation des performances
- **Perfect Forward Secrecy** : Sécurité des clés

## Production

### Certificats Signés par une CA

Pour la production, remplacez les certificats auto-signés par des certificats signés par une autorité de certification :

1. **Let's Encrypt** (gratuit)
2. **Certificats commerciaux** (DigiCert, Sectigo, etc.)

### Configuration Let's Encrypt

```bash
# Installer Certbot
sudo apt-get install certbot

# Générer un certificat
sudo certbot certonly --standalone -d votre-domaine.com

# Copier les certificats
sudo cp /etc/letsencrypt/live/votre-domaine.com/fullchain.pem ssl/cert.pem
sudo cp /etc/letsencrypt/live/votre-domaine.com/privkey.pem ssl/key.pem
```

## Dépannage

### Erreur "Certificat non valide"
- **Cause** : Certificat auto-signé ou expiré
- **Solution** : Accepter l'avertissement ou utiliser un certificat signé

### Erreur "Connexion refusée"
- **Cause** : Port 443 non ouvert
- **Solution** : Vérifier les règles de sécurité AWS

### Erreur "Certificat auto-signé"
- **Cause** : Certificat de développement
- **Solution** : Normal en développement, utiliser un certificat signé en production

## Monitoring SSL

### Vérification du certificat
```bash
# Vérifier le certificat
openssl x509 -in ssl/cert.pem -text -noout

# Tester la connexion SSL
openssl s_client -connect localhost:443
```

### Logs Nginx
```bash
# Voir les logs SSL
docker-compose -f docker-compose.nginx.yml logs nginx
```

## Avantages SSL

✅ **Sécurité** : Chiffrement des données en transit
✅ **Confiance** : Indicateur de sécurité dans le navigateur
✅ **SEO** : Meilleur référencement Google
✅ **Performance** : HTTP/2 support
✅ **Conformité** : Standards de sécurité modernes

---

**Aram dit : "Maintenant AramMath est sécurisé avec HTTPS ! Les données de mes élèves sont protégées ! 🔐✨"**
