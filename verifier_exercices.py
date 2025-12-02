#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Script de vérification de tous les exercices (jeux, leçons, méthodes)
"""

import sys
import os
sys.path.insert(0, os.path.dirname(__file__))

from exercices_library import EXERCICES_BIBLIOTHEQUE, get_exercice_by_id

def verifier_exercice(exercice_id):
    """Vérifier qu'un exercice existe et a les bonnes propriétés"""
    exercice = get_exercice_by_id(exercice_id)
    
    if not exercice:
        return False, f"❌ Exercice '{exercice_id}' non trouvé dans la bibliothèque"
    
    erreurs = []
    
    # Vérifier les propriétés de base
    if not exercice.id:
        erreurs.append("ID manquant")
    if not exercice.type:
        erreurs.append("Type manquant")
    if not exercice.nom:
        erreurs.append("Nom manquant")
    if not exercice.matiere:
        erreurs.append("Matière manquante")
    
    # Vérifier les propriétés spécifiques selon le type
    if exercice.type == 'methode':
        if not exercice.methode_id:
            erreurs.append("methode_id manquant pour une méthode")
    
    if exercice.type == 'lecon':
        # Les leçons peuvent avoir un lecon_numero ou non
        pass
    
    if erreurs:
        return False, f"⚠️  Exercice '{exercice_id}' a des problèmes: {', '.join(erreurs)}"
    
    return True, f"✅ Exercice '{exercice_id}' ({exercice.type}) - {exercice.nom}"

def verifier_tous_les_exercices():
    """Vérifier tous les exercices de la bibliothèque"""
    print("=" * 80)
    print("VÉRIFICATION DE TOUS LES EXERCICES")
    print("=" * 80)
    print()
    
    exercices_par_type = {
        'methode': [],
        'jeu': [],
        'lecon': []
    }
    
    # Grouper par type
    for exercice_id, exercice in EXERCICES_BIBLIOTHEQUE.items():
        if exercice.actif:
            exercices_par_type[exercice.type].append(exercice_id)
    
    # Vérifier chaque type
    total_ok = 0
    total_erreurs = 0
    
    for type_ex, exercice_ids in exercices_par_type.items():
        print(f"\n📋 {type_ex.upper()}S ({len(exercice_ids)} exercices)")
        print("-" * 80)
        
        for exercice_id in sorted(exercice_ids):
            ok, message = verifier_exercice(exercice_id)
            print(f"  {message}")
            if ok:
                total_ok += 1
            else:
                total_erreurs += 1
    
    print()
    print("=" * 80)
    print(f"RÉSUMÉ: {total_ok} exercices OK, {total_erreurs} erreurs")
    print("=" * 80)
    
    return total_erreurs == 0

def verifier_jeux_dans_component():
    """Vérifier que tous les jeux ont leur implémentation dans jeu_component.html"""
    print("\n" + "=" * 80)
    print("VÉRIFICATION DES JEUX DANS jeu_component.html")
    print("=" * 80)
    
    # Lire le fichier jeu_component.html
    try:
        with open('templates/components/jeu_component.html', 'r', encoding='utf-8') as f:
            contenu = f.read()
    except FileNotFoundError:
        print("❌ Fichier jeu_component.html non trouvé")
        return False
    
    # Récupérer tous les jeux
    jeux = [ex for ex in EXERCICES_BIBLIOTHEQUE.values() 
            if ex.type == 'jeu' and ex.actif]
    
    jeux_manquants = []
    jeux_trouves = []
    
    for jeu in jeux:
        # Chercher si le jeu est géré dans le template
        pattern = f"exercice.id == '{jeu.id}'"
        if pattern in contenu:
            jeux_trouves.append(jeu.id)
            print(f"  ✅ {jeu.id} - {jeu.nom}")
        else:
            jeux_manquants.append(jeu.id)
            print(f"  ⚠️  {jeu.id} - {jeu.nom} (non trouvé dans le template)")
    
    print()
    print(f"Résumé: {len(jeux_trouves)} jeux trouvés, {len(jeux_manquants)} jeux manquants")
    
    if jeux_manquants:
        print("\n⚠️  Jeux sans implémentation dans jeu_component.html:")
        for jeu_id in jeux_manquants:
            print(f"  - {jeu_id}")
    
    return len(jeux_manquants) == 0

def verifier_lecons_dans_app():
    """Vérifier que toutes les leçons ont leur générateur dans app.py"""
    print("\n" + "=" * 80)
    print("VÉRIFICATION DES LEÇONS DANS app.py")
    print("=" * 80)
    
    # Lire le fichier app.py
    try:
        with open('app.py', 'r', encoding='utf-8') as f:
            contenu = f.read()
    except FileNotFoundError:
        print("❌ Fichier app.py non trouvé")
        return False
    
    # Récupérer toutes les leçons
    lecons = [ex for ex in EXERCICES_BIBLIOTHEQUE.values() 
              if ex.type == 'lecon' and ex.actif]
    
    lecons_manquantes = []
    lecons_trouvees = []
    
    for lecon in lecons:
        # Chercher si la leçon est dans le mapping lecons_generiques
        pattern1 = f"'{lecon.id}'"
        pattern2 = f"generer_contenu_lecon_{lecon.id.replace('lecon_', '')}"
        
        if pattern1 in contenu or pattern2 in contenu:
            lecons_trouvees.append(lecon.id)
            print(f"  ✅ {lecon.id} - {lecon.nom}")
        else:
            lecons_manquantes.append(lecon.id)
            print(f"  ⚠️  {lecon.id} - {lecon.nom} (non trouvé dans app.py)")
    
    print()
    print(f"Résumé: {len(lecons_trouvees)} leçons trouvées, {len(lecons_manquantes)} leçons manquantes")
    
    if lecons_manquantes:
        print("\n⚠️  Leçons sans générateur dans app.py:")
        for lecon_id in lecons_manquantes:
            print(f"  - {lecon_id}")
    
    return len(lecons_manquantes) == 0

if __name__ == '__main__':
    print("\n🔍 DÉMARRAGE DE LA VÉRIFICATION...\n")
    
    resultat1 = verifier_tous_les_exercices()
    resultat2 = verifier_jeux_dans_component()
    resultat3 = verifier_lecons_dans_app()
    
    print("\n" + "=" * 80)
    if resultat1 and resultat2 and resultat3:
        print("✅ TOUTES LES VÉRIFICATIONS SONT PASSÉES")
    else:
        print("❌ CERTAINES VÉRIFICATIONS ONT ÉCHOUÉ")
    print("=" * 80)
    
    sys.exit(0 if (resultat1 and resultat2 and resultat3) else 1)

