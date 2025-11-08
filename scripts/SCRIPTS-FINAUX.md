# 📋 Scripts Disponibles - Liste Finale

## ✅ Scripts Principaux (À Utiliser)

### Phase 1 : Sécurisation

**`phase1-securisation/deploy-final-v2.sh`** ⭐ RECOMMANDÉ
- Déploiement automatique complet Phase 1
- Via SSH depuis votre Mac

**`phase1-securisation/install-via-console-v2.sh`** ⭐ RECOMMANDÉ
- Installation complète via Console IONOS
- Pour serveur réinstallé ou SSH bloqué

**Scripts Utilitaires :**
- `debloquer-port22.sh` - Débloquer le port 22 SSH
- `diagnostic-et-fix-ssh.sh` - Diagnostic et correction SSH
- `connect-admin.sh` - Tester connexion admin

**Scripts Individuels (pour installation étape par étape) :**
- `01-create-user.sh` - Créer utilisateur admin
- `02-ssh-keys.sh` - Configurer SSH
- `03-firewall.sh` - Configurer UFW
- `04-fail2ban.sh` - Installer fail2ban
- `05-auto-updates.sh` - Configurer mises à jour

### Phase 2 : Docker

**`phase2-docker/install-docker-admin-complete.sh`** ⭐ RECOMMANDÉ
- Installation Docker complète avec admin
- Pour Console IONOS

**`phase2-docker/deploy-docker-with-admin.sh`**
- Déploiement automatique Docker via SSH
- Utilise l'utilisateur admin

**`phase2-docker/install-docker.sh`**
- Installation Docker uniquement
- Script de base

**`phase2-docker/docker-compose.test.yml`**
- Configuration conteneurs de test
- Nginx + Apache

### Utilitaires Racine

**`reset-complet.sh`** 🔄
- Réinitialisation complète du serveur
- Repartir à zéro

---

## 🗑️ Scripts Supprimés (Obsolètes)

Les scripts suivants ont été supprimés car redondants :

- ❌ `deploy-final-v3.sh` → Remplacé par `deploy-final-v2.sh`
- ❌ `install-docker-test-complete.sh` → Remplacé par `install-docker-admin-complete.sh`
- ❌ `deploy-docker-test.sh` → Remplacé par `deploy-docker-with-admin.sh`
- ❌ `deploy-docker-complete.sh` → Remplacé par `install-docker-admin-complete.sh`
- ❌ `deploy-docker-standard-ports.sh` → Redondant
- ❌ `deploy-arammath.sh` → Projet spécifique non utilisé
- ❌ `debloquer-ports-docker.sh` → Redondant
- ❌ `corriger-host-key-changed.sh` → Intégré ailleurs

---

## 📊 Structure Finale

```
servers/
├── README.md                                    ⭐ Documentation principale
├── reset-complet.sh                             🔄 Réinitialisation
│
├── phase1-securisation/
│   ├── deploy-final-v2.sh                       ⭐ Déploiement automatique
│   ├── install-via-console-v2.sh               ⭐ Installation Console IONOS
│   ├── debloquer-port22.sh                      🔧 Débloquer SSH
│   ├── diagnostic-et-fix-ssh.sh                🔧 Diagnostic SSH
│   ├── connect-admin.sh                         🔧 Test connexion
│   ├── 01-create-user.sh                       📝 Scripts individuels
│   ├── 02-ssh-keys.sh
│   ├── 03-firewall.sh
│   ├── 04-fail2ban.sh
│   └── 05-auto-updates.sh
│
└── phase2-docker/
    ├── install-docker-admin-complete.sh         ⭐ Installation Docker complète
    ├── deploy-docker-with-admin.sh              🚀 Déploiement automatique
    ├── install-docker.sh                        📦 Installation Docker base
    ├── docker-compose.test.yml                  🧪 Configuration test
    └── README.md                                📚 Documentation
```

---

## 🎯 Recommandation d'Usage

### Pour Configuration Complète Phase 1 :

**Option 1 :** Via Console IONOS
```bash
# Copier-collez dans Console IONOS
cat phase1-securisation/install-via-console-v2.sh
```

**Option 2 :** Via SSH (si accessible)
```bash
cd phase1-securisation
./deploy-final-v2.sh
```

### Pour Installation Docker :

**Option 1 :** Via Console IONOS
```bash
# Copier-collez dans Console IONOS
cat phase2-docker/install-docker-admin-complete.sh
```

**Option 2 :** Via SSH (si accessible)
```bash
cd phase2-docker
./deploy-docker-with-admin.sh
```

---

## ✅ Résumé

**Scripts conservés :** 14 scripts essentiels
**Scripts supprimés :** 8 scripts redondants
**Structure :** Propre et organisée

Seuls les scripts réellement utilisés et fonctionnels sont conservés.







