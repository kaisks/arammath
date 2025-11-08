#!/bin/bash

################################################################################
# Script : 05-auto-updates.sh
# Description : Configure les mises à jour automatiques de sécurité
# Auteur : Configuration Automatisée
# Date : 2024
################################################################################

set -euo pipefail

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration Mises à Jour Automatiques${NC}"
echo -e "${GREEN}========================================${NC}"

# Vérifier qu'on a les privilèges sudo
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Erreur : Ce script doit être exécuté avec sudo${NC}"
    exit 1
fi

# Installer unattended-upgrades si nécessaire
if ! command -v unattended-upgrade &> /dev/null; then
    echo -e "${GREEN}Installation de unattended-upgrades...${NC}"
    apt-get update
    apt-get install -y unattended-upgrades apt-listchanges
else
    echo -e "${GREEN}unattended-upgrades est déjà installé${NC}"
fi

# Configuration unattended-upgrades
UNATTENDED_CONF="/etc/apt/apt.conf.d/50unattended-upgrades"
BACKUP_CONF="${UNATTENDED_CONF}.backup.$(date +%Y%m%d_%H%M%S)"

# Backup de la config existante
if [ -f "$UNATTENDED_CONF" ]; then
    cp "$UNATTENDED_CONF" "$BACKUP_CONF"
    echo "Backup créé : $BACKUP_CONF"
fi

# Lire la configuration actuelle ou créer une nouvelle
if [ -f "$UNATTENDED_CONF" ]; then
    # Modifier la configuration existante
    echo -e "${GREEN}Configuration des mises à jour automatiques...${NC}"
    
    # Activer les mises à jour de sécurité et recommandées
    sed -i 's|//Unattended-Upgrade::Allowed-Origins {|Unattended-Upgrade::Allowed-Origins {|g' "$UNATTENDED_CONF"
    sed -i 's|//      "${distro_id}:${distro_codename}-security";|        "${distro_id}:${distro_codename}-security";|g' "$UNATTENDED_CONF"
    sed -i 's|//      "${distro_id}:${distro_codename}-updates";|        "${distro_id}:${distro_codename}-updates";|g' "$UNATTENDED_CONF"
    
    # Auto-fix des dépendances
    sed -i 's|//Unattended-Upgrade::AutoFixInterruptedDpkg "false";|Unattended-Upgrade::AutoFixInterruptedDpkg "true";|g' "$UNATTENDED_CONF"
    
    # Minimiser les redémarrages
    sed -i 's|//Unattended-Upgrade::MinimalSteps "true";|Unattended-Upgrade::MinimalSteps "true";|g' "$UNATTENDED_CONF"
else
    # Créer une nouvelle configuration
    cat > "$UNATTENDED_CONF" << 'EOF'
Unattended-Upgrade::Allowed-Origins {
    "${distro_id}:${distro_codename}-security";
    "${distro_id}:${distro_codename}-updates";
};
Unattended-Upgrade::AutoFixInterruptedDpkg "true";
Unattended-Upgrade::MinimalSteps "true";
Unattended-Upgrade::Remove-Unused-Kernel-Packages "true";
Unattended-Upgrade::Remove-Unused-Dependencies "true";
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Automatic-Reboot-Time "02:00";
Unattended-Upgrade::Mail "root";
Unattended-Upgrade::MailReport "only-on-error";
EOF
fi

# Demander pour le redémarrage automatique
echo ""
echo -e "${YELLOW}Redémarrage automatique après mises à jour ?${NC}"
echo "⚠️  ATTENTION : Le redémarrage automatique peut interrompre vos services"
read -p "Activer le redémarrage automatique ? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    # Activer le redémarrage automatique
    sed -i 's|Unattended-Upgrade::Automatic-Reboot "false";|Unattended-Upgrade::Automatic-Reboot "true";|g' "$UNATTENDED_CONF"
    echo -e "${GREEN}Redémarrage automatique activé${NC}"
    
    read -p "Heure de redémarrage (format HH:MM, ex: 02:00) [02:00] : " REBOOT_TIME
    REBOOT_TIME="${REBOOT_TIME:-02:00}"
    sed -i "s|Unattended-Upgrade::Automatic-Reboot-Time \"02:00\";|Unattended-Upgrade::Automatic-Reboot-Time \"$REBOOT_TIME\";|g" "$UNATTENDED_CONF"
else
    sed -i 's|Unattended-Upgrade::Automatic-Reboot "true";|Unattended-Upgrade::Automatic-Reboot "false";|g' "$UNATTENDED_CONF"
    echo -e "${YELLOW}Redémarrage automatique désactivé${NC}"
fi

# Activer les mises à jour automatiques
AUTO_UPGRADE_CONF="/etc/apt/apt.conf.d/20auto-upgrades"
cat > "$AUTO_UPGRADE_CONF" << 'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::AutocleanInterval "7";
APT::Periodic::Unattended-Upgrade "1";
EOF

# Tester la configuration
echo -e "${GREEN}Test de la configuration...${NC}"
if unattended-upgrade --dry-run --debug; then
    echo -e "${GREEN}Configuration valide${NC}"
else
    echo -e "${YELLOW}Avertissement : Test de configuration avec avertissements${NC}"
fi

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration terminée !${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${GREEN}Configuration activée :${NC}"
echo "- Mises à jour de sécurité : AUTOMATIQUES"
echo "- Mises à jour recommandées : AUTOMATIQUES"
echo "- Nettoyage automatique : 7 JOURS"
echo ""
echo -e "${YELLOW}Commandes utiles :${NC}"
echo "- Forcer une mise à jour maintenant : sudo unattended-upgrade"
echo "- Test de mise à jour : sudo unattended-upgrade --dry-run"
echo "- Voir les logs : sudo tail -f /var/log/unattended-upgrades/unattended-upgrades.log"
echo "- Voir la config : cat /etc/apt/apt.conf.d/50unattended-upgrades"
echo ""

