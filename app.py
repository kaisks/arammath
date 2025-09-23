#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Application Web Aram - Méthodes d'Addition
"""

from flask import Flask, render_template, request, jsonify, session
import random
import json

app = Flask(__name__)
app.secret_key = 'aram_math_secret_key_2024'

class AramMath:
    def __init__(self):
        self.nom_enfant = ""
        self.score = 0
        self.nb_exercices = 0
    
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
        
        # Décomposer le plus grand en utilisant le plus petit comme base
        if plus_grand == plus_petit:
            # Cas où les nombres sont identiques
            return {
                'methode': 'Décomposition',
                'calcul': f"{a} + {b}",
                'etapes': [
                    f"Étape 1 : Je décompose avec le plus petit",
                    f"Étape 2 : {plus_petit} + {plus_petit} = {resultat}",
                    f"Étape 3 : {a} + {b} = {resultat}"
                ],
                'resultat': resultat,
                'message_aram': "Décomposition ! 🧩"
            }
        else:
            # Décomposer le plus grand en utilisant le plus petit
            difference = plus_grand - plus_petit
            return {
                'methode': 'Décomposition',
                'calcul': f"{a} + {b}",
                'etapes': [
                    f"Étape 1 : Je décompose avec le plus petit",
                    f"Étape 2 : {plus_petit} + {plus_petit} + {difference} = {resultat}",
                    f"Étape 3 : {a} + {b} = {resultat}"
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

# Instance globale d'Aram
aram = AramMath()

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

@app.route('/api/methode/<int:methode_id>')
def api_methode(methode_id):
    """API pour obtenir une méthode"""
    # Exemples adaptés pour un enfant de 8 ans (nombres <= 9)
    exemples = [
        (7, 8),   # Complément à 10
        (6, 6),   # Double
        (8, 7),   # Décomposition
        (9, 6)    # Double supérieur
    ]
    
    a, b = exemples[methode_id - 1]
    
    if methode_id == 1:
        result = aram.complement_a_10(a, b)
    elif methode_id == 2:
        result = aram.methode_double(a, b)
    elif methode_id == 3:
        result = aram.decomposition(a, b)
    elif methode_id == 4:
        result = aram.double_superieur(a, b)
    else:
        return jsonify({'error': 'Méthode non trouvée'}), 404
    
    return jsonify(result)

@app.route('/api/exercice')
def api_exercice():
    """API pour générer un exercice"""
    # Générer des nombres entre 1 et 9 pour un enfant de 8 ans
    a = random.randint(1, 9)
    b = random.randint(1, 9)
    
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

if __name__ == '__main__':
    import os
    port = int(os.environ.get('PORT', 5000))
    debug = os.environ.get('FLASK_ENV') != 'production'
    app.run(host='0.0.0.0', port=port, debug=debug)
