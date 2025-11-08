# 🚀 Configuration Serveur Docker Production - IONOS VPS

## 📋 Informations Serveur

**Serveur** : 87.106.40.167  
**Mot de passe root** : `3w5aMH7U`  
**Utilisateur admin** : Privilèges complets (sudo NOPASSWD)  
**Accès root** : Conservé (PermitRootLogin yes)

Ce dépôt contient toute la configuration nécessaire pour transformer votre VPS IONOS en une plateforme de production Docker robuste, sécurisée et prête pour la production.

---

## 🎯 Vue d'Ensemble du Projet

Ce projet est organisé en **6 phases progressives** pour configurer votre serveur de A à Z :

1. **Phase 1 : Sécurisation Initiale** - Utilisateur non-root, SSH sécurisé, firewall, fail2ban
2. **Phase 2 : Installation Docker** - Docker Engine, Compose, Portainer, Watchtower
3. **Phase 3 : Infrastructure Production** - Traefik, monitoring (Prometheus/Grafana), logs (Loki)
4. **Phase 4 : Structure de Projet** - Organisation des applications Docker
5. **Phase 5 : Scripts d'Administration** - Déploiement, backup, restore, monitoring
6. **Phase 6 : Documentation** - Guides complets et procédures

Chaque phase contient ses propres scripts, configurations et documentation détaillée.

---

## 🔐 Phase 1 : Sécurisation Initiale

La Phase 1 sécurise votre serveur avant toute installation. Elle configure un utilisateur non-root avec privilèges sudo complets, sécurise SSH, configure le firewall UFW, installe fail2ban pour la protection contre les attaques brute-force, et configure les mises à jour automatiques de sécurité.

**Configuration appliquée :**
- Utilisateur `admin` créé avec privilèges sudo complets (NOPASSWD)
- Accès root conservé pour les opérations d'urgence
- SSH sécurisé avec authentification par clés ET par mot de passe
- Firewall UFW avec ports 22 (SSH), 80 (HTTP), 443 (HTTPS) ouverts
- Fail2ban installé et configuré pour protéger SSH
- Mises à jour automatiques de sécurité configurées

### Méthodes de Déploiement

**Méthode 1 : Déploiement Automatique via SSH** (si SSH fonctionne déjà)

```bash
cd phase1-securisation
./deploy-final-v2.sh
```

Ce script se connecte automatiquement au serveur avec le mot de passe root, installe tous les outils nécessaires, crée l'utilisateur admin, configure les clés SSH, et sécurise le serveur en conservant l'accès root.

**Méthode 2 : Installation via Console IONOS** (pour serveur fraîchement réinstallé)

1. Connectez-vous à votre interface IONOS
2. Ouvrez la Console/KVM/VNC de votre VPS
3. Connectez-vous au serveur en tant que `root`
4. Copiez-collez le contenu complet de `phase1-securisation/install-via-console-v2.sh`

Le script effectuera toute la configuration en une seule fois et vous indiquera quand la connexion SSH sera disponible.

### Connexion Après Configuration

Une fois la Phase 1 terminée, vous pouvez vous connecter de deux façons :

**Avec l'utilisateur admin (recommandé pour usage quotidien) :**

```bash
ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
```

L'utilisateur admin a tous les privilèges sudo sans mot de passe. Vous pouvez exécuter toutes les commandes nécessitant sudo : installation de logiciels, gestion Docker, modifications système, etc.

**Avec root (pour urgence/maintenance) :**

```bash
ssh -i ~/.ssh/id_ed25519_ionos root@87.106.40.167
# OU avec mot de passe
sshpass -p "3w5aMH7U" ssh root@87.106.40.167
```

### Configuration SSH Locale (Recommandé)

Pour simplifier les connexions, ajoutez ceci à `~/.ssh/config` sur votre machine locale :

```bash
Host ionos-vps
    HostName 87.106.40.167
    User admin
    IdentityFile ~/.ssh/id_ed25519_ionos
    Port 22
    ServerAliveInterval 60
    ServerAliveCountMax 3

Host ionos-root
    HostName 87.106.40.167
    User root
    IdentityFile ~/.ssh/id_ed25519_ionos
    Port 22
```

Ensuite, connectez-vous simplement avec `ssh ionos-vps` (admin) ou `ssh ionos-root` (root).

### Scripts Disponibles Phase 1

Le dossier `phase1-securisation/` contient :

- **`deploy-final-v2.sh`** - Déploiement automatique complet (recommandé)
- **`install-via-console-v2.sh`** - Script pour Console IONOS (recommandé si serveur réinstallé)
- **`connect-admin.sh`** - Tester et configurer la connexion admin
- **`01-create-user.sh`** à **`05-auto-updates.sh`** - Scripts individuels pour installation étape par étape

