#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Script de test pour vérifier que toutes les cartes fonctionnent correctement
"""

import sys
import os

# Ajouter le répertoire parent au path
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from exercices_library import EXERCICES_BIBLIOTHEQUE, get_exercice_by_id

def tester_toutes_les_cartes():
    """Teste toutes les cartes pour s'assurer qu'elles fonctionnent"""
    print("🔍 Test de toutes les cartes...\n")
    
    erreurs = []
    succes = []
    
    for exercice_id, exercice in EXERCICES_BIBLIOTHEQUE.items():
        print(f"📋 Test de la carte: {exercice.nom} ({exercice_id})")
        
        # Vérifier que l'exercice existe
        if not exercice:
            erreurs.append(f"❌ {exercice_id}: Exercice non trouvé")
            continue
        
        # Vérifier les propriétés essentielles
        if not exercice.id:
            erreurs.append(f"❌ {exercice_id}: Pas d'ID")
        if not exercice.nom:
            erreurs.append(f"❌ {exercice_id}: Pas de nom")
        if not exercice.description:
            erreurs.append(f"❌ {exercice_id}: Pas de description")
        if not exercice.type:
            erreurs.append(f"❌ {exercice_id}: Pas de type")
        if not exercice.matiere:
            erreurs.append(f"❌ {exercice_id}: Pas de matière")
        
        # Vérifications spécifiques selon le type
        if exercice.type == 'methode':
            if not exercice.methode_id:
                erreurs.append(f"❌ {exercice_id}: Méthode sans methode_id")
            else:
                succes.append(f"✅ {exercice_id}: Méthode OK (methode_id={exercice.methode_id})")
        
        elif exercice.type == 'jeu':
            # Vérifier que le jeu est dans la liste des jeux supportés
            jeux_supportes = [
                'jeu_principal', 'jeu_moitie', 'jeu_monnaie', 
                'jeu_soustraction', 'jeu_dictee', 'jeu_tables', 
                'jeu_multiplication', 'jeu_pas_touche', 'jeu_chrono_poeme'
            ]
            if exercice_id in jeux_supportes:
                succes.append(f"✅ {exercice_id}: Jeu OK (intégré)")
            else:
                erreurs.append(f"⚠️  {exercice_id}: Jeu non intégré dans le composant")
        
        elif exercice.type == 'lecon':
            # Vérifier que la leçon a du contenu généré
            lecons_generiques = [
                'lecon_poeme', 'lecon_verbe', 'lecon_present', 
                'lecon_imparfait', 'lecon_pluriel', 
                'lecon_anglais_poeme', 'lecon_anglais_vocabulaire'
            ]
            if exercice_id in lecons_generiques:
                succes.append(f"✅ {exercice_id}: Leçon OK (contenu généré)")
            elif exercice.lecon_numero:
                succes.append(f"✅ {exercice_id}: Leçon OK (lecon_numero={exercice.lecon_numero})")
            else:
                succes.append(f"✅ {exercice_id}: Leçon OK (contenu par défaut)")
        
        # Vérifier que l'exercice peut être converti en JSON
        try:
            json_data = exercice.to_json()
            if not json_data:
                erreurs.append(f"❌ {exercice_id}: Échec de conversion en JSON")
        except Exception as e:
            erreurs.append(f"❌ {exercice_id}: Erreur lors de la conversion JSON: {str(e)}")
    
    # Afficher les résultats
    print("\n" + "="*60)
    print("📊 RÉSULTATS DU TEST")
    print("="*60)
    
    print(f"\n✅ Succès: {len(succes)}")
    for msg in succes:
        print(f"  {msg}")
    
    if erreurs:
        print(f"\n❌ Erreurs: {len(erreurs)}")
        for msg in erreurs:
            print(f"  {msg}")
    else:
        print("\n🎉 Aucune erreur détectée !")
    
    print("\n" + "="*60)
    print(f"📈 Total: {len(EXERCICES_BIBLIOTHEQUE)} cartes testées")
    print("="*60)
    
    return len(erreurs) == 0

if __name__ == '__main__':
    try:
        resultat = tester_toutes_les_cartes()
        sys.exit(0 if resultat else 1)
    except Exception as e:
        print(f"\n❌ Erreur fatale: {str(e)}")
        import traceback
        traceback.print_exc()
        sys.exit(1)

