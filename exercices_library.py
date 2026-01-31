#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Bibliothèque centralisée des exercices (méthodes, jeux, leçons)
Chaque exercice est un objet unique réutilisable
"""

from models import Exercice

# Structure complète de tous les exercices disponibles (données brutes)
EXERCICES_DATA = {
    # ========== MÉTHODES MATHÉMATIQUES ==========
    'methode_complement_10': {
        'id': 'methode_complement_10',
        'type': 'methode',
        'categorie': 'methodes',
        'matiere': 'Math',
        'nom': 'Complément à 10',
        'description': 'Apprends à compléter les nombres jusqu\'à 10 pour faciliter les additions',
        'niveau': ['CP', 'CE1', 'CE2'],
        'url': '/methodes',
        'methode_id': 1,
        'icone': 'magic',
        'couleur': '#667eea',
        'actif': True
    },
    
    # ========== LEÇONS MATH ==========
    'lecon_fractions_equivalentes': {
        'id': 'lecon_fractions_equivalentes',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Math',
        'nom': 'Fractions équivalentes',
        'description': 'Comprendre et construire des fractions équivalentes en multipliant ou divisant par le même nombre',
        'niveau': ['CE2', 'CM1'],
        'url': '/methodes#lecon-fractions-equivalentes',
        'icone': 'percentage',
        'couleur': '#1e40af',
        'actif': True,
        'lecon_numero': 51
    },
    'lecon_nombres_jusqua_10000': {
        'id': 'lecon_nombres_jusqua_10000',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Math',
        'nom': 'Les nombres jusqu\'à 10 000',
        'description': 'Comprendre les relations entre les unités de numération et les représentations des nombres',
        'niveau': ['CE2', 'CM1'],
        'url': '/methodes#lecon-nombres-jusqua-10000',
        'icone': 'hashtag',
        'couleur': '#1e40af',
        'actif': True,
        'lecon_numero': 52
    },
    'lecon_cm7': {
        'id': 'lecon_cm7',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Math',
        'nom': 'CM 8 : Ajouter 9, 19, 29 ou 39',
        'description': 'Stratégie de calcul mental : ajouter 10/20/30/40 puis soustraire 1',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#lecon-cm7',
        'icone': 'plus-circle',
        'couleur': '#1e40af',
        'actif': True,
        'lecon_numero': 53
    },
    'lecon_cm8': {
        'id': 'lecon_cm8',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Math',
        'nom': 'CM 9 : Ajouter 8, 18, 28 ou 38',
        'description': 'Stratégie de calcul mental : ajouter 10/20/30/40 puis soustraire 2',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#lecon-cm8',
        'icone': 'plus-circle',
        'couleur': '#1e40af',
        'actif': True,
        'lecon_numero': 54
    },
    'lecon_cm11': {
        'id': 'lecon_cm11',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Math',
        'nom': 'CM 11 : Soustraire 9, 19, 29, 39 ou 49',
        'description': 'Stratégie de calcul mental : soustraire 10/20/30/40/50 puis ajouter 1',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#lecon-cm11',
        'icone': 'minus-circle',
        'couleur': '#d97706',
        'actif': True,
        'lecon_numero': 55
    },
    'lecon_mesures_cm_mm': {
        'id': 'lecon_mesures_cm_mm',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Math',
        'nom': 'Mesures : centimètre et millimètre',
        'description': 'Comprendre les unités cm et mm, et convertir entre elles',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#lecon-mesures-cm-mm',
        'icone': 'ruler',
        'couleur': '#0f766e',
        'actif': True,
        'lecon_numero': 56
    },
    'methode_double': {
        'id': 'methode_double',
        'type': 'methode',
        'categorie': 'methodes',
        'matiere': 'Math',
        'nom': 'Double',
        'description': 'Découvre la méthode des doubles pour multiplier rapidement par 2',
        'niveau': ['CP', 'CE1', 'CE2'],
        'url': '/methodes',
        'methode_id': 2,
        'icone': 'times',
        'couleur': '#f093fb',
        'actif': True
    },
    'methode_decomposition': {
        'id': 'methode_decomposition',
        'type': 'methode',
        'categorie': 'methodes',
        'matiere': 'Math',
        'nom': 'Décomposition',
        'description': 'Apprends à décomposer les nombres pour faciliter les calculs',
        'niveau': ['CE1', 'CE2', 'CM1'],
        'url': '/methodes',
        'methode_id': 3,
        'icone': 'puzzle-piece',
        'couleur': '#4facfe',
        'actif': True
    },
    'methode_double_superieur': {
        'id': 'methode_double_superieur',
        'type': 'methode',
        'categorie': 'methodes',
        'matiere': 'Math',
        'nom': 'Double Supérieur',
        'description': 'Maîtrise les doubles supérieurs pour les calculs avancés',
        'niveau': ['CE2', 'CM1', 'CM2'],
        'url': '/methodes',
        'methode_id': 4,
        'icone': 'arrow-up',
        'couleur': '#43e97b',
        'actif': True
    },
    'methode_addition_dizaine': {
        'id': 'methode_addition_dizaine',
        'type': 'methode',
        'categorie': 'methodes',
        'matiere': 'Math',
        'nom': 'Addition à la Dizaine',
        'description': 'Apprends à compléter les dizaines pour simplifier les additions',
        'niveau': ['CE1', 'CE2', 'CM1'],
        'url': '/methodes',
        'methode_id': 5,
        'icone': 'calculator',
        'couleur': '#fa709a',
        'actif': True
    },
    'methode_doubles': {
        'id': 'methode_doubles',
        'type': 'methode',
        'categorie': 'methodes',
        'matiere': 'Math',
        'nom': 'Méthode des Doubles',
        'description': 'Utilise les doubles pour résoudre les additions avec de grands nombres',
        'niveau': ['CE2', 'CM1', 'CM2'],
        'url': '/methodes',
        'methode_id': 6,
        'icone': 'clone',
        'couleur': '#30cfd0',
        'actif': True
    },
    
    # ========== JEUX MATHÉMATIQUES ==========
    'jeu_moitie': {
        'id': 'jeu_moitie',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Jeu des Moitiés',
        'description': 'Trouve la moitié des nombres',
        'niveau': ['CE1', 'CE2', 'CM1'],
        'url': '/methodes#jeu-moitie',
        'icone': 'cut',
        'couleur': '#667eea',
        'actif': True
    },
    'jeu_monnaie': {
        'id': 'jeu_monnaie',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Jeu de la Monnaie',
        'description': 'Apprends à compter la monnaie',
        'niveau': ['CE1', 'CE2', 'CM1'],
        'url': '/methodes#jeu-monnaie',
        'icone': 'coins',
        'couleur': '#f093fb',
        'actif': True
    },
    'jeu_principal': {
        'id': 'jeu_principal',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Jeu d\'Addition Principal',
        'description': 'Jeu avec toutes les méthodes',
        'niveau': ['CP', 'CE1', 'CE2', 'CM1', 'CM2'],
        'url': '/jeu',
        'icone': 'gamepad',
        'couleur': '#4facfe',
        'actif': True
    },
    'jeu_tables': {
        'id': 'jeu_tables',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Tables d\'addition',
        'description': 'Mémorise les tables d\'addition',
        'niveau': ['CP', 'CE1', 'CE2'],
        'url': '/methodes',
        'icone': 'table',
        'couleur': '#43e97b',
        'actif': True
    },
    'jeu_multiplication': {
        'id': 'jeu_multiplication',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Tables de multiplication',
        'description': 'Apprends les tables de multiplication',
        'niveau': ['CE2', 'CM1', 'CM2'],
        'url': '/methodes',
        'icone': 'times-circle',
        'couleur': '#fa709a',
        'actif': True
    },
    'jeu_soustraction': {
        'id': 'jeu_soustraction',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Soustractions',
        'description': 'Pratique les soustractions',
        'niveau': ['CE1', 'CE2', 'CM1'],
        'url': '/methodes',
        'icone': 'minus-circle',
        'couleur': '#30cfd0',
        'actif': True
    },
    'jeu_chrono_ajouter_9': {
        'id': 'jeu_chrono_ajouter_9',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Chrono : Ajouter 9, 19, 29, 39',
        'description': 'Résous le maximum de calculs en un temps limité !',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#jeu-chrono-ajouter-9',
        'icone': 'stopwatch',
        'couleur': '#1e40af',
        'actif': True
    },
    'jeu_mesures_cm_mm': {
        'id': 'jeu_mesures_cm_mm',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Jeu des mesures (cm / mm)',
        'description': 'Convertis et lis des mesures en centimètres et millimètres',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#jeu-mesures-cm-mm',
        'icone': 'ruler-combined',
        'couleur': '#0f766e',
        'actif': True
    },
    'jeu_chrono_ajouter_8': {
        'id': 'jeu_chrono_ajouter_8',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Math',
        'nom': 'Chrono : Ajouter 8, 18, 28, 38',
        'description': 'Résous le maximum de calculs en un temps limité !',
        'niveau': ['CE1', 'CE2'],
        'url': '/methodes#jeu-chrono-ajouter-8',
        'icone': 'stopwatch',
        'couleur': '#1e40af',
        'actif': True
    },
    
    # ========== JEUX FRANÇAIS ==========
    'jeu_pas_touche': {
        'id': 'jeu_pas_touche',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Français',
        'nom': 'Jeu Pas Touché',
        'description': 'Jeu de vocabulaire',
        'niveau': ['CE1', 'CE2', 'CM1', 'CM2'],
        'url': '/francais#jeu-pas-touche',
        'icone': 'hand-paper',
        'couleur': '#10b981',
        'actif': True
    },
    'jeu_chrono_poeme': {
        'id': 'jeu_chrono_poeme',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Français',
        'nom': 'Jeu Chrono Poème',
        'description': 'Récite les poèmes rapidement',
        'niveau': ['CP', 'CE1', 'CE2'],
        'url': '/francais#jeu-chrono-poeme',
        'icone': 'clock',
        'couleur': '#059669',
        'actif': True
    },
    'jeu_chrono_formes_phrases': {
        'id': 'jeu_chrono_formes_phrases',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Français',
        'nom': 'Chrono : Les formes des phrases',
        'description': 'Transforme les phrases rapidement en un temps limité !',
        'niveau': ['CE1', 'CE2'],
        'url': '/francais#jeu-chrono-formes-phrases',
        'icone': 'stopwatch',
        'couleur': '#10b981',
        'actif': True
    },
    'jeu_chrono_classe_mots': {
        'id': 'jeu_chrono_classe_mots',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Français',
        'nom': 'Chrono : La classe des mots',
        'description': 'Identifie rapidement la classe des mots en un temps limité !',
        'niveau': ['CE1', 'CE2'],
        'url': '/francais#jeu-chrono-classe-mots',
        'icone': 'stopwatch',
        'couleur': '#10b981',
        'actif': True
    },
    'jeu_chrono_complements': {
        'id': 'jeu_chrono_complements',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Français',
        'nom': 'Chrono : Les compléments',
        'description': 'Identifie rapidement les compléments en un temps limité !',
        'niveau': ['CE2'],
        'url': '/francais#jeu-chrono-complements',
        'icone': 'stopwatch',
        'couleur': '#10b981',
        'actif': True
    },
    'jeu_dictee': {
        'id': 'jeu_dictee',
        'type': 'jeu',
        'categorie': 'jeux',
        'matiere': 'Français',
        'nom': 'Dictée à Thème',
        'description': 'Dictée magique avec thèmes',
        'niveau': ['CE1', 'CE2', 'CM1', 'CM2'],
        'url': '/francais#jeu-dictee',
        'icone': 'spell-check',
        'couleur': '#047857',
        'actif': True
    },
    
    # ========== LEÇONS FRANÇAIS ==========
    'lecon_poeme': {
        'id': 'lecon_poeme',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Poème de rentrée',
        'description': 'Leçon sur le poème de rentrée',
        'niveau': ['CP'],
        'url': '/francais#lecon-poeme',
        'icone': 'book',
        'couleur': '#10b981',
        'actif': True,
        'lecon_numero': 5
    },
    'lecon_formes_phrases': {
        'id': 'lecon_formes_phrases',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Les formes des phrases',
        'description': 'Je connais la forme négative et la forme exclamative',
        'niveau': ['CE1', 'CE2'],
        'url': '/francais#lecon-formes-phrases',
        'icone': 'book',
        'couleur': '#10b981',
        'actif': True,
        'lecon_numero': 4
    },
    'lecon_classe_mots': {
        'id': 'lecon_classe_mots',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'La classe des mots',
        'description': 'Je connais différentes classes de mots',
        'niveau': ['CE1', 'CE2'],
        'url': '/francais#lecon-classe-mots',
        'icone': 'book',
        'couleur': '#10b981',
        'actif': True,
        'lecon_numero': 5
    },
    'lecon_complements': {
        'id': 'lecon_complements',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Les compléments',
        'description': "J'identifie les compléments",
        'niveau': ['CE2'],
        'url': '/francais#lecon-complements',
        'icone': 'book',
        'couleur': '#10b981',
        'actif': True,
        'lecon_numero': 10
    },
    'lecon_verbe': {
        'id': 'lecon_verbe',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Le verbe',
        'description': 'Identifier les verbes',
        'niveau': ['CP', 'CE1', 'CE2', 'CM1', 'CM2'],
        'url': '/francais#lecon-verbe',
        'icone': 'book',
        'couleur': '#059669',
        'actif': True,
        'lecon_numero': 8
    },
    'lecon_present': {
        'id': 'lecon_present',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Le présent',
        'description': 'Conjugaison au présent',
        'niveau': ['CE1'],
        'url': '/francais#lecon-present',
        'icone': 'book',
        'couleur': '#047857',
        'actif': True,
        'lecon_numero': 9
    },
    'lecon_imparfait': {
        'id': 'lecon_imparfait',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'L\'imparfait',
        'description': 'Conjugaison à l\'imparfait',
        'niveau': ['CE2'],
        'url': '/francais#lecon-imparfait',
        'icone': 'book',
        'couleur': '#065f46',
        'actif': True,
        'lecon_numero': 11
    },
    'lecon_passe_compose_etre_avoir': {
        'id': 'lecon_passe_compose_etre_avoir',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Le passé composé avec être et avoir',
        'description': 'Apprendre à utiliser être et avoir au passé composé',
        'niveau': ['CE2', 'CM1'],
        'url': '/francais#lecon-passe-compose-etre-avoir',
        'icone': 'book',
        'couleur': '#8b5cf6',
        'actif': True,
        'lecon_numero': 26
    },
    'lecon_passe_compose_reguliers': {
        'id': 'lecon_passe_compose_reguliers',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Le passé composé des verbes réguliers',
        'description': 'Formation du participe passé des verbes réguliers',
        'niveau': ['CE2', 'CM1'],
        'url': '/francais#lecon-passe-compose-reguliers',
        'icone': 'book',
        'couleur': '#8b5cf6',
        'actif': True,
        'lecon_numero': 27
    },
    'lecon_pluriel': {
        'id': 'lecon_pluriel',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Le pluriel',
        'description': 'Formation du pluriel',
        'niveau': ['CE1'],
        'url': '/francais#lecon-pluriel',
        'icone': 'book',
        'couleur': '#064e3b',
        'actif': True,
        'lecon_numero': 25
    },
    'lecon_villes_gallo_romaines': {
        'id': 'lecon_villes_gallo_romaines',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Français',
        'nom': 'Villes gallo-romaines',
        'description': 'Leçon interactive sur les villes gallo-romaines',
        'niveau': ['CE2', 'CM1'],
        'url': '/francais#lecon-villes-gallo-romaines',
        'icone': 'landmark',
        'couleur': '#6366F1',
        'actif': True,
        'lecon_numero': 42
    },
    
    # ========== LEÇONS ANGLAIS ==========
    'lecon_anglais_poeme': {
        'id': 'lecon_anglais_poeme',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Anglais',
        'nom': 'Poème anglais',
        'description': 'Apprends un poème en anglais',
        'niveau': ['CE1', 'CE2', 'CM1'],
        'url': '/anglais#lecon-poeme',
        'icone': 'book',
        'couleur': '#dc2626',
        'actif': True
    },
    'lecon_anglais_vocabulaire': {
        'id': 'lecon_anglais_vocabulaire',
        'type': 'lecon',
        'categorie': 'lecons',
        'matiere': 'Anglais',
        'nom': 'Vocabulaire anglais',
        'description': 'Apprends du vocabulaire anglais',
        'niveau': ['CE1', 'CE2', 'CM1', 'CM2'],
        'url': '/anglais#lecon-vocabulaire',
        'icone': 'book',
        'couleur': '#b91c1c',
        'actif': True
    }
}

# Initialiser la bibliothèque d'objets Exercice
def _init_exercices():
    """Initialiser tous les exercices comme objets Exercice"""
    exercices_objects = {}
    for exercice_id, data in EXERCICES_DATA.items():
        exercices_objects[exercice_id] = Exercice(
            id_exercice=exercice_id,
            type_exercice=data['type'],
            categorie=data['categorie'],
            matiere=data['matiere'],
            nom=data['nom'],
            description=data['description'],
            niveau=data['niveau'],
            url=data['url'],
            icone=data.get('icone', 'book'),
            couleur=data.get('couleur', '#667eea'),
            actif=data.get('actif', True),
            methode_id=data.get('methode_id'),
            lecon_numero=data.get('lecon_numero')
        )
    return exercices_objects

# Bibliothèque d'objets Exercice (initialisée au chargement)
EXERCICES_BIBLIOTHEQUE = _init_exercices()

def get_exercices_by_matiere(matiere):
    """Récupérer tous les exercices d'une matière (retourne des objets Exercice)"""
    return [ex for ex in EXERCICES_BIBLIOTHEQUE.values() 
            if ex.matiere == matiere and ex.actif]

