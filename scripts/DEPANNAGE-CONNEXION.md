# 🚨 Dépannage : Connection Refused

## Erreur : `ssh: connect to host 87.106.40.167 port 22: Connection refused`

Cette erreur signifie que **le serveur refuse la connexion SSH**. Voici comment diagnostiquer et résoudre :

---

## 🔍 Diagnostic

### 1. Vérifier que le Serveur est Démarré

**Dans votre interface IONOS :**
- Vérifiez que le VPS est **ACTIF** (pas arrêté/en pause)
- Si nécessaire, **démarrez le serveur**

### 2. Vérifier la Connectivité Basique

```bash
# Test ping (peut échouer si ICMP est désactivé, c'est normal)
ping -c 3 87.106.40.167

# Test du port SSH (plus fiable)
nc -zv 87.106.40.167 22
# OU
telnet 87.106.40.167 22
```

**Résultats attendus :**
- `Connection refused` → Le service SSH n'écoute pas
- `Connection timed out` → Le serveur est inaccessible (firewall réseau)
- `Connected` → Le port est ouvert, problème ailleurs

### 3. Accéder via Console IONOS (KVM/VNC) ⭐ SOLUTION PRINCIPALE

**Si SSH ne fonctionne pas, utilisez la console IONOS :**

1. **Connectez-vous à votre interface IONOS**
2. **Allez dans la section VPS**
3. **Trouvez l'option "Console" ou "KVM" ou "VNC"**
4. **Ouvrez la console** - cela vous donne un accès direct au serveur (sans SSH)

Une fois dans la console, vous pouvez diagnostiquer et réparer.

---

## 🔧 Solutions

### Solution 1 : Vérifier que le Service SSH est Démarré

**Via Console IONOS, sur le serveur :**

```bash
# Vérifier le statut de SSH
sudo systemctl status ssh
# OU
sudo systemctl status sshd

# Si le service n'est pas actif, le démarrer
sudo systemctl start ssh
# OU
sudo systemctl start sshd

# Activer au démarrage
sudo systemctl enable ssh
# OU
sudo systemctl enable sshd

# Vérifier qu'il écoute sur le port 22
sudo netstat -tlnp | grep :22
# OU
sudo ss -tlnp | grep :22
```

### Solution 2 : Vérifier UFW (Firewall)

**Le firewall UFW peut bloquer les connexions :**

```bash
# Via Console IONOS
# Vérifier le statut
sudo ufw status

# Si UFW est actif mais le port 22 n'est pas autorisé
sudo ufw allow 22/tcp
sudo ufw reload

# OU temporairement désactiver UFW pour tester
sudo ufw disable
# Testez la connexion, puis réactivez :
sudo ufw enable
```

### Solution 3 : Vérifier le Port SSH

**Peut-être que SSH écoute sur un autre port :**

```bash
# Vérifier la configuration SSH
sudo grep "^Port" /etc/ssh/sshd_config

# Vérifier tous les ports d'écoute
sudo ss -tlnp | grep ssh
```

Si le port est différent (ex: 2222), connectez-vous avec :
```bash
ssh -i ~/.ssh/id_ed25519_ionos -p 2222 admin@87.106.40.167
```

### Solution 4 : Vérifier iptables (Firewall Système)

**Si iptables bloque les connexions :**

```bash
# Voir les règles iptables
sudo iptables -L -n

# Autoriser le port 22
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT
sudo iptables-save
```

### Solution 5 : Redémarrer le Service SSH

```bash
# Redémarrer SSH
sudo systemctl restart ssh
# OU
sudo systemctl restart sshd

# Vérifier les logs en cas d'erreur
sudo journalctl -u ssh -n 50
# OU
sudo journalctl -u sshd -n 50
```

### Solution 6 : Vérifier la Configuration SSH

```bash
# Tester la configuration
sudo sshd -t

# Si des erreurs, vérifier le fichier
sudo nano /etc/ssh/sshd_config

# Vérifier que ces lignes sont présentes (ou non commentées) :
# Port 22
# ListenAddress 0.0.0.0 (ou pas de ListenAddress pour écouter partout)
```

---

## 🎯 Procédure Complète de Diagnostic

**Via Console IONOS, exécutez ces commandes dans l'ordre :**

```bash
# 1. Vérifier que le serveur fonctionne
whoami
uptime

# 2. Vérifier le service SSH
sudo systemctl status ssh || sudo systemctl status sshd

# 3. Vérifier que SSH écoute
sudo ss -tlnp | grep :22

# 4. Vérifier UFW
sudo ufw status verbose

# 5. Vérifier iptables
sudo iptables -L INPUT -n | grep 22

# 6. Vérifier les logs SSH
sudo tail -20 /var/log/auth.log
# OU
sudo journalctl -u ssh -n 20 --no-pager
```

---

## 🚀 Solution Rapide (À essayer en premier)

**Via Console IONOS, exécutez ce script de réparation :**

```bash
# Démarrer SSH s'il n'est pas actif
sudo systemctl start ssh 2>/dev/null || sudo systemctl start sshd 2>/dev/null

# S'assurer qu'il démarre au boot
sudo systemctl enable ssh 2>/dev/null || sudo systemctl enable sshd 2>/dev/null

# Autoriser le port 22 dans UFW
sudo ufw allow 22/tcp 2>/dev/null

# Autoriser le port 22 dans iptables (si nécessaire)
sudo iptables -I INPUT -p tcp --dport 22 -j ACCEPT 2>/dev/null

# Redémarrer SSH
sudo systemctl restart ssh 2>/dev/null || sudo systemctl restart sshd 2>/dev/null

# Vérifier
sudo systemctl status ssh || sudo systemctl status sshd
sudo ss -tlnp | grep :22
```

---

## 📝 Checklist de Diagnostic

- [ ] Serveur VPS actif dans l'interface IONOS
- [ ] Console IONOS accessible
- [ ] Service SSH démarré : `sudo systemctl status ssh`
- [ ] Port 22 ouvert dans UFW : `sudo ufw status`
- [ ] Port 22 non bloqué par iptables : `sudo iptables -L`
- [ ] SSH écoute sur le port 22 : `sudo ss -tlnp | grep :22`
- [ ] Configuration SSH valide : `sudo sshd -t`
- [ ] Pas d'erreurs dans les logs : `sudo journalctl -u ssh -n 50`

---

## 🆘 Si Rien Ne Fonctionne

1. **Redémarrer le serveur** depuis l'interface IONOS
2. **Attendre 2-3 minutes** que le serveur redémarre complètement
3. **Essayer à nouveau** via Console IONOS

Si le problème persiste :
- **Vérifiez votre interface IONOS** pour voir si le serveur est bien actif
- **Contactez le support IONOS** si le serveur ne démarre pas

---

## ✅ Une Fois SSH Fonctionne

Quand vous pouvez vous connecter via la Console IONOS :

1. **Vérifiez que la clé SSH est configurée pour admin :**
   ```bash
   cat /home/admin/.ssh/authorized_keys
   ```

2. **Si la clé n'est pas là, ajoutez-la :**
   ```bash
   mkdir -p /home/admin/.ssh
   echo 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKHJ9LK1bPOaPXKEpRbWkCLuWe2f7eTD2ZMHdA6/RtiF ionos-vps-auto' > /home/admin/.ssh/authorized_keys
   chmod 700 /home/admin/.ssh
   chmod 600 /home/admin/.ssh/authorized_keys
   chown -R admin:admin /home/admin/.ssh
   ```

3. **Testez depuis votre Mac :**
   ```bash
   ssh -i ~/.ssh/id_ed25519_ionos admin@87.106.40.167
   ```