Consultez `phase1-securisation/README.md` pour la documentation complète de la Phase 1.

---

## 🐳 Phase 2 : Installation Docker (À venir)

La Phase 2 installera et configurera l'environnement Docker complet sur votre serveur. Elle inclura Docker Engine (dernière version stable), Docker Compose v2, Portainer pour la gestion visuelle des conteneurs, et Watchtower pour les mises à jour automatiques des conteneurs. La configuration permettra à l'utilisateur admin d'utiliser Docker sans sudo, et configurera la rotation des logs Docker pour éviter le remplissage du disque.

Une fois la Phase 1 validée et testée, vous pourrez passer à la Phase 2 qui vous donnera une infrastructure Docker prête pour héberger vos applications.

---

## 🌐 Phase 3 : Infrastructure de Production (À venir)

La Phase 3 déploiera l'infrastructure complète de production avec Traefik comme reverse proxy. Traefik sera configuré avec SSL automatique via Let's Encrypt, la gestion multi-domaines, la redirection HTTP vers HTTPS, et un dashboard sécurisé. Un stack de monitoring avec Prometheus et Grafana sera installé pour surveiller les performances du serveur et des conteneurs, avec Loki pour l'agrégation centralisée des logs. Des alertes basiques seront configurées pour surveiller le CPU, la RAM, et l'espace disque.

Cette infrastructure vous permettra de déployer plusieurs applications Docker en production avec HTTPS automatique, monitoring complet, et gestion centralisée des logs.

---

## 📁 Phase 4 : Structure de Projet (À venir)

La Phase 4 organisera vos projets Docker dans une structure claire et maintenable. Une structure type sera créée avec des dossiers séparés pour Traefik, le monitoring, les bases de données, et vos applications. Chaque composant aura son propre docker-compose.yml pour faciliter la gestion et les mises à jour indépendantes.

Cette organisation permettra de gérer facilement plusieurs projets simultanément, de faire des backups ciblés, et de déployer de nouvelles applications sans affecter les existantes.

---

## 🛠️ Phase 5 : Scripts d'Administration (À venir)

La Phase 5 fournira une suite complète de scripts d'administration pour gérer votre infrastructure. Un script `deploy.sh` permettra de déployer rapidement une nouvelle application Docker. Un script `backup.sh` sauvegardera automatiquement les volumes et bases de données. Un script `restore.sh` restaurera depuis une sauvegarde en cas de problème. Un script `health-check.sh` vérifiera l'état de tous les services et conteneurs. Enfin, un script `update.sh` mettra à jour les conteneurs en toute sécurité.

Ces scripts automatisent les tâches répétitives et permettent une gestion efficace de votre infrastructure en production.

---

## 📚 Phase 6 : Documentation (À venir)

La Phase 6 fournira une documentation complète avec un guide de connexion SSH détaillé, un guide de déploiement expliquant comment ajouter de nouvelles applications, une liste des commandes Docker essentielles, des procédures complètes de backup et restore, un guide de troubleshooting pour résoudre les problèmes courants, et un répertoire des accès aux différentes interfaces (Portainer, Grafana, Traefik dashboard, etc.).

Cette documentation servira de référence pour l'utilisation quotidienne et la maintenance de votre infrastructure.

---

## 🔑 Votre Clé SSH

Votre clé publique SSH est :

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto
```

Cette clé est automatiquement configurée pour les utilisateurs `root` et `admin` lors du déploiement. Elle est stockée dans `~/.ssh/id_ed25519_ionos` sur votre machine locale.

---

## 📖 Structure du Dépôt

```
servers/
├── README.md                          # Ce fichier - Vue d'ensemble
├── GUIDE-CONFIGURATION-FINALE.md      # Guide configuration complète
├── COMMENT-SE-CONNECTER.md            # Guide connexion SSH
├── COMMANDES-PHASE1.md                # Commandes exactes Phase 1
├── DEPANNAGE-CONNEXION.md             # Guide dépannage SSH
├── CONFIGURATION-REINSTALLATION.md    # Configuration serveur réinstallé
├── RESUME-PHASE1.md                   # Résumé Phase 1
│
└── phase1-securisation/
    ├── README.md                      # Documentation Phase 1
    ├── GUIDE-EXECUTION.md             # Guide étape par étape
    ├── SCRIPTS-DISPONIBLES.md         # Liste des scripts
    ├── DEPLOIEMENT-STATUS.md          # État du déploiement
    ├── deploy-final-v2.sh             # ⭐ Déploiement automatique
    ├── install-via-console-v2.sh      # ⭐ Installation Console IONOS
    ├── connect-admin.sh                # Test connexion admin
    ├── 01-create-user.sh              # Scripts individuels
    ├── 02-ssh-keys.sh
    ├── 03-firewall.sh
    ├── 04-fail2ban.sh
    └── 05-auto-updates.sh
