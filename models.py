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
                 contenu_exercices, nombre_exercices=5, duree_estimee=None, duree_minutes=None):
        self.enfant_id = enfant_id
        self.parent_id = parent_id
        self.titre = titre
        self.description = description
        self.matiere = matiere  # Math, Français, Anglais
        self.contenu_exercices = contenu_exercices  # Liste ou JSON
        self.nombre_exercices = nombre_exercices
        self.duree_estimee = duree_estimee
        self.duree_minutes = duree_minutes  # Durée en minutes fixée par le parent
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
            'duree_minutes': self.duree_minutes,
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
        session.duree_minutes = data.get('duree_minutes')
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


class Exercice:
    """Modèle pour les exercices (méthodes, jeux, leçons)"""
    
    def __init__(self, id_exercice, type_exercice, categorie, matiere, nom, description, 
                 niveau, url, icone='book', couleur='#667eea', actif=True, **kwargs):
        self.id = id_exercice
        self.type = type_exercice  # methode, jeu, lecon
        self.categorie = categorie  # methodes, jeux, lecons
        self.matiere = matiere  # Math, Français, Anglais
        self.nom = nom
        self.description = description
        self.niveau = niveau if isinstance(niveau, list) else [niveau]  # Liste de niveaux
        self.url = url
        self.icone = icone
        self.couleur = couleur
        self.actif = actif
        
        # Propriétés spécifiques selon le type
        self.methode_id = kwargs.get('methode_id', None)  # Pour les méthodes math
        self.lecon_numero = kwargs.get('lecon_numero', None)  # Pour les leçons
        
        # Métadonnées
        self.date_creation = datetime.utcnow()
        self.date_modification = datetime.utcnow()
    
    def to_dict(self):
        """Convertir en dictionnaire"""
        return {
            'id': self.id,
            'type': self.type,
            'categorie': self.categorie,
            'matiere': self.matiere,
            'nom': self.nom,
            'description': self.description,
            'niveau': self.niveau,
            'url': self.url,
            'icone': self.icone,
            'couleur': self.couleur,
            'actif': self.actif,
            'methode_id': self.methode_id,
            'lecon_numero': self.lecon_numero,
            'date_creation': self.date_creation,
            'date_modification': self.date_modification
        }
    
    def to_json(self):
        """Convertir en JSON (sans les dates pour compatibilité)"""
        return {
            'id': self.id,
            'type': self.type,
            'categorie': self.categorie,
            'matiere': self.matiere,
            'nom': self.nom,
            'description': self.description,
            'niveau': self.niveau,
            'url': self.url,
            'icone': self.icone,
            'couleur': self.couleur,
            'actif': self.actif,
            'methode_id': self.methode_id,
            'lecon_numero': self.lecon_numero
        }
    
    @staticmethod
    def from_dict(data):
        """Créer depuis un dictionnaire"""
        exercice = Exercice.__new__(Exercice)
        exercice.id = data.get('id')
        exercice.type = data.get('type')
        exercice.categorie = data.get('categorie')
        exercice.matiere = data.get('matiere')
        exercice.nom = data.get('nom')
        exercice.description = data.get('description')
        exercice.niveau = data.get('niveau', [])
        exercice.url = data.get('url')
        exercice.icone = data.get('icone', 'book')
        exercice.couleur = data.get('couleur', '#667eea')
        exercice.actif = data.get('actif', True)
        exercice.methode_id = data.get('methode_id')
        exercice.lecon_numero = data.get('lecon_numero')
        exercice.date_creation = data.get('date_creation', datetime.utcnow())
        exercice.date_modification = data.get('date_modification', datetime.utcnow())
        return exercice
    
    def est_compatible_niveau(self, niveau):
        """Vérifier si l'exercice est compatible avec un niveau"""
        return niveau in self.niveau
    
    def est_actif(self):
        """Vérifier si l'exercice est actif"""
        return self.actif
    
    def __repr__(self):
        return f"<Exercice {self.id}: {self.nom} ({self.matiere})>"

