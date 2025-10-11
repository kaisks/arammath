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

if __name__ == '__main__':
    app.run(debug=True, host='0.0.0.0', port=5000)
