#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Modèles MongoDB pour AramMath
"""

from datetime import datetime
import bcrypt
from bson import ObjectId

class Parent:
    """Modèle pour les parents"""
    
    def __init__(self, nom, prenom, email, password, telephone=None):
        self.nom = nom
        self.prenom = prenom
        self.email = email
        self.password_hash = self._hash_password(password)
        self.telephone = telephone
        self.date_creation = datetime.utcnow()
        self.active = True
    
    def _hash_password(self, password):
        """Hacher le mot de passe"""
        if not password:
            raise ValueError("Le mot de passe ne peut pas être vide")
        # Générer le salt et hasher le mot de passe
        salt = bcrypt.gensalt()
        hashed = bcrypt.hashpw(password.encode('utf-8'), salt)
        # Convertir en string pour stockage MongoDB
        return hashed.decode('utf-8')
    
    def check_password(self, password):
        """Vérifier le mot de passe"""
        if not password or not self.password_hash:
            return False
        try:
            # S'assurer que le hash est bien encodé en bytes
            if isinstance(self.password_hash, str):
                hash_bytes = self.password_hash.encode('utf-8')
            else:
                hash_bytes = self.password_hash
            
            # Vérifier le mot de passe
            return bcrypt.checkpw(password.encode('utf-8'), hash_bytes)
        except Exception as e:
            print(f"Erreur lors de la vérification du mot de passe: {e}")
            return False
    
    def to_dict(self):
        """Convertir en dictionnaire"""
        return {
            'nom': self.nom,
            'prenom': self.prenom,
            'email': self.email,
            'password_hash': self.password_hash,
            'telephone': self.telephone,
            'date_creation': self.date_creation,
            'active': self.active
        }
    
    @staticmethod
    def from_dict(data):
        """Créer depuis un dictionnaire"""
        parent = Parent.__new__(Parent)
        parent._id = data.get('_id')
        parent.nom = data.get('nom')
        parent.prenom = data.get('prenom')
        parent.email = data.get('email')
        parent.password_hash = data.get('password_hash')
        parent.telephone = data.get('telephone')
        parent.date_creation = data.get('date_creation')
        parent.active = data.get('active', True)
        return parent


class Enfant:
    """Modèle pour les enfants"""
    
    def __init__(self, parent_id, nom, prenom, age, niveau, avatar='robot'):
        self.parent_id = parent_id
        self.nom = nom
        self.prenom = prenom
        self.age = age
        self.niveau = niveau  # CP, CE1, CE2, CM1, CM2
        self.avatar = avatar
        self.date_creation = datetime.utcnow()
        self.active = True
    
    def to_dict(self):
        """Convertir en dictionnaire"""
        return {
            'parent_id': self.parent_id,
            'nom': self.nom,
            'prenom': self.prenom,
            'age': self.age,
            'niveau': self.niveau,
            'avatar': self.avatar,
            'date_creation': self.date_creation,
            'active': self.active
        }
    
    @staticmethod
    def from_dict(data):
        """Créer depuis un dictionnaire"""
        enfant = Enfant.__new__(Enfant)
        enfant._id = data.get('_id')
        enfant.parent_id = data.get('parent_id')
        enfant.nom = data.get('nom')
        enfant.prenom = data.get('prenom')
        enfant.age = data.get('age')
        enfant.niveau = data.get('niveau')
        enfant.avatar = data.get('avatar', 'robot')
        enfant.date_creation = data.get('date_creation')
        enfant.active = data.get('active', True)
        return enfant


class Session:
    """Modèle pour les sessions d'apprentissage"""
    
    def __init__(self, enfant_id, parent_id, titre, description, matiere, 
                 contenu_exercices, nombre_exercices=5, duree_estimee=None):
        self.enfant_id = enfant_id
        self.parent_id = parent_id
        self.titre = titre
        self.description = description
        self.matiere = matiere  # Math, Français, Anglais
        self.contenu_exercices = contenu_exercices  # Liste ou JSON
        self.nombre_exercices = nombre_exercices
        self.duree_estimee = duree_estimee
        self.statut = 'planifiee'  # planifiee, en_cours, terminee
        self.score = 0
        self.score_max = 0
        self.date_debut = None
        self.date_fin = None
        self.date_creation = datetime.utcnow()
        self.notes_parent = None
        self.valide_par_parent = False
        self.contenus = []  # Liste de ContenuSession
    
    def to_dict(self):
        """Convertir en dictionnaire"""
        return {
            'enfant_id': self.enfant_id,
            'parent_id': self.parent_id,
            'titre': self.titre,
            'description': self.description,
            'matiere': self.matiere,
            'contenu_exercices': self.contenu_exercices,
            'nombre_exercices': self.nombre_exercices,
            'duree_estimee': self.duree_estimee,
            'statut': self.statut,
            'score': self.score,
            'score_max': self.score_max,
            'date_debut': self.date_debut,
            'date_fin': self.date_fin,
            'date_creation': self.date_creation,
            'notes_parent': self.notes_parent,
            'valide_par_parent': self.valide_par_parent,
            'contenus': self.contenus
        }
    
    @staticmethod
    def from_dict(data):
        """Créer depuis un dictionnaire"""
        session = Session.__new__(Session)
        session._id = data.get('_id')
        session.enfant_id = data.get('enfant_id')
        session.parent_id = data.get('parent_id')
        session.titre = data.get('titre')
        session.description = data.get('description')
        session.matiere = data.get('matiere')
        session.contenu_exercices = data.get('contenu_exercices')
        session.nombre_exercices = data.get('nombre_exercices', 5)
        session.duree_estimee = data.get('duree_estimee')
        session.statut = data.get('statut', 'planifiee')
        session.score = data.get('score', 0)
        session.score_max = data.get('score_max', 0)
        session.date_debut = data.get('date_debut')
        session.date_fin = data.get('date_fin')
        session.date_creation = data.get('date_creation')
        session.notes_parent = data.get('notes_parent')
        session.valide_par_parent = data.get('valide_par_parent', False)
        session.contenus = data.get('contenus', [])
        return session