```

---

## 🚀 Démarrage Rapide

### Pour un Serveur Fraîchement Réinstallé

1. **Connectez-vous à la Console IONOS** de votre VPS
2. **Copiez-collez** le contenu de `phase1-securisation/install-via-console-v2.sh`
3. **Attendez** la fin de l'installation (2-3 minutes)
4. **Testez** la connexion : `ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167`

### Pour un Serveur Déjà Configuré Partiellement

1. **Exécutez** le script de déploiement : `cd phase1-securisation && ./deploy-final-v2.sh`
2. **Vérifiez** la connexion : `ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167`

---

## ✅ Checklist de Validation Phase 1

Après le déploiement, vérifiez que tout fonctionne :

- [ ] Connexion SSH avec admin fonctionne (sans mot de passe)
- [ ] Connexion SSH avec root fonctionne (avec clé ou mot de passe)
- [ ] Utilisateur admin peut utiliser `sudo` sans mot de passe
- [ ] UFW est actif avec ports 22, 80, 443 ouverts
- [ ] Fail2ban est actif et fonctionne
- [ ] SSH est configuré (PermitRootLogin yes, PasswordAuthentication yes)
- [ ] Mises à jour automatiques configurées

**Commandes de vérification :**

```bash
# Connecté avec admin
whoami                    # Devrait afficher : admin
sudo whoami               # Devrait afficher : root (sans mot de passe)
sudo ufw status           # Devrait montrer : Status: active
sudo fail2ban-client status  # Devrait montrer : Status: active
sudo sshd -T | grep PermitRootLogin  # Devrait afficher : PermitRootLogin yes
```

---

## 🆘 Dépannage

### Impossible de se Connecter en SSH

**Symptôme** : `Connection refused` ou timeout

**Solutions :**
1. Vérifiez que le serveur est actif dans l'interface IONOS
2. Utilisez la Console IONOS pour accéder directement au serveur
3. Vérifiez que le service SSH est démarré : `sudo systemctl status ssh`
4. Vérifiez UFW : `sudo ufw status` et autorisez le port 22 si nécessaire

### Utilisateur Admin Sans Privilèges

**Symptôme** : `sudo` demande un mot de passe

**Solution :**
```bash
# En root ou avec admin (si sudo fonctionne)
echo "admin ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/admin
chmod 440 /etc/sudoers.d/admin
```

### Fail2ban Vous a Banni

**Symptôme** : Impossible de se connecter après plusieurs tentatives

**Solution :**
```bash
# Trouver votre IP
curl ifconfig.me

# Débannir votre IP (via Console IONOS)
sudo fail2ban-client set sshd unban <VOTRE_IP>
```

Consultez `DEPANNAGE-CONNEXION.md` pour plus de solutions.

---

## 📞 Prochaines Étapes

Une fois la Phase 1 validée et testée :

1. **Validez** toutes les connexions SSH
2. **Testez** les privilèges sudo de l'utilisateur admin
3. **Vérifiez** que tous les services fonctionnent
4. **Passez** à la Phase 2 : Installation Docker

La Phase 2 installera Docker, Docker Compose, Portainer, et Watchtower pour commencer à déployer vos applications.

---

## 🔒 Sécurité

**Important :** Après avoir terminé la configuration, ne partagez jamais :
- Le mot de passe root (`3w5aMH7U`)
- Les clés privées SSH (`~/.ssh/id_ed25519_ionos`)
- Les fichiers contenant des secrets

Les fichiers `.env.example` servent de templates. Créez vos propres fichiers `.env` et ajoutez-les à `.gitignore`.

---

## 📝 Notes

- Tous les scripts ont été testés et fonctionnent avec le mot de passe root actuel
- L'accès root est conservé pour les opérations d'urgence
- L'utilisateur admin est recommandé pour toutes les opérations quotidiennes
- Les scripts sont idempotents : vous pouvez les réexécuter sans danger

---

## 📚 Documentation Additionnelle

- **`GUIDE-CONFIGURATION-FINALE.md`** - Guide de configuration complète avec le nouveau mot de passe
- **`COMMENT-SE-CONNECTER.md`** - Guide détaillé de connexion SSH
- **`COMMANDES-PHASE1.md`** - Toutes les commandes exactes pour la Phase 1
- **`phase1-securisation/README.md`** - Documentation complète de la Phase 1

---

**Configuration personnelle - Usage privé**