def get_exercices_by_categorie(matiere, categorie):
    """Récupérer les exercices d'une catégorie pour une matière (retourne des objets Exercice)"""
    return [ex for ex in EXERCICES_BIBLIOTHEQUE.values() 
            if ex.matiere == matiere and ex.categorie == categorie and ex.actif]

def get_exercice_by_id(exercice_id):
    """Récupérer un exercice par son ID (retourne un objet Exercice)"""
    return EXERCICES_BIBLIOTHEQUE.get(exercice_id)

def get_exercices_by_niveau(niveau):
    """Récupérer les exercices adaptés à un niveau (retourne des objets Exercice)"""
    return [ex for ex in EXERCICES_BIBLIOTHEQUE.values() 
            if ex.est_compatible_niveau(niveau) and ex.actif]

def get_all_exercices():
    """Récupérer tous les exercices actifs (retourne des objets Exercice)"""
    return [ex for ex in EXERCICES_BIBLIOTHEQUE.values() if ex.actif]

def get_exercices_for_session(exercice_ids):
    """Récupérer les exercices pour une session (retourne des objets Exercice)"""
    return [get_exercice_by_id(eid) for eid in exercice_ids if get_exercice_by_id(eid)]

def get_exercices_dict_by_matiere(matiere):
    """Récupérer les exercices d'une matière sous forme de dictionnaires (pour JSON)"""
    return [ex.to_json() for ex in get_exercices_by_matiere(matiere)]

def get_exercices_dict_by_categorie(matiere, categorie):
    """Récupérer les exercices d'une catégorie sous forme de dictionnaires (pour JSON)"""
    return [ex.to_json() for ex in get_exercices_by_categorie(matiere, categorie)]

def get_exercice_dict_by_id(exercice_id):
    """Récupérer un exercice par son ID sous forme de dictionnaire (pour JSON)"""
    exercice = get_exercice_by_id(exercice_id)
    return exercice.to_json() if exercice else None

