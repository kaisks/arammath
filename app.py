#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Application Web Aram - Méthodes d'Addition
"""

from flask import Flask, render_template, request, jsonify, session as flask_session, redirect, url_for, flash
from flask_pymongo import PyMongo
from bson import ObjectId
import random
import json
import os
from datetime import datetime
from functools import wraps

# Charger les variables d'environnement depuis .env
try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    # python-dotenv n'est pas installé, ce n'est pas grave
    pass

# Import optionnel d'Anthropic
try:
    from anthropic import Anthropic
    ANTHROPIC_AVAILABLE = True
except ImportError:
    ANTHROPIC_AVAILABLE = False
    Anthropic = None

app = Flask(__name__)
app.secret_key = 'aram_math_secret_key_2024'

# Configuration MongoDB
mongo_uri = os.getenv('MONGO_URI', 'mongodb://localhost:27017/')
app.config["MONGO_URI"] = os.getenv('MONGO_URI', 'mongodb://localhost:27017/aram_ma')
mongo = PyMongo(app)
db = mongo.db

# Importer les modèles
from models import Parent, Enfant, Session, ContenuSession, Lecon

# Importer les guard rails pour le chatbot
try:
    from chatbot_guardrails import (
        apply_guardrails,
        sanitize_message,
        check_blocked_content,
        check_adult_keywords,
        validate_history,
        sanitize_response,
        enhance_system_prompt
    )
    GUARDRAILS_AVAILABLE = True
except ImportError:
    GUARDRAILS_AVAILABLE = False
    print("⚠️  Module chatbot_guardrails non disponible")

class AramMath:
    def __init__(self):
        self.nom_enfant = ""
        self.score = 0
        self.nb_exercices = 0
    
    def complement_a_10(self, a, b):
        """Méthode du complément à 10"""
        resultat = a + b
        
        # Pour les nombres > 10, on travaille avec les unités
        if a >= 10 or b >= 10:
            a_unites = a % 10
            b_unites = b % 10
            complement = 10 - a_unites
            
            if b_unites >= complement:
                dizaine_a = (a // 10) * 10
                nouvelle_dizaine = dizaine_a + 10
                reste = b_unites - complement
                
                return {
                    'methode': 'Complément à 10',
                    'calcul': f"{a} + {b}",
                    'etapes': [
                        f"Étape 1 : Je regarde les unités de {a} : {a_unites}",
                        f"Étape 2 : Complément de {a_unites} à 10 = {complement}",
                        f"Étape 3 : {a} + {complement} = {nouvelle_dizaine}",
                        f"Étape 4 : Il reste {reste} unités à ajouter",
                        f"Étape 5 : {nouvelle_dizaine} + {reste} = {resultat}"
                    ],
                    'resultat': resultat,
                    'message_aram': "Complément à 10 avec dizaines ! ✨"
                }
        
        # Pour les petits nombres (< 10)
        a = min(a, 9)
        b = min(b, 9)
        complement = 10 - a
        return {
            'methode': 'Complément à 10',
            'calcul': f"{a} + {b}",
            'etapes': [
                f"Étape 1 : Je cherche le complément de {a} à 10",
                f"Étape 2 : Le complément de {a} à 10 est {complement}",
                f"Étape 3 : {a} + {b} = {a} + {complement} + {b - complement}",
                f"Étape 4 : = 10 + {b - complement}",
                f"Étape 5 : = {a + b}"
            ],
            'resultat': a + b,
            'message_aram': "Complément à 10 ! ✨"
        }
    
    def methode_double(self, a, b):
        """Méthode du double"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)
        
        if a == b:
            return {
                'methode': 'Double',
                'calcul': f"{a} + {b}",
                'etapes': [
                    f"Étape 1 : J'ai deux fois le même nombre",
                    f"Étape 2 : {a} + {b} = 2 × {a}",
                    f"Étape 3 : 2 × {a} = {a * 2}"
                ],
                'resultat': a * 2,
                'message_aram': "Double ! 🔄"
            }
        else:
            plus_petit = min(a, b)
            plus_grand = max(a, b)
            difference = plus_grand - plus_petit
            return {
                'methode': 'Double',
                'calcul': f"{a} + {b}",
                'etapes': [
                    f"Étape 1 : Je cherche le double du plus petit",
                    f"Étape 2 : Double de {plus_petit} = {2 * plus_petit}",
                    f"Étape 3 : Je calcule la différence : {plus_grand} - {plus_petit} = {difference}",
                    f"Étape 4 : J'ajoute la différence : {2 * plus_petit} + {difference} = {a + b}",
                    f"Étape 5 : {plus_grand} + {plus_petit} = {a + b}"
                ],
                'resultat': a + b,
                'message_aram': "Double ! 🔄"
            }
    
    def decomposition(self, a, b):
        """Méthode de décomposition"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)

        # Pour les nombres <= 9, on utilise la décomposition avec le plus petit
        plus_petit = min(a, b)
        plus_grand = max(a, b)
        resultat = a + b
        
        # Créer la séquence de comptage
        sequence = []
        for i in range(plus_petit, resultat + 1):
            sequence.append(str(i))
        
        return {
            'methode': 'Décomposition',
            'calcul': f"{a} + {b}",
            'etapes': [
                f"Étape 1 : Je décompose avec le plus petit",
                f"Étape 2 : Je compte sur mes doigts : {', '.join(sequence)}",
                f"Étape 3 : {plus_grand} + {plus_petit} = {resultat}"
            ],
            'resultat': resultat,
            'message_aram': "Décomposition ! 🧩"
        }
    
    def double_superieur(self, a, b):
        """Méthode du double supérieur"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)
        
        plus_grand = max(a, b)
        plus_petit = min(a, b)
        
        return {
            'methode': 'Double Supérieur',
            'calcul': f"{a} + {b}",
            'etapes': [
                f"Étape 1 : Je trouve le plus grand : {plus_grand}",
                f"Étape 2 : Je calcule le double : 2 × {plus_grand} = {2 * plus_grand}",
                f"Étape 3 : Je soustrais la différence : {2 * plus_grand} - {plus_grand - plus_petit}",
                f"Étape 4 : = {2 * plus_grand - (plus_grand - plus_petit)}",
                f"Étape 5 : = {a + b}"
            ],
            'resultat': a + b,
            'message_aram': "Double supérieur ! ⭐"
        }
    
    def addition_dizaine(self, nombre):
        """Méthode pour compléter à la dizaine"""
        # Calculer combien il faut ajouter pour atteindre la dizaine suivante
        dizaine_suivante = ((nombre // 10) + 1) * 10
        complement = dizaine_suivante - nombre
        
        return {
            'methode': 'Addition à la Dizaine',
            'calcul': f"{nombre} + ? = {dizaine_suivante}",
            'etapes': [
                f"Étape 1 : Je regarde le nombre : {nombre}",
                f"Étape 2 : Je trouve la dizaine suivante : {dizaine_suivante}",
                f"Étape 3 : Je calcule la différence : {dizaine_suivante} - {nombre} = {complement}",
                f"Étape 4 : {nombre} + {complement} = {dizaine_suivante}",
                f"Étape 5 : Le complément est {complement}"
            ],
            'resultat': complement,
            'message_aram': "Parfait ! Tu maîtrises l'addition à la dizaine ! 🔢"
        }
    
    def methode_des_doubles(self, nombre):
        """Méthode des doubles pour doubler un nombre"""
        # Décomposer le nombre en dizaines et unités
        dizaines = (nombre // 10) * 10
        unites = nombre % 10
        
        # Calculer les doubles
        double_dizaines = dizaines * 2
        double_unites = unites * 2
        resultat = nombre * 2
        
        return {
            'methode': 'Méthode des Doubles',
            'calcul': f"{nombre} + {nombre} = ?",
            'etapes': [
                f"Étape 1 : Je décompose {nombre} en dizaines et unités",
                f"{nombre} = {dizaines} + {unites}",
                f"Étape 2 : Je double chaque partie",
                f"{dizaines} → {double_dizaines}",
                f"{unites} → {double_unites}",
                f"Étape 3 : J'additionne les doubles",
                f"{double_dizaines} + {double_unites} = {resultat}"
            ],
            'resultat': resultat,
            'decomposition': {
                'nombre': nombre,
                'dizaines': dizaines,
                'unites': unites,
                'double_dizaines': double_dizaines,
                'double_unites': double_unites
            },
            'message_aram': "Super ! Tu maîtrises la méthode des doubles ! 🔄🔄"
        }

class AramFrancais:
    def __init__(self):
        self.nom_enfant = ""
        self.score = 0
        self.nb_exercices = 0
    
    
    def poeme_rentree(self):
        """Méthode pour réciter le poème de rentrée"""
        poeme = """🌟 Quelle belle rentrée ! 🌟

Youpi, c'est enfin la rentrée,
Les élèves sont arrivés.

Un beau cartable sur le dos,
Tous se pressent sous le préau.

Déjà, la directrice attend
Que les enfants fassent un rang.

Les parents restent dans la cour,
Sagement, chacun attend son tour.

Youpi, cela va démarrer !

📚 Un poème MSF 📚"""
        
        return {
            'methode': '🎭 Poème de Rentrée 🎭',
            'exercice': 'Récite le magnifique poème "Quelle belle rentrée !"',
            'etapes': [
                "📖 Étape 1 : Je lis le titre avec émotion",
                "🎯 Étape 2 : Je récite chaque vers en respectant le rythme",
                "🎵 Étape 3 : Je fais attention aux rimes (rentrée/arrivés, dos/préau, etc.)",
                "🎭 Étape 4 : Je m'exprime avec joie et enthousiasme",
                "✨ Étape 5 : Je termine par la signature du poème"
            ],
            'resultat': poeme,
            'message_aram': "Bravo ! Tu récites comme un vrai poète ! 🎭✨"
        }
    
    def complement_a_10(self, a, b):
        """Méthode du complément à 10"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)
        
        complement = 10 - a
        return {
            'methode': 'Complément à 10',
            'calcul': f"{a} + {b}",
            'etapes': [
                f"Étape 1 : Je cherche le complément de {a} à 10",
                f"Étape 2 : Le complément de {a} à 10 est {complement}",
                f"Étape 3 : {a} + {b} = {a} + {complement} + {b - complement}",
                f"Étape 4 : = 10 + {b - complement}",
                f"Étape 5 : = {a + b}"
            ],
            'resultat': a + b,
            'message_aram': "Complément à 10 ! ✨"
        }
    
    def methode_double(self, a, b):
        """Méthode du double"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)
        
        if a == b:
            return {
                'methode': 'Double',
                'calcul': f"{a} + {b}",
                'etapes': [
                    f"Étape 1 : J'ai deux fois le même nombre",
                    f"Étape 2 : {a} + {b} = 2 × {a}",
                    f"Étape 3 : 2 × {a} = {a * 2}"
                ],
                'resultat': a * 2,
                'message_aram': "Double ! 🔄"
            }
        else:
            plus_petit = min(a, b)
            plus_grand = max(a, b)
            difference = plus_grand - plus_petit
            return {
                'methode': 'Double',
                'calcul': f"{a} + {b}",
                'etapes': [
                    f"Étape 1 : Je cherche le double du plus petit",
                    f"Étape 2 : Double de {plus_petit} = {2 * plus_petit}",
                    f"Étape 3 : Je calcule la différence : {plus_grand} - {plus_petit} = {difference}",
                    f"Étape 4 : J'ajoute la différence : {2 * plus_petit} + {difference} = {a + b}",
                    f"Étape 5 : {plus_grand} + {plus_petit} = {a + b}"
                ],
                'resultat': a + b,
                'message_aram': "Double ! 🔄"
            }
    
    def decomposition(self, a, b):
        """Méthode de décomposition"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)

        # Pour les nombres <= 9, on utilise la décomposition avec le plus petit
        plus_petit = min(a, b)
        plus_grand = max(a, b)
        resultat = a + b
        
        # Créer la séquence de comptage
        sequence = []
        for i in range(plus_petit, resultat + 1):
            sequence.append(str(i))
        
        return {
            'methode': 'Décomposition',
            'calcul': f"{a} + {b}",
            'etapes': [
                f"Étape 1 : Je décompose avec le plus petit",
                f"Étape 2 : Je compte sur mes doigts : {', '.join(sequence)}",
                f"Étape 3 : {plus_grand} + {plus_petit} = {resultat}"
            ],
            'resultat': resultat,
            'message_aram': "Décomposition ! 🧩"
        }
    
    def double_superieur(self, a, b):
        """Méthode du double supérieur"""
        # S'assurer que les nombres ne dépassent pas 10
        a = min(a, 9)
        b = min(b, 9)
        
        plus_grand = max(a, b)
        plus_petit = min(a, b)
        
        return {
            'methode': 'Double Supérieur',
            'calcul': f"{a} + {b}",
            'etapes': [
                f"Étape 1 : Je trouve le plus grand : {plus_grand}",
                f"Étape 2 : Je calcule le double : 2 × {plus_grand} = {2 * plus_grand}",
                f"Étape 3 : Je soustrais la différence : {2 * plus_grand} - {plus_grand - plus_petit}",
                f"Étape 4 : = {2 * plus_grand - (plus_grand - plus_petit)}",
                f"Étape 5 : = {a + b}"
            ],
            'resultat': a + b,
            'message_aram': "Double supérieur ! ⭐"
        }
    
    def addition_dizaine(self, nombre):
        """Méthode pour compléter à la dizaine"""
        # Calculer combien il faut ajouter pour atteindre la dizaine suivante
        dizaine_suivante = ((nombre // 10) + 1) * 10
        complement = dizaine_suivante - nombre
        
        return {
            'methode': 'Addition à la Dizaine',
            'calcul': f"{nombre} + ? = {dizaine_suivante}",
            'etapes': [
                f"Étape 1 : Je regarde le nombre : {nombre}",
                f"Étape 2 : Je trouve la dizaine suivante : {dizaine_suivante}",
                f"Étape 3 : Je calcule la différence : {dizaine_suivante} - {nombre} = {complement}",
                f"Étape 4 : {nombre} + {complement} = {dizaine_suivante}",
                f"Étape 5 : Le complément est {complement}"
            ],
            'resultat': complement,
            'message_aram': "Parfait ! Tu maîtrises l'addition à la dizaine ! 🔢"
        }

# Instances globales d'Aram
aram = AramMath()
aram_francais = AramFrancais()

# Initialisation du client Anthropic Claude
anthropic_client = None
if ANTHROPIC_AVAILABLE and os.getenv('ANTHROPIC_API_KEY'):
    try:
        anthropic_client = Anthropic(api_key=os.getenv('ANTHROPIC_API_KEY'))
    except Exception as e:
        print(f"Erreur lors de l'initialisation du client Anthropic: {e}")

@app.route('/')
def index():
    """Page d'accueil"""
    return render_template('index.html')

@app.route('/presentation')
def presentation():
    """Page de présentation d'Aram"""
    return render_template('presentation.html')

@app.route('/methodes')
def methodes():
    """Page des méthodes d'addition"""
    return render_template('methodes.html')

@app.route('/jeu')
def jeu():
    """Page du jeu avec Aram"""
    return render_template('jeu.html')

@app.route('/devoirs')
def devoirs():
    """Page des devoirs du jour"""
    return render_template('devoirs.html')

@app.route('/francais')
def francais():
    """Page des méthodes de français"""
    return render_template('francais.html')

@app.route('/anglais')
def anglais():
    """Page des méthodes d'anglais"""
    return render_template('anglais.html')

@app.route('/chat')
def chat():
    """Page du chatbot Aram"""
    return render_template('chat.html')

@app.route('/pas-touche')
def pas_touche():
    """Page du jeu Pas Touché"""
    return render_template('pas_touche.html')

@app.route('/api/methode/<int:methode_id>')
def api_methode(methode_id):
    """API pour obtenir une méthode"""
    if methode_id == 5:
        # Addition à la Dizaine - générer un nombre aléatoire
        nombre = random.randint(20, 90)
        result = aram.addition_dizaine(nombre)
    elif methode_id == 6:
        # Méthode des Doubles - générer un nombre aléatoire
        nombre = random.randint(12, 45)
        result = aram.methode_des_doubles(nombre)
    elif methode_id == 7:
        # Moitié - générer un nombre pair aléatoire
        nombre = random.choice([20, 24, 30, 36, 40, 48, 50, 60])
        moitie = nombre // 2
        dizaines = (nombre // 10) * 10
        unites = nombre % 10
        result = {
            'methode': 'Moitié',
            'message_aram': f'Je vais te montrer comment trouver la moitié de {nombre} ! ✂️',
            'calcul': f'Moitié de {nombre} = ?',
            'resultat': moitie,
            'etapes': [
                f'Étape 1 : Je décompose {nombre} en deux parties plus faciles',
                f'{nombre} = {dizaines} + {unites}',
                f'Étape 2 : Je calcule la moitié de chaque partie',
                f'Moitié de {dizaines} = {dizaines // 2}',
                f'Moitié de {unites} = {unites // 2}',
                f'Étape 3 : J\'additionne les deux moitiés',
                f'{dizaines // 2} + {unites // 2} = {moitie}'
            ]
        }
    else:
        # Exemples adaptés pour un enfant de 8 ans (nombres <= 9)
        exemples = [
            (7, 8),   # Complément à 10
            (6, 6),   # Double
            (8, 7),   # Décomposition
            (9, 6)    # Double supérieur
        ]
        
        if methode_id < 1 or methode_id > 4:
            return jsonify({'error': 'Méthode non trouvée'}), 404
            
        a, b = exemples[methode_id - 1]
        
        if methode_id == 1:
            result = aram.complement_a_10(a, b)
        elif methode_id == 2:
            result = aram.methode_double(a, b)
        elif methode_id == 3:
            result = aram.decomposition(a, b)
        elif methode_id == 4:
            result = aram.double_superieur(a, b)
    
    return jsonify(result)

@app.route('/api/exercice')
def api_exercice():
    """API pour générer un exercice"""
    # b est toujours une unité (1-9)
    b = random.randint(1, 9)
    
    # a varie selon le niveau :
    # 30% petits nombres (1-9)
    # 40% dizaines (10-99)
    # 30% centaines (100-999)
    choix = random.randint(1, 10)
    
    if choix <= 3:
        # Petits nombres (1-9)
        a = random.randint(1, 9)
    elif choix <= 7:
        # Dizaines (10-99)
        a = random.randint(10, 99)
    else:
        # Centaines (100-999)
        a = random.randint(100, 999)
    
    return jsonify({
        'calcul': f"{a} + {b}",
        'a': a,
        'b': b,
        'resultat': a + b
    })

@app.route('/api/verifier', methods=['POST'])
def api_verifier():
    """API pour vérifier une réponse"""
    data = request.json
    reponse = int(data.get('reponse', 0))
    resultat_attendu = int(data.get('resultat_attendu', 0))
    
    if reponse == resultat_attendu:
        return jsonify({
            'correct': True,
            'message': "🎉 Aram dit : 'BRAVO !' 🎉",
            'message_aram': "Tu es doué ! 🌟"
        })
    else:
        return jsonify({
            'correct': False,
            'message': f"Aram dit : 'Non ! Réponse : {resultat_attendu}'",
            'message_aram': "Essaie encore ! 💪"
        })

@app.route('/api/methode-exercice', methods=['POST'])
def api_methode_exercice():
    """API pour appliquer une méthode à un exercice"""
    data = request.json
    a = int(data.get('a', 0))
    b = int(data.get('b', 0))
    methode_id = int(data.get('methode', 1))
    
    if methode_id == 1:
        result = aram.complement_a_10(a, b)
    elif methode_id == 2:
        result = aram.methode_double(a, b)
    elif methode_id == 3:
        result = aram.decomposition(a, b)
    elif methode_id == 4:
        result = aram.double_superieur(a, b)
    elif methode_id == 5:
        # Pour l'addition à la dizaine, on utilise le nombre a comme base
        result = aram.addition_dizaine(a)
    elif methode_id == 6:
        # Pour la méthode des doubles, on utilise le nombre a comme base
        result = aram.methode_des_doubles(a)
    else:
        return jsonify({'error': 'Méthode non trouvée'}), 404
    
    return jsonify(result)

@app.route('/api/score', methods=['POST'])
def api_score():
    """API pour mettre à jour le score"""
    data = request.json
    action = data.get('action', 'increment')
    
    if action == 'increment':
        aram.score += 1
        aram.nb_exercices += 1
    elif action == 'reset':
        aram.score = 0
        aram.nb_exercices = 0
    
    return jsonify({
        'score': aram.score,
        'nb_exercices': aram.nb_exercices
    })

# Routes API pour le français
@app.route('/api/methode-francais/<int:methode_id>')
def api_methode_francais(methode_id):
    """API pour obtenir une méthode de français"""
    if methode_id == 5:
        # Poème de rentrée
        result = aram_francais.poeme_rentree()
    else:
        return jsonify({'error': 'Méthode de français non trouvée'}), 404
    
    return jsonify(result)

@app.route('/api/exercice-francais', methods=['POST'])
def api_exercice_francais():
    """API pour générer un exercice de français"""
    data = request.json
    methode_id = int(data.get('methode', 5))
    
    if methode_id == 5:
        # Poème de rentrée
        result = aram_francais.poeme_rentree()
    else:
        return jsonify({'error': 'Méthode de français non trouvée'}), 404
    
    return jsonify(result)

def _api_chat_internal(has_adult_keywords=False, _validated_message=None, _validated_history=None):
    """API pour le chatbot Claude avec guard rails de sécurité (fonction interne)"""
    if not anthropic_client:
        return jsonify({
            'error': 'API Claude non configurée. Veuillez définir ANTHROPIC_API_KEY dans les variables d\'environnement.',
            'message': "Désolé, je ne peux pas répondre pour le moment. Contacte un adulte pour configurer l'API."
        }), 503
    
    # Utiliser les données validées des guard rails si disponibles, sinon utiliser request.json
    if _validated_message is not None and _validated_history is not None:
        message = _validated_message
        conversation_history = _validated_history
    else:
        # Appliquer les guard rails manuellement si le module n'est pas disponible
        data = request.json or {}
        message = data.get('message', '')
        conversation_history = data.get('history', [])
        
        if not GUARDRAILS_AVAILABLE:
            if not message or len(message) > 500:
                return jsonify({'error': 'Message invalide'}), 400
            message = message.strip()[:500]
            conversation_history = conversation_history[:20] if isinstance(conversation_history, list) else []
        else:
            # Si les guard rails sont disponibles mais qu'on arrive ici, 
            # c'est qu'ils n'ont pas été appliqués (cas de fallback)
            if not message:
                return jsonify({'error': 'Message vide'}), 400
    
    # Système de prompt adapté aux enfants
    base_system_prompt = """Tu es Aram, un assistant amical et encourageant qui aide les enfants de 6 à 10 ans à apprendre les mathématiques et le français.

Tes caractéristiques :
- Tu parles comme un ami bienveillant, avec un langage simple et adapté aux enfants
- Tu utilises des emojis pour rendre tes réponses plus amusantes
- Tu encourages les enfants dans leurs apprentissages
- Tu expliques les concepts de manière claire et progressive
- Tu aides avec les méthodes d'addition : complément à 10, double, décomposition, double supérieur
- Tu peux aussi aider en français (poèmes, vocabulaire, grammaire simple)
- Tu réponds toujours avec bienveillance et patience
- Si tu ne sais pas quelque chose, tu l'admets simplement
- Tu poses des questions pour mieux comprendre les besoins de l'enfant

Contexte de l'application :
- Cette application apprend les méthodes d'addition aux enfants
- Elle inclut aussi des exercices de français
- L'enfant peut poser des questions sur les méthodes ou demander de l'aide pour faire ses devoirs"""

    # Améliorer le prompt système avec les guard rails
    if GUARDRAILS_AVAILABLE:
        system_prompt = enhance_system_prompt(base_system_prompt, has_adult_keywords)
    else:
        system_prompt = base_system_prompt

    # Construire l'historique de conversation pour Claude
    messages = []
    
    # Ajouter l'historique (maximum 10 derniers messages pour éviter les coûts)
    for msg in conversation_history[-10:]:
        if msg.get('role') == 'user':
            messages.append({
                "role": "user",
                "content": msg.get('content', '')
            })
        elif msg.get('role') == 'assistant':
            messages.append({
                "role": "assistant",
                "content": msg.get('content', '')
            })
    
    # Ajouter le message actuel
    messages.append({
        "role": "user",
        "content": message
    })
    
    try:
        # Appeler l'API Claude
        response = anthropic_client.messages.create(
            model="claude-3-opus-20240229",
            max_tokens=1024,
            system=system_prompt,
            messages=messages
        )
        
        # Extraire la réponse
        assistant_message = ""
        if response.content:
            for content_block in response.content:
                if hasattr(content_block, 'text'):
                    assistant_message += content_block.text
        
        # Appliquer les guard rails sur la réponse
        if GUARDRAILS_AVAILABLE:
            assistant_message = sanitize_response(assistant_message)
        
        return jsonify({
            'message': assistant_message,
            'role': 'assistant'
        })
    
    except Exception as e:
        return jsonify({
            'error': str(e),
            'message': "Oups ! Il y a eu un problème. Peux-tu réessayer ? 😊"
        }), 500

# Appliquer les guard rails si disponibles
if GUARDRAILS_AVAILABLE:
    api_chat = apply_guardrails(_api_chat_internal)
else:
    api_chat = _api_chat_internal

# Enregistrer la route avec la fonction finale
app.route('/api/chat', methods=['POST'])(api_chat)

# ============================================================================
# ROUTE TEMPORAIRE POUR VIDER LA BASE (À SUPPRIMER EN PRODUCTION)
# ============================================================================

@app.route('/admin/vider-base', methods=['POST'])
def vider_base_admin():
    """Route admin pour vider la base de données (TEMPORAIRE)"""
    # Vérifier que c'est bien localhost
    if request.remote_addr not in ['127.0.0.1', 'localhost', '::1']:
        return jsonify({'error': 'Accès refusé'}), 403
    
    collections = ['parents', 'enfants', 'sessions', 'contenus_sessions', 'lecons']
    total = 0
    result = {}
    
    for coll_name in collections:
        coll = db[coll_name]
        count = coll.count_documents({})
        if count > 0:
            deleted = coll.delete_many({}).deleted_count
            total += deleted
            result[coll_name] = deleted
        else:
            result[coll_name] = 0
    
    return jsonify({
        'success': True,
        'total': total,
        'collections': result,
        'message': f'{total} document(s) supprimé(s)'
    })

# ============================================================================
# AUTHENTIFICATION ET GESTION
# ============================================================================

def login_required(f):
    """Décorateur pour protéger les routes nécessitant une authentification"""
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if 'parent_id' not in flask_session:
            flash('Vous devez être connecté pour accéder à cette page.', 'warning')
            return redirect(url_for('login'))
        return f(*args, **kwargs)
    return decorated_function

@app.route('/login', methods=['GET', 'POST'])
def login():
    """Page de connexion parent"""
    if request.method == 'POST':
        email = request.form.get('email', '').strip()
        password = request.form.get('password', '')
        
        # Validation des champs
        if not email:
            flash('Veuillez entrer votre email.', 'danger')
            return render_template('login.html')
        
        if not password:
            flash('Veuillez entrer votre mot de passe.', 'danger')
            return render_template('login.html')
        
        # Chercher le parent dans MongoDB
        parent_data = db.parents.find_one({'email': email})
        
        if parent_data:
            try:
                parent = Parent.from_dict(parent_data)
                
                # Vérifier si le parent est actif
                if not parent.active:
                    flash('Ce compte est désactivé.', 'danger')
                    return render_template('login.html')
                
                # Vérifier le mot de passe
                if parent.check_password(password):
                    flask_session['parent_id'] = str(parent._id)
                    flask_session['parent_email'] = parent.email
                    flask_session['parent_nom'] = parent.prenom
                    flash(f'Bienvenue {parent.prenom} !', 'success')
                    return redirect(url_for('dashboard_parent'))
                else:
                    flash('Email ou mot de passe incorrect.', 'danger')
            except Exception as e:
                print(f"Erreur lors de la connexion: {e}")
                flash('Erreur lors de la connexion. Veuillez réessayer.', 'danger')
        else:
            flash('Email ou mot de passe incorrect.', 'danger')
    
    return render_template('login.html')

@app.route('/register', methods=['GET', 'POST'])
def register():
    """Page d'inscription parent"""
    if request.method == 'POST':
        nom = request.form.get('nom', '').strip()
        prenom = request.form.get('prenom', '').strip()
        email = request.form.get('email', '').strip().lower()
        password = request.form.get('password', '')
        telephone = request.form.get('telephone', '').strip()
        
        # Validation des champs
        if not nom:
            flash('Le nom est obligatoire.', 'danger')
            return render_template('register.html')
        
        if not prenom:
            flash('Le prénom est obligatoire.', 'danger')
            return render_template('register.html')
        
        if not email:
            flash('L\'email est obligatoire.', 'danger')
            return render_template('register.html')
        
        if not password:
            flash('Le mot de passe est obligatoire.', 'danger')
            return render_template('register.html')
        
        if len(password) < 6:
            flash('Le mot de passe doit contenir au moins 6 caractères.', 'danger')
            return render_template('register.html')
        
        # Vérifier si l'email existe déjà
        if db.parents.find_one({'email': email}):
            flash('Cet email est déjà utilisé.', 'danger')
            return render_template('register.html')
        
        # Créer le parent
        try:
            parent = Parent(nom, prenom, email, password, telephone)
            result = db.parents.insert_one(parent.to_dict())
            
            if result.inserted_id:
                flash('Compte créé avec succès ! Connectez-vous maintenant.', 'success')
                return redirect(url_for('login'))
            else:
                flash('Erreur lors de la création du compte.', 'danger')
        except Exception as e:
            print(f"Erreur lors de la création du compte: {e}")
            flash('Erreur lors de la création du compte. Veuillez réessayer.', 'danger')
    
    return render_template('register.html')

@app.route('/logout')
def logout():
    """Déconnexion"""
    flask_session.clear()
    flash('Vous avez été déconnecté.', 'info')
    return redirect(url_for('index'))

@app.route('/dashboard/parent')
@login_required
def dashboard_parent():
    """Dashboard parent"""
    parent_id = flask_session.get('parent_id')
    
    # Récupérer les enfants du parent
    enfants = list(db.enfants.find({'parent_id': parent_id}))
    
    # Récupérer les sessions
    sessions = list(db.sessions.find({'parent_id': parent_id}).sort('date_creation', -1).limit(10))
    
    # Statistiques
    nb_enfants = len(enfants)
    nb_sessions = len(sessions)
    nb_sessions_terminees = len([s for s in sessions if s.get('statut') == 'terminee'])
    
    return render_template('dashboard_parent.html', 
                         enfants=enfants, 
                         sessions=sessions,
                         nb_enfants=nb_enfants,
                         nb_sessions=nb_sessions,
                         nb_sessions_terminees=nb_sessions_terminees)

@app.route('/enfants/create', methods=['GET', 'POST'])
@login_required
def enfant_create():
    """Créer un enfant"""
    parent_id = flask_session.get('parent_id')
    
    if request.method == 'POST':
        nom = request.form.get('nom')
        prenom = request.form.get('prenom')
        age = int(request.form.get('age'))
        niveau = request.form.get('niveau')
        avatar = request.form.get('avatar', 'robot')
        
        enfant = Enfant(parent_id, nom, prenom, age, niveau, avatar)
        result = db.enfants.insert_one(enfant.to_dict())
        
        if result.inserted_id:
            flash(f'Enfant {prenom} créé avec succès !', 'success')
            return redirect(url_for('dashboard_parent'))
        else:
            flash('Erreur lors de la création de l\'enfant.', 'danger')
    
    niveaux = ['CP', 'CE1', 'CE2', 'CM1', 'CM2']
    avatars = ['robot', 'robot2', 'robot3']
    return render_template('enfant_create.html', niveaux=niveaux, avatars=avatars)

@app.route('/enfants/<enfant_id>')
@login_required
def enfant_profile(enfant_id):
    """Profil d'un enfant"""
    parent_id = flask_session.get('parent_id')
    
    try:
        # Récupérer l'enfant
        enfant_data = db.enfants.find_one({
            '_id': ObjectId(enfant_id),
            'parent_id': parent_id
        })
        
        if not enfant_data:
            flash('Enfant non trouvé.', 'danger')
            return redirect(url_for('dashboard_parent'))
        
        # Récupérer les sessions de l'enfant
        sessions = list(db.sessions.find({
            'parent_id': parent_id,
            'enfant_id': enfant_id
        }).sort('date_creation', -1))
        
        # Statistiques
        nb_sessions = len(sessions)
        nb_sessions_terminees = len([s for s in sessions if s.get('statut') == 'terminee'])
        
        # Calculer le score total (si disponible dans les sessions)
        score_total = sum([s.get('score', 0) for s in sessions if s.get('score')])
        
        return render_template('enfant_profile.html',
                             enfant=enfant_data,
                             sessions=sessions,
                             nb_sessions=nb_sessions,
                             nb_sessions_terminees=nb_sessions_terminees,
                             score_total=score_total)
    except Exception as e:
        print(f"Erreur lors de la récupération du profil: {e}")
        flash('Erreur lors de la récupération du profil.', 'danger')
        return redirect(url_for('dashboard_parent'))

@app.route('/sessions/create', methods=['GET', 'POST'])
@login_required
def session_create():
    """Créer une session"""
    parent_id = flask_session.get('parent_id')
    
    if request.method == 'POST':
        enfant_id = request.form.get('enfant_id')
        titre = request.form.get('titre')
        description = request.form.get('description')
        matiere = request.form.get('matiere')
        nombre_exercices = int(request.form.get('nombre_exercices', 5))
        lecon_id = request.form.get('lecon_id')  # Récupérer la leçon sélectionnée
        
        # Construire le contenu des exercices
        contenu_data = {
            'type': 'math_addition' if matiere == 'Math' else 'francais' if matiere == 'Français' else 'anglais',
            'niveau': request.form.get('niveau'),
            'nombre': nombre_exercices
        }
        
        # Si une leçon est sélectionnée, l'ajouter
        if lecon_id:
            try:
                lecon_data = db.lecons.find_one({'_id': ObjectId(lecon_id)})
                if lecon_data:
                    contenu_data['lecon_id'] = lecon_id
                    contenu_data['lecon_numero'] = lecon_data.get('numero')
                    contenu_data['lecon_titre'] = lecon_data.get('titre')
            except:
                pass  # Si l'ObjectId est invalide, on ignore
        
        contenu_exercices = json.dumps(contenu_data)
        
        session = Session(enfant_id, parent_id, titre, description, matiere, 
                         contenu_exercices, nombre_exercices)
        result = db.sessions.insert_one(session.to_dict())
        
        if result.inserted_id:
            flash('Session créée avec succès !', 'success')
            return redirect(url_for('dashboard_parent'))
        else:
            flash('Erreur lors de la création de la session.', 'danger')
    
    # Récupérer les enfants du parent
    enfants = list(db.enfants.find({'parent_id': parent_id}))
    matieres = ['Math', 'Français', 'Anglais']
    niveaux = ['CP', 'CE1', 'CE2', 'CM1', 'CM2']
    
    # Récupérer les leçons disponibles
    lecons = list(db.lecons.find({'active': True}).sort('numero', 1))
    lecons = convert_objectid_to_str(lecons)
    
    return render_template('session_create.html', 
                         enfants=enfants, 
                         matieres=matieres, 
                         niveaux=niveaux,
                         lecons=lecons)

def convert_objectid_to_str(obj):
    """Convertit les ObjectId en string pour la sérialisation JSON"""
    if isinstance(obj, list):
        return [convert_objectid_to_str(item) for item in obj]
    elif isinstance(obj, dict):
        result = {}
        for key, value in obj.items():
            if key == '_id':
                result[key] = str(value)
            else:
                result[key] = convert_objectid_to_str(value)
        return result
    elif hasattr(obj, '__class__') and obj.__class__.__name__ == 'ObjectId':
        return str(obj)
    return obj

@app.route('/api/lecons')
def api_lecons():
    """API pour récupérer toutes les leçons"""
    matiere = request.args.get('matiere', None)
    niveau = request.args.get('niveau', None)
    
    query = {'active': True}
    if matiere:
        query['matiere'] = matiere
    if niveau:
        query['niveau'] = niveau
    
    lecons = list(db.lecons.find(query).sort('numero', 1))
    lecons = convert_objectid_to_str(lecons)
    
    return jsonify({
        'lecons': lecons,
        'count': len(lecons)
    })

@app.route('/api/lecons/<int:numero>')
def api_lecon(numero):
    """API pour récupérer une leçon spécifique"""
    lecon_data = db.lecons.find_one({'numero': numero, 'active': True})
    
    if not lecon_data:
        return jsonify({'error': 'Leçon non trouvée'}), 404
    
    lecon_data = convert_objectid_to_str(lecon_data)
    return jsonify(lecon_data)

if __name__ == '__main__':
    port = int(os.getenv('PORT', 80))
    app.run(debug=True, host='0.0.0.0', port=port)