class ContenuSession:
    """Modèle pour le contenu détaillé d'une session"""
    
    def __init__(self, session_id, type_contenu, ordre, titre, description=None, donnees=None):
        self.session_id = session_id
        self.type_contenu = type_contenu  # exercise, methode, jeu
        self.ordre = ordre
        self.titre = titre
        self.description = description
        self.donnees = donnees  # Dict/JSON
        self.complete = False
        self.score = 0
        self.temps_passe = 0  # en secondes
        self.date_completion = None
    
    def to_dict(self):
        """Convertir en dictionnaire"""
        return {
            'session_id': self.session_id,
            'type_contenu': self.type_contenu,
            'ordre': self.ordre,
            'titre': self.titre,
            'description': self.description,
            'donnees': self.donnees,
            'complete': self.complete,
            'score': self.score,
            'temps_passe': self.temps_passe,
            'date_completion': self.date_completion
        }
    
    @staticmethod
    def from_dict(data):
        """Créer depuis un dictionnaire"""
        contenu = ContenuSession.__new__(ContenuSession)
        contenu._id = data.get('_id')
        contenu.session_id = data.get('session_id')
        contenu.type_contenu = data.get('type_contenu')
        contenu.ordre = data.get('ordre')
        contenu.titre = data.get('titre')
        contenu.description = data.get('description')
        contenu.donnees = data.get('donnees')
        contenu.complete = data.get('complete', False)
        contenu.score = data.get('score', 0)
        contenu.temps_passe = data.get('temps_passe', 0)
        contenu.date_completion = data.get('date_completion')
        return contenu


class Lecon:
    """Modèle pour les leçons de français"""
    
    def __init__(self, numero, titre, matiere, niveau, description, contenu, exercices=None):
        self.numero = numero
        self.titre = titre
        self.matiere = matiere  # Français, Math, Anglais
        self.niveau = niveau  # CP, CE1, CE2, CM1, CM2
        self.description = description
        self.contenu = contenu  # HTML ou texte
        self.exercices = exercices or []  # Liste d'exercices
        self.date_creation = datetime.utcnow()
        self.active = True
    
    def to_dict(self):
        """Convertir en dictionnaire"""
        return {
            'numero': self.numero,
            'titre': self.titre,
            'matiere': self.matiere,
            'niveau': self.niveau,
            'description': self.description,
            'contenu': self.contenu,
            'exercices': self.exercices,
            'date_creation': self.date_creation,
            'active': self.active
        }
    
    @staticmethod
    def from_dict(data):
        """Créer depuis un dictionnaire"""
        lecon = Lecon.__new__(Lecon)
        lecon._id = data.get('_id')
        lecon.numero = data.get('numero')
        lecon.titre = data.get('titre')
        lecon.matiere = data.get('matiere')
        lecon.niveau = data.get('niveau')
        lecon.description = data.get('description')
        lecon.contenu = data.get('contenu')
        lecon.exercices = data.get('exercices', [])
        lecon.date_creation = data.get('date_creation')
        lecon.active = data.get('active', True)
        return lecon

