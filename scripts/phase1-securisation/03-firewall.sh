#!/bin/bash

################################################################################
# Script : 03-firewall.sh
# Description : Configure le firewall UFW pour production
# Auteur : Configuration Automatisée
# Date : 2024
################################################################################

set -euo pipefail

# Couleurs
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Variables configurables
SSH_PORT="${SSH_PORT:-22}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration du Firewall UFW${NC}"
echo -e "${GREEN}========================================${NC}"

# Vérifier qu'on a les privilèges sudo
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Erreur : Ce script doit être exécuté avec sudo${NC}"
    exit 1
fi

# Vérifier si UFW est installé
if ! command -v ufw &> /dev/null; then
    echo -e "${GREEN}Installation d'UFW...${NC}"
    apt-get update
    apt-get install -y ufw
fi

# Vérifier si UFW est actif
if ufw status | grep -q "Status: active"; then
    echo -e "${YELLOW}UFW est déjà actif${NC}"
    read -p "Continuer et réappliquer les règles ? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
    # Désactiver temporairement pour reconfigurer
    ufw --force disable
fi

# Réinitialiser UFW (optionnel - seulement si vraiment nécessaire)
# ufw --force reset

# Configuration par défaut : DENY entrant, ALLOW sortant
echo -e "${GREEN}Configuration des règles par défaut...${NC}"
ufw default deny incoming
ufw default allow outgoing

# Autoriser SSH (CRITIQUE - faites-le en premier !)
echo -e "${GREEN}Autorisation du port SSH $SSH_PORT...${NC}"
ufw allow $SSH_PORT/tcp comment 'SSH'

# Autoriser HTTP et HTTPS
echo -e "${GREEN}Autorisation HTTP/HTTPS...${NC}"
ufw allow 80/tcp comment 'HTTP'
ufw allow 443/tcp comment 'HTTPS'

# Portainer (optionnel - peut être accessible via Traefik)
read -p "Autoriser l'accès direct à Portainer (port 9000) ? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    ufw allow 9000/tcp comment 'Portainer'
fi

# Règle pour Docker (si nécessaire)
# Note : Docker gère son propre firewall, mais on peut autoriser des ports spécifiques
echo -e "${YELLOW}Docker utilise son propre système de réseau.${NC}"
echo "Autorisez des ports spécifiques si nécessaire avec :"
echo "  ufw allow <PORT>/tcp comment 'Service Description'"

# Activer le logging UFW
echo -e "${GREEN}Activation du logging UFW...${NC}"
ufw logging on

# Activer UFW
echo -e "${GREEN}Activation d'UFW...${NC}"
echo -e "${YELLOW}⚠️  Cette opération peut bloquer votre connexion si SSH n'est pas configuré correctement !${NC}"
read -p "Confirmer l'activation d'UFW ? (y/n) " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    ufw --force enable
else
    echo -e "${YELLOW}Activation annulée. UFW reste désactivé.${NC}"
    exit 0
fi

# Afficher le statut
echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Configuration UFW terminée !${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "${GREEN}Statut UFW :${NC}"
ufw status verbose
echo ""
echo -e "${GREEN}Règles détaillées :${NC}"
ufw status numbered
echo ""
echo -e "${YELLOW}Commandes utiles :${NC}"
echo "- Voir les règles : sudo ufw status verbose"
echo "- Voir les logs : sudo tail -f /var/log/ufw.log"
echo "- Autoriser un port : sudo ufw allow <PORT>/tcp"
echo "- Supprimer une règle : sudo ufw delete <NUMERO>"
echo "- Désactiver UFW : sudo ufw disable"
echo ""

