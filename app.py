#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Application Web Aram - Méthodes d'Addition
"""

from flask import Flask, render_template, request, jsonify, session as flask_session, redirect, url_for, flash, make_response
from flask_pymongo import PyMongo
from bson import ObjectId
import random
import json
import os
import base64
from datetime import datetime
from functools import wraps
from urllib import request as urllib_request, error as urllib_error
import ssl
from io import BytesIO
from pymongo.errors import PyMongoError
from authlib.integrations.flask_client import OAuth

# Import reportlab pour génération de PDF
try:
    from reportlab.lib.pagesizes import A4
    from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
    from reportlab.lib.units import cm
    from reportlab.lib import colors
    from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak
    from reportlab.pdfbase import pdfmetrics
    from reportlab.pdfbase.ttfonts import TTFont
    REPORTLAB_AVAILABLE = True
except ImportError:
    REPORTLAB_AVAILABLE = False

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

# OAuth (SSO)
oauth = OAuth(app)

# Configuration MongoDB
DEFAULT_MONGO_URI = "mongodb://localhost:27017/aram_ma?serverSelectionTimeoutMS=2000&connectTimeoutMS=2000"
app.config["MONGO_URI"] = os.getenv("MONGO_URI", DEFAULT_MONGO_URI)
mongo = PyMongo(app)
db = mongo.db

# Configuration Admin
ADMIN_USERNAME = 'aramadmin'
ADMIN_PASSWORD = '2017!2025@site'

# Importer les modèles
from models import Parent, Enfant, Session, ContenuSession, Lecon

# Importer la bibliothèque d'exercices
from exercices_library import (
    EXERCICES_BIBLIOTHEQUE,
    get_exercices_by_matiere,
    get_exercices_by_categorie,
    get_exercice_by_id,
    get_exercices_by_niveau,
    get_all_exercices,
    get_exercices_for_session
)

# Enregistrer le provider OAuth (Google) si configuré via variables d'environnement
GOOGLE_CLIENT_ID = os.getenv("GOOGLE_CLIENT_ID")
GOOGLE_CLIENT_SECRET = os.getenv("GOOGLE_CLIENT_SECRET")
if GOOGLE_CLIENT_ID and GOOGLE_CLIENT_SECRET:
    oauth.register(
        name="google",
        client_id=GOOGLE_CLIENT_ID,
        client_secret=GOOGLE_CLIENT_SECRET,
        server_metadata_url="https://accounts.google.com/.well-known/openid-configuration",
        client_kwargs={"scope": "openid email profile"},
    )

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
    
    def poeme_magie(self, poeme_id):
        """Méthode pour réciter un poème sur la magie"""
        poemes_magie = {
            1: {
                'titre': 'En rêve',
                'auteur': 'Madeleine Ley',
                'poeme': """🌟 En rêve 🌟

En rêve, j'ai trouvé  
Le joli, joli rêve !  
En rêve, j'ai trouvé  
La clochette enchantée  
Qui dit la vérité.

En rêve, j'ai trouvé  
Était-ce bien un rêve ?  
En rêve, j'ai trouvé  
Les miettes semées  
par le petit Poucet !

En rêve, j'ai trouvé  
L'étrange, étrange rêve !  
En rêve, j'ai trouvé  
La citrouille si grosse  
qui se change en carrosse !

Dans mon plus joli rêve,  
Au pied d'un blanc perron,  
J'ai trouvé, Cendrillon,  
ta pantoufle de vair...

📚 Madeleine Ley 📚"""
            },
            2: {
                'titre': 'Le magicien',
                'auteur': 'Richard Seff',
                'poeme': """🌟 Le magicien 🌟

Approchez messieurs-dames  
Entrez sous le grand chapiteau  
Venez voir mon spectacle  
Découvrez un monde nouveau

Vous pourrez voir la voie lactée  
Tomber doucement à vos pieds,  
Et tous les soleils de l'Afrique  
Sortir d'une boîte magique

Avec les revers de ma cape  
Je ferai apparaître un lac  
Puis avec deux ou trois foulards  
Voici des cygnes et des canards

📚 Richard Seff 📚"""
            },
            3: {
                'titre': 'Le magicien',
                'auteur': 'Richard Seff',
                'poeme': """🌟 Le magicien 🌟

À l'intérieur de ce grand cirque  
D'un coup de baguette magique  
Je change l'hiver en printemps  
Je fais la pluie et le beau temps

Plus de mille colombes blanches  
S'envolent soudain de mes manches  
Vous verrez la poule aux œufs d'or  
Et bien d'autres choses encore

Entrez sous le grand chapiteau  
Vous pourrez voir dans mon chapiteau  
Pousser un baobab géant  
En trois secondes seulement

Enfin, le plus extraordinaire,  
Ça personne ne sait le faire  
J'invente une couleur nouvelle  
Et je l'ajoute à l'arc-en-ciel

Approchez Messieurs-Dames  
Approchez Messieurs-Dames

📚 Richard Seff 📚"""
            },
            4: {
                'titre': 'Pour être magicien',
                'auteur': 'Claudine Régnier',
                'poeme': """🌟 Pour être magicien 🌟

Pour être magicien  
Pas besoin de baguette  
de costume à paillettes  
et de turban indien.

Pour être magicien  
pas besoin de bricoles  
de feu de fumerolle  
et de perlimpinpin.

Pour être magicien  
il suffit d'une main  
au fond d'une chaussette  
qui devient marionnette

Il suffit de 5 doigts  
qui parlent par ta voix  
rien de plus rien de moins  
Pour être magicien

📚 Claudine Régnier 📚"""
            },
            5: {
                'titre': 'Le magicien de la vie',
                'auteur': 'Anne-Marie Ragot',
                'poeme': """🌟 Le magicien de la vie 🌟

Si, en été, sur la plage,  
Tu trouves un gros coquillage,  
Garde-le précieusement.

Quand le ciel sera tout gris  
Le matin à ton réveil,  
Porte-le à ton oreille,  
Tu entendras le soleil.

Si tu vois sous le pommier  
Une chenille qui dort,  
Ne va pas la réveiller !

Quand juillet arrivera  
La chenille deviendra  
Un petit papillon d'or.

Si tu rêves de voyage,  
Prends un crayon et dessine.  
Si tu rêves d'amitié,  
Va chercher dans le grenier  
Un vieil album oublié.  
Tu ne vas pas t'ennuyer.

Voici ce qu'un jour m'a dit  
Le magicien de la vie.

📚 Anne-Marie Ragot 📚"""
            },
            6: {
                'titre': 'Les deux sorcières',
                'auteur': 'Corinne Albaut',
                'poeme': """🌟 Les deux sorcières 🌟

Deux sorcières en colère  
Se battaient pour un balai.  
- C'est le mien, dit la première,  
Je le reconnais !

- Pas du tout, répondit l'autre,  
Ce balai n'est pas le vôtre,  
C'est mon balai préféré,  
Il est en poils de sanglier  
Et je tiens à le garder !

Le balai en eut assez,  
Alors soudain il s'envola  
Et les deux sorcières  
Restèrent  
Plantées là !

📚 Corinne Albaut 📚"""
            },
            7: {
                'titre': 'Le sorcier',
                'auteur': 'Maurice Carême',
                'poeme': """🌟 Le sorcier 🌟

S'il prend un oignon sur la table,  
Le voilà changé en boa ;  
Le boa, dès qu'il l'a touché,  
Devient un bouc endimanché ;

Le bouc, un coq de basse-cour,  
Qui chante tout le long du jour ;  
Le coq, un petit éléphant ;  
Cet éléphant, un ver luisant ;

Ce ver luisant, un chien arabe ;  
Ce chien, un oignon sur la table.  
Et tout est à recommencer.  
Triste métier d'être sorcier

📚 Maurice Carême 📚"""
            },
            8: {
                'titre': 'Par les poils de mon balai',
                'auteur': 'Marie Litra',
                'poeme': """🌟 Par les poils de mon balai 🌟

Par les poils de mon balai !  
Jurait, crachait la sorcière.  
Par les poils de mon balai !  
Je te transformerai  
En vieil hibou grincheux !

Tu dormiras au trou,  
Et la nuit, et le jour,  
Tu chanteras : Hou ! Hou !  
Que même la lune, oh, oui !  
En pleurera de rire !

Par les poils de mon balai,  
Un, deux, trois, tu es fait !

📚 Marie Litra 📚"""
            },
            9: {
                'titre': 'Points de chute',
                'auteur': 'Corinne Albaut',
                'poeme': """🌟 Points de chute 🌟

Voyons, se dit la sorcière  
En descendant vers la terre,  
Si j'atterris sur un clocher,  
Je vais me piquer les pieds.

Si j'atterris dans un trou,  
Je vais me casser le cou.  
Si j'atterris dans la rivière,  
Je vais mouiller mon derrière.

Je crois, se dit la sorcière,  
Qu'il vaut mieux rester en l'air !

📚 Corinne Albaut 📚"""
            },
            10: {
                'titre': 'Sortilège',
                'auteur': 'Carl Norac',
                'poeme': """🌟 Sortilège 🌟

Furieuse est la sorcière  
Quand son fameux balai  
Qui - c'est vrai - lui permet  
De voler dans les airs

Refuse obstinément  
D'envoyer en enfer  
La maudite poussière  
De son appartement

📚 Carl Norac 📚"""
            },
            11: {
                'titre': 'Conseils donnés par une sorcière',
                'auteur': 'Jean Tardieu',
                'poeme': """🌟 Conseils donnés par une sorcière 🌟

Retenez-vous de rire  
dans le petit matin !  
N'écoutez pas les arbres  
qui gardent le chemin !

Ne dites votre nom  
à la terre endormie  
qu'après minuit sonné !  
À la neige, à la pluie  
ne tendez pas la main !

N'ouvrez votre fenêtre  
qu'aux petites planètes  
que vous connaissez bien !

Confidence pour confidence :  
vous qui venez me consulter,  
méfiance, méfiance !  
On ne sait pas ce qui peut arriver.

📚 Jean Tardieu 📚"""
            },
            12: {
                'titre': 'Pour devenir une sorcière',
                'auteur': 'Jacqueline Moreau',
                'poeme': """🌟 Pour devenir une sorcière 🌟

À l'école des sorcières  
On apprend les mauvaises manières  
D'abord ne jamais dire pardon  
Être méchant et polisson  
S'amuser de la peur des gens  
Puis détester tous les enfants.

À l'école des sorcières  
On joue dehors dans les cimetières  
D'abord à saute-crapaud  
Ou bien au jeu des gros mots  
Puis on s'habille de noir  
Et l'on ne sort que le soir.

À l'école des sorcières  
On retient des formules entières  
D'abord des mots très rigolos  
Comme « chibernique » et « carlingot »  
Puis de vraies formules magiques  
Et là il faut que l'on s'applique

📚 Jacqueline Moreau 📚"""
            },
            13: {
                'titre': 'Délices d\'Halloween',
                'auteur': 'Françoise Bobe',
                'poeme': """🌟 Délices d'Halloween 🌟

La sorcière Augustine  
Prépare pour Halloween  
Une pâte à bonbons  
Dans son grand chaudron.

Elle y met des aubergines,  
Du poivre, des cornichons,  
Quatre mandarines,  
Trois beaux potirons,  
Des fleurs d'aubépine  
Et deux limaçons.

Les cousines de la sorcière Augustine  
Adorent les bonbons ratatouille  
À la sauce citrouille !

📚 Françoise Bobe 📚"""
            },
            14: {
                'titre': 'C\'est Halloween',
                'auteur': 'Pascal Genneret',
                'poeme': """🌟 C'est Halloween 🌟

Gentil squelette,  
Viens faire la fête !  
Monstre bizarre,  
Sors de l'armoire !

Petite citrouille,  
N'aie pas la trouille !  
Affreux vampire,  
Tu nous fais rire !

Charmante sorcière,  
Range ta soupière !  
Joli fantôme,  
Taquine les gnomes !

C'est Halloween  
Pour les coquines,  
Les diablotins,  
Tous les copains !

📚 Pascal Genneret 📚"""
            },
            15: {
                'titre': 'Drôles de monstres',
                'auteur': 'Régis Pontfort',
                'poeme': """🌟 Drôles de monstres 🌟

Il y a dans ma maison  
Un drôle de dragon  
Il y a dans mon placard  
Un drôle de chat noir

Il y a dans le grenier  
Un drôle de sorcier  
Il y a dans le cagibi  
Une drôle de chauve-souris

Et dans le canapé  
Ma drôle de mémé

📚 Régis Pontfort 📚"""
            },
            16: {
                'titre': 'L\'ogre',
                'auteur': 'Maurice Carême',
                'poeme': """🌟 L'ogre 🌟

J'ai mangé un œuf  
Deux langues de bœuf  
Trois rôts de mouton,  
Quatre gros jambons,

Cinq rognons de veau,  
Six couples d'oiseaux,  
Sept immenses tartes,  
Huit filets de carpe,

Neuf kilos de pain,  
Et j'ai encore faim.  
Peut-être, ce soir,  
Vais-je encore devoir

Manger mes deux mains  
Pour avoir enfin  
Le ventre bien plein

📚 Maurice Carême 📚"""
            },
            17: {
                'titre': 'L\'heure du crime',
                'auteur': 'Maurice Carême',
                'poeme': """🌟 L'heure du crime 🌟

Minuit. Voici l'heure du crime.  
Sortant d'une chambre voisine,  
Un homme surgit dans le noir.

Il ôte ses souliers,  
S'approche de l'armoire  
Sur la pointe des pieds  
Et saisit un couteau  
Dont l'acier luit, bien aiguisé.

Puis, masquant ses yeux de fouine  
Avec un pan de son manteau,  
Il pénètre dans la cuisine  
Et, d'un seul coup, comme un bourreau  
Avant que ne crie la victime,  
Ouvre le cœur d'un artichaut

📚 Maurice Carême 📚"""
            }
        }
        
        if poeme_id not in poemes_magie:
            return None
        
        poeme_data = poemes_magie[poeme_id]
        
        return {
            'methode': f'🎭 {poeme_data["titre"]} 🎭',
            'exercice': f'Récite le magnifique poème "{poeme_data["titre"]}"',
            'etapes': [
                "📖 Étape 1 : Je lis le titre avec émotion",
                "🎯 Étape 2 : Je récite chaque vers en respectant le rythme",
                "🎵 Étape 3 : Je fais attention aux rimes",
                "🎭 Étape 4 : Je m'exprime avec expression",
                "✨ Étape 5 : Je termine par le nom de l'auteur"
            ],
            'resultat': poeme_data['poeme'],
            'message_aram': f"Bravo ! Tu récites comme un vrai poète ! 🎭✨ Le poème '{poeme_data['titre']}' de {poeme_data['auteur']} est magnifique !"
        }
    
    def liste_poemes_magie(self):
        """Retourne la liste de tous les poèmes sur la magie"""
        return [
            {'id': 1, 'titre': 'En rêve', 'auteur': 'Madeleine Ley'},
            {'id': 2, 'titre': 'Le magicien', 'auteur': 'Richard Seff'},
            {'id': 3, 'titre': 'Le magicien', 'auteur': 'Richard Seff'},
            {'id': 4, 'titre': 'Pour être magicien', 'auteur': 'Claudine Régnier'},
            {'id': 5, 'titre': 'Le magicien de la vie', 'auteur': 'Anne-Marie Ragot'},
            {'id': 6, 'titre': 'Les deux sorcières', 'auteur': 'Corinne Albaut'},
            {'id': 7, 'titre': 'Le sorcier', 'auteur': 'Maurice Carême'},
            {'id': 8, 'titre': 'Par les poils de mon balai', 'auteur': 'Marie Litra'},
            {'id': 9, 'titre': 'Points de chute', 'auteur': 'Corinne Albaut'},
            {'id': 10, 'titre': 'Sortilège', 'auteur': 'Carl Norac'},
            {'id': 11, 'titre': 'Conseils donnés par une sorcière', 'auteur': 'Jean Tardieu'},
            {'id': 12, 'titre': 'Pour devenir une sorcière', 'auteur': 'Jacqueline Moreau'},
            {'id': 13, 'titre': 'Délices d\'Halloween', 'auteur': 'Françoise Bobe'},
            {'id': 14, 'titre': 'C\'est Halloween', 'auteur': 'Pascal Genneret'},
            {'id': 15, 'titre': 'Drôles de monstres', 'auteur': 'Régis Pontfort'},
            {'id': 16, 'titre': 'L\'ogre', 'auteur': 'Maurice Carême'},
            {'id': 17, 'titre': 'L\'heure du crime', 'auteur': 'Maurice Carême'}
        ]
    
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


def _extraire_texte_claude(contenu):
    """Concaténer tous les blocs de texte retournés par Claude."""
    message = ""
    if contenu:
        for bloc in contenu:
            bloc_type = getattr(bloc, "type", None) or bloc.get("type")
            if bloc_type == "text":
                texte = getattr(bloc, "text", None) or bloc.get("text", "")
                message += texte
    return message


def appeler_claude(messages, system_prompt):
    """
    Générer une réponse avec Claude en utilisant soit le SDK officiel, soit un fallback HTTP.
    """
    api_key = os.getenv('ANTHROPIC_API_KEY')

    if anthropic_client:
        response = anthropic_client.messages.create(
            model="claude-3-opus-20240229",
            max_tokens=1024,
            system=system_prompt,
            messages=messages
        )
        return _extraire_texte_claude(response.content)

    if api_key:
        try:
            payload_bytes = json.dumps({
                "model": "claude-3-opus-20240229",
                "max_tokens": 1024,
                "system": system_prompt,
                "messages": messages
            }).encode("utf-8")

            # Créer un contexte SSL pour la requête
            try:
                import certifi
                ssl_context = ssl.create_default_context(cafile=certifi.where())
            except ImportError:
                ssl_context = ssl.create_default_context()
                try:
                    ssl_context.load_default_certs()
                except:
                    pass

            http_request = urllib_request.Request(
                "https://api.anthropic.com/v1/messages",
                data=payload_bytes,
                headers={
                    "Content-Type": "application/json",
                    "x-api-key": api_key,
                    "anthropic-version": "2023-06-01"
                },
                method="POST"
            )

            with urllib_request.urlopen(http_request, timeout=30, context=ssl_context) as http_response:
                response_body = http_response.read().decode("utf-8")
                payload = json.loads(response_body)

        except urllib_error.HTTPError as exc:
            try:
                error_body = exc.read().decode("utf-8")
            except Exception:
                error_body = ""
            raise RuntimeError(f"Erreur HTTP Claude ({exc.code}): {error_body or exc.reason}") from exc
        except urllib_error.URLError as exc:
            raise RuntimeError(f"Erreur réseau Claude: {exc.reason}") from exc
        except ValueError as exc:
            raise RuntimeError("Réponse JSON invalide de l'API Claude") from exc

        contenu = payload.get("content", [])
        return _extraire_texte_claude(contenu)

    raise RuntimeError("API Claude non configurée")


def appeler_claude_avec_image(messages, system_prompt):
    """
    Générer une réponse avec Claude en incluant des images dans les messages.
    Les messages peuvent contenir des images en base64.
    """
    api_key = os.getenv('ANTHROPIC_API_KEY')

    if anthropic_client:
        try:
            # Convertir le format des messages pour le SDK Anthropic
            # Le SDK accepte le format dict directement, mais on doit s'assurer que c'est correct
            response = anthropic_client.messages.create(
                model="claude-3-5-sonnet-20240620",  # Modèle qui supporte les images
                max_tokens=2048,
                system=system_prompt,
                messages=messages
            )
            return _extraire_texte_claude(response.content)
        except Exception as e:
            import traceback
            error_details = traceback.format_exc()
            print(f"Erreur SDK Claude avec image: {error_details}")
            # Si le SDK échoue, essayer avec HTTP
            if api_key:
                pass  # On va essayer HTTP ci-dessous
            else:
                raise RuntimeError(f"Erreur SDK Claude: {str(e)}") from e

    if api_key:
        try:
            # S'assurer que les messages sont au bon format pour l'API HTTP
            # L'API HTTP accepte le même format que le SDK
            payload_bytes = json.dumps({
                "model": "claude-3-5-sonnet-20240620",
                "max_tokens": 2048,
                "system": system_prompt,
                "messages": messages
            }).encode("utf-8")

            # Créer un contexte SSL qui utilise les certificats système
            # Si certifi est disponible, l'utiliser, sinon utiliser le contexte par défaut
            try:
                import certifi
                ssl_context = ssl.create_default_context(cafile=certifi.where())
            except ImportError:
                # Si certifi n'est pas disponible, créer un contexte SSL par défaut
                # qui devrait utiliser les certificats système
                ssl_context = ssl.create_default_context()
                # Sur macOS, parfois il faut charger les certificats système explicitement
                try:
                    ssl_context.load_default_certs()
                except:
                    pass

            http_request = urllib_request.Request(
                "https://api.anthropic.com/v1/messages",
                data=payload_bytes,
                headers={
                    "Content-Type": "application/json",
                    "x-api-key": api_key,
                    "anthropic-version": "2023-06-01"
                },
                method="POST"
            )

            with urllib_request.urlopen(http_request, timeout=60, context=ssl_context) as http_response:
                response_body = http_response.read().decode("utf-8")
                payload = json.loads(response_body)

        except urllib_error.HTTPError as exc:
            try:
                error_body = exc.read().decode("utf-8")
                print(f"Erreur HTTP Claude: {error_body}")
            except Exception:
                error_body = ""
            raise RuntimeError(f"Erreur HTTP Claude ({exc.code}): {error_body or exc.reason}") from exc
        except urllib_error.URLError as exc:
            raise RuntimeError(f"Erreur réseau Claude: {exc.reason}") from exc
        except ValueError as exc:
            raise RuntimeError("Réponse JSON invalide de l'API Claude") from exc

        contenu = payload.get("content", [])
        return _extraire_texte_claude(contenu)

    raise RuntimeError("API Claude non configurée")


@app.route('/')
def index():
    """Page d'accueil avec architecture de cartes"""
    mongo_error = None

    # Récupérer toutes les leçons depuis MongoDB
    try:
        lecons_francais = list(db.lecons.find({'matiere': 'Français', 'active': True}).sort('numero', 1))
        lecons_anglais = list(db.lecons.find({'matiere': 'Anglais', 'active': True}).sort('numero', 1))
    except PyMongoError:
        lecons_francais = []
        lecons_anglais = []
        mongo_error = "MongoDB n'est pas accessible. Démarrez MongoDB ou configurez MONGO_URI dans .env pour activer les fonctionnalités Parent/Sessions."
    
    # Récupérer tous les exercices depuis la bibliothèque
    exercices_math = get_exercices_by_matiere('Math')
    exercices_francais = get_exercices_by_matiere('Français')
    exercices_anglais = get_exercices_by_matiere('Anglais')
    
    # Organiser par catégories
    lecons_math = get_exercices_by_categorie('Math', 'lecons')
    methodes_math = get_exercices_by_categorie('Math', 'methodes')
    jeux_math = get_exercices_by_categorie('Math', 'jeux')
    lecons_fr = get_exercices_by_categorie('Français', 'lecons')
    jeux_francais = get_exercices_by_categorie('Français', 'jeux')
    lecons_ang = get_exercices_by_categorie('Anglais', 'lecons')
    
    # Convertir en JSON
    lecons_francais_json = convert_objectid_to_str(lecons_francais)
    lecons_anglais_json = convert_objectid_to_str(lecons_anglais)
    
    # Récupérer les sessions si l'utilisateur est connecté
    sessions_actives = []
    if flask_session.get('parent_id'):
        try:
            parent_id = flask_session.get('parent_id')
            enfants = list(db.enfants.find({'parent_id': parent_id}))
            enfants_ids = [str(e['_id']) for e in enfants]
            
            sessions_actives = list(db.sessions.find({
                'enfant_id': {'$in': enfants_ids},
                'statut': {'$in': ['planifiee', 'en_cours']}
            }).sort('date_creation', -1).limit(5))
            sessions_actives = convert_objectid_to_str(sessions_actives)
        except PyMongoError:
            sessions_actives = []
            if mongo_error is None:
                mongo_error = "MongoDB n'est pas accessible. Démarrez MongoDB ou configurez MONGO_URI dans .env."
    
    return render_template('index_cartes.html',
                         lecons_francais=lecons_francais_json,
                         lecons_anglais=lecons_anglais_json,
                         lecons_math=[ex.to_json() for ex in lecons_math],
                         methodes_math=[ex.to_json() for ex in methodes_math],
                         jeux_math=[ex.to_json() for ex in jeux_math],
                         lecons_fr=[ex.to_json() for ex in lecons_fr],
                         jeux_francais=[ex.to_json() for ex in jeux_francais],
                         lecons_ang=[ex.to_json() for ex in lecons_ang],
                         sessions_actives=sessions_actives,
                         mongo_error=mongo_error,
                         parent_id=flask_session.get('parent_id'))

@app.route('/presentation')
def presentation():
    """Page de présentation d'Aram"""
    return render_template('presentation.html')

@app.route('/confident')
def confident():
    """Page quotidien - anciens contenus"""
    # Récupérer tous les anciens contenus
    exercices_math_objects = get_exercices_by_matiere('Math')
    methodes_objects = get_exercices_by_categorie('Math', 'methodes')
    jeux_math_objects = get_exercices_by_categorie('Math', 'jeux')
    lecons_math_objects = get_exercices_by_categorie('Math', 'lecons')
    
    exercices_francais_objects = get_exercices_by_matiere('Français')
    lecons_fr_objects = get_exercices_by_categorie('Français', 'lecons')
    jeux_fr_objects = get_exercices_by_categorie('Français', 'jeux')
    
    exercices_anglais_objects = get_exercices_by_matiere('Anglais')
    lecons_ang_objects = get_exercices_by_categorie('Anglais', 'lecons')
    
    # Convertir en dictionnaires pour le template
    exercices_math = [ex.to_json() for ex in exercices_math_objects]
    methodes = [ex.to_json() for ex in methodes_objects]
    jeux_math = [ex.to_json() for ex in jeux_math_objects]
    lecons_math = [ex.to_json() for ex in lecons_math_objects]
    
    exercices_francais = [ex.to_json() for ex in exercices_francais_objects]
    lecons_fr = [ex.to_json() for ex in lecons_fr_objects]
    jeux_francais = [ex.to_json() for ex in jeux_fr_objects]
    
    exercices_anglais = [ex.to_json() for ex in exercices_anglais_objects]
    lecons_ang = [ex.to_json() for ex in lecons_ang_objects]
    
    # Récupérer aussi les leçons depuis MongoDB
    lecons_francais_db = list(db.lecons.find({'matiere': 'Français', 'active': True}).sort('numero', 1))
    lecons_anglais_db = list(db.lecons.find({'matiere': 'Anglais', 'active': True}).sort('numero', 1))
    lecons_francais_db = convert_objectid_to_str(lecons_francais_db)
    lecons_anglais_db = convert_objectid_to_str(lecons_anglais_db)
    
    return render_template('confident.html',
                         exercices_math=exercices_math,
                         methodes=methodes,
                         jeux_math=jeux_math,
                         lecons_math=lecons_math,
                         exercices_francais=exercices_francais,
                         lecons_fr=lecons_fr,
                         jeux_francais=jeux_francais,
                         lecons_francais_db=lecons_francais_db,
                         exercices_anglais=exercices_anglais,
                         lecons_ang=lecons_ang,
                         lecons_anglais_db=lecons_anglais_db)

@app.route('/devoirs')
def devoirs():
    """Page des devoirs du jour"""
    return render_template('devoirs.html')

@app.route('/methodes')
def methodes():
    """Page des méthodes d'addition (ancien contenu)"""
    # Récupérer les exercices mathématiques depuis la bibliothèque (objets Exercice)
    exercices_math_objects = get_exercices_by_matiere('Math')
    methodes_objects = get_exercices_by_categorie('Math', 'methodes')
    jeux_objects = get_exercices_by_categorie('Math', 'jeux')
    lecons_objects = get_exercices_by_categorie('Math', 'lecons')
    
    # Convertir en dictionnaires pour le template
    exercices_math = [ex.to_json() for ex in exercices_math_objects]
    methodes = [ex.to_json() for ex in methodes_objects]
    jeux = [ex.to_json() for ex in jeux_objects]
    lecons = [ex.to_json() for ex in lecons_objects]
    
    return render_template('methodes.html',
                         exercices_math=exercices_math,
                         methodes=methodes,
                         jeux=jeux,
                         lecons=lecons)

@app.route('/francais')
def francais():
    """Page des méthodes de français (ancien contenu)"""
    # Récupérer les exercices français depuis la bibliothèque (objets Exercice)
    exercices_francais_objects = get_exercices_by_matiere('Français')
    lecons_objects = get_exercices_by_categorie('Français', 'lecons')
    jeux_objects = get_exercices_by_categorie('Français', 'jeux')
    
    # Convertir en dictionnaires pour le template
    exercices_francais = [ex.to_json() for ex in exercices_francais_objects]
    lecons = [ex.to_json() for ex in lecons_objects]
    jeux = [ex.to_json() for ex in jeux_objects]
    
    # Récupérer aussi les leçons depuis MongoDB
    lecons_db = list(db.lecons.find({'matiere': 'Français', 'active': True}).sort('numero', 1))
    lecons_db = convert_objectid_to_str(lecons_db)
    
    return render_template('francais.html',
                         exercices_francais=exercices_francais,
                         lecons=lecons,
                         jeux=jeux,
                         lecons_db=lecons_db)

@app.route('/anglais')
def anglais():
    """Page des méthodes d'anglais (ancien contenu)"""
    # Récupérer les exercices anglais depuis la bibliothèque (objets Exercice)
    exercices_anglais_objects = get_exercices_by_matiere('Anglais')
    lecons_objects = get_exercices_by_categorie('Anglais', 'lecons')
    
    # Convertir en dictionnaires pour le template
    exercices_anglais = [ex.to_json() for ex in exercices_anglais_objects]
    lecons = [ex.to_json() for ex in lecons_objects]
    
    # Récupérer aussi les leçons depuis MongoDB
    lecons_db = list(db.lecons.find({'matiere': 'Anglais', 'active': True}).sort('numero', 1))
    lecons_db = convert_objectid_to_str(lecons_db)
    
    return render_template('anglais.html',
                         exercices_anglais=exercices_anglais,
                         lecons=lecons,
                         lecons_db=lecons_db)

@app.route('/jeu')
def jeu():
    """Page du jeu avec Aram (ancien contenu)"""
    return render_template('jeu.html')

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
        # Moitié - utiliser le nombre a de l'exercice (qui devrait être pair)
        # Si a n'est pas pair, on génère un nombre pair
        nombre = a if (a % 2 == 0 and a > 0) else random.choice([20, 24, 30, 36, 40, 48, 50, 54, 60])
        moitie = nombre // 2
        dizaines = (nombre // 10) * 10
        unites = nombre % 10
        moitie_dizaines = dizaines // 2
        moitie_unites = unites // 2
        
        result = {
            'methode': 'Moitié',
            'message_aram': f'Je vais te montrer comment trouver la moitié de {nombre} ! ✂️',
            'calcul': f'Moitié de {nombre} = ?',
            'resultat': moitie,
            'etapes': [
                f'Étape 1 : Je décompose {nombre} en deux parties plus faciles',
                f'{nombre} = {dizaines} + {unites}',
                f'Étape 2 : Je calcule la moitié de chaque partie',
                f'Moitié de {dizaines} = {moitie_dizaines}',
                f'Moitié de {unites} = {moitie_unites}',
                f'Étape 3 : J\'additionne les deux moitiés',
                f'{moitie_dizaines} + {moitie_unites} = {moitie}',
                f'Donc la moitié de {nombre} = {moitie} ✓'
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
    elif methode_id == 7:
        # Moitié - utiliser le nombre a de l'exercice (qui devrait être pair)
        # Si a n'est pas pair, on génère un nombre pair
        nombre = a if (a % 2 == 0 and a > 0) else random.choice([20, 24, 30, 36, 40, 48, 50, 54, 60])
        moitie = nombre // 2
        dizaines = (nombre // 10) * 10
        unites = nombre % 10
        moitie_dizaines = dizaines // 2
        moitie_unites = unites // 2
        
        result = {
            'methode': 'Moitié',
            'message_aram': f'Je vais te montrer comment trouver la moitié de {nombre} ! ✂️',
            'calcul': f'Moitié de {nombre} = ?',
            'resultat': moitie,
            'etapes': [
                f'Étape 1 : Je décompose {nombre} en deux parties plus faciles',
                f'{nombre} = {dizaines} + {unites}',
                f'Étape 2 : Je calcule la moitié de chaque partie',
                f'Moitié de {dizaines} = {moitie_dizaines}',
                f'Moitié de {unites} = {moitie_unites}',
                f'Étape 3 : J\'additionne les deux moitiés',
                f'{moitie_dizaines} + {moitie_unites} = {moitie}',
                f'Donc la moitié de {nombre} = {moitie} ✓'
            ]
        }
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
    elif methode_id >= 6 and methode_id <= 22:
        # Poèmes sur la magie (ID 6-22 correspondent aux poèmes 1-17)
        poeme_id = methode_id - 5
        result = aram_francais.poeme_magie(poeme_id)
        if not result:
            return jsonify({'error': 'Poème non trouvé'}), 404
    else:
        return jsonify({'error': 'Méthode de français non trouvée'}), 404
    
    return jsonify(result)

@app.route('/api/poemes-magie')
def api_poemes_magie():
    """API pour obtenir la liste de tous les poèmes sur la magie"""
    aram_francais = AramFrancais()
    poemes = aram_francais.liste_poemes_magie()
    return jsonify({'poemes': poemes})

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
    if not (anthropic_client or os.getenv('ANTHROPIC_API_KEY')):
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
        assistant_message = appeler_claude(messages, system_prompt)
        
        # Appliquer les guard rails sur la réponse
        if GUARDRAILS_AVAILABLE:
            assistant_message = sanitize_response(assistant_message)
        
        return jsonify({
            'message': assistant_message,
            'role': 'assistant'
        })
    
    except RuntimeError as e:
        return jsonify({
            'error': str(e),
            'message': "Oups ! Il y a eu un problème. Peux-tu réessayer ? 😊"
        }), 503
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

def admin_required(f):
    """Décorateur pour protéger les routes nécessitant un accès admin"""
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if not flask_session.get('is_admin'):
            # Si c'est une requête API, retourner du JSON au lieu de rediriger
            # Vérifier le chemin ou les headers pour détecter une requête API
            is_api_request = (
                request.path.startswith('/api/') or
                request.headers.get('Content-Type', '').startswith('application/json') or
                request.headers.get('Accept', '').startswith('application/json')
            )
            if is_api_request:
                return jsonify({
                    'success': False,
                    'error': 'Accès administrateur requis'
                }), 401
            flash('Accès administrateur requis.', 'error')
            return redirect(url_for('admin_login'))
        return f(*args, **kwargs)
    return decorated_function

@app.route('/admin/login', methods=['GET', 'POST'])
def admin_login():
    """Page de connexion administrateur"""
    if request.method == 'POST':
        username = request.form.get('username', '').strip()
        password = request.form.get('password', '')
        
        if not username or not password:
            flash('Veuillez remplir tous les champs.', 'danger')
            return render_template('admin_login.html')
        
        # Vérifier les credentials admin
        if username == ADMIN_USERNAME and password == ADMIN_PASSWORD:
            flask_session['is_admin'] = True
            flask_session['admin_username'] = username
            flash('Connexion administrateur réussie !', 'success')
            return redirect(url_for('admin_dashboard'))
        else:
            flash('Identifiants administrateur incorrects.', 'danger')
            return render_template('admin_login.html')
    
    return render_template('admin_login.html')

@app.route('/admin/logout')
def admin_logout():
    """Déconnexion administrateur"""
    flask_session.pop('is_admin', None)
    flask_session.pop('admin_username', None)
    flash('Déconnexion réussie.', 'success')
    return redirect(url_for('admin_login'))

@app.route('/admin')
@admin_required
def admin_dashboard():
    """Dashboard administrateur - Vue d'ensemble du site"""
    try:
        # Statistiques générales
        nb_parents = db.parents.count_documents({})
        nb_enfants = db.enfants.count_documents({})
        nb_sessions = db.sessions.count_documents({})
        nb_sessions_terminees = db.sessions.count_documents({'statut': 'terminee'})
        nb_sessions_en_cours = db.sessions.count_documents({'statut': 'en_cours'})
        nb_lecons = db.lecons.count_documents({})
        nb_lecons_actives = db.lecons.count_documents({'active': True})
        
        # Parents récents (5 derniers)
        parents_recents = list(db.parents.find().sort('date_creation', -1).limit(5))
        parents_recents = convert_objectid_to_str(parents_recents)
        
        # Enfants récents (5 derniers)
        enfants_recents = list(db.enfants.find().sort('date_creation', -1).limit(5))
        enfants_recents = convert_objectid_to_str(enfants_recents)
        
        # Sessions récentes (10 dernières)
        sessions_recentes = list(db.sessions.find().sort('date_creation', -1).limit(10))
        sessions_recentes = convert_objectid_to_str(sessions_recentes)
        
        # Enrichir les sessions avec les noms des enfants
        for session in sessions_recentes:
            if session.get('enfant_id'):
                enfant = db.enfants.find_one({'_id': ObjectId(session['enfant_id'])})
                if enfant:
                    session['enfant_nom'] = f"{enfant.get('prenom', '')} {enfant.get('nom', '')}"
                else:
                    session['enfant_nom'] = "Enfant supprimé"
        
        # Statistiques par matière
        lecons_math = db.lecons.count_documents({'matiere': 'Math'})
        lecons_francais = db.lecons.count_documents({'matiere': 'Français'})
        lecons_anglais = db.lecons.count_documents({'matiere': 'Anglais'})
        
        # Statistiques par niveau
        enfants_par_niveau = {}
        niveaux = ['CP', 'CE1', 'CE2', 'CM1', 'CM2']
        for niveau in niveaux:
            enfants_par_niveau[niveau] = db.enfants.count_documents({'niveau': niveau})
        
        # Exercices depuis la bibliothèque
        exercices_total = len(get_all_exercices())
        exercices_math = len(get_exercices_by_matiere('Math'))
        exercices_francais = len(get_exercices_by_matiere('Français'))
        exercices_anglais = len(get_exercices_by_matiere('Anglais'))
        
        # Activité récente (sessions créées aujourd'hui)
        aujourdhui = datetime.utcnow().replace(hour=0, minute=0, second=0, microsecond=0)
        sessions_aujourdhui = db.sessions.count_documents({'date_creation': {'$gte': aujourdhui}})
        
        # Parents créés aujourd'hui
        parents_aujourdhui = db.parents.count_documents({'date_creation': {'$gte': aujourdhui}})
        
        # Récupérer toutes les leçons pour la gestion
        toutes_lecons = list(db.lecons.find({}).sort([('matiere', 1), ('numero', 1)]))
        toutes_lecons = convert_objectid_to_str(toutes_lecons)
        
        return render_template('admin_dashboard.html',
                             nb_parents=nb_parents,
                             nb_enfants=nb_enfants,
                             nb_sessions=nb_sessions,
                             nb_sessions_terminees=nb_sessions_terminees,
                             nb_sessions_en_cours=nb_sessions_en_cours,
                             nb_lecons=nb_lecons,
                             nb_lecons_actives=nb_lecons_actives,
                             parents_recents=parents_recents,
                             enfants_recents=enfants_recents,
                             sessions_recentes=sessions_recentes,
                             lecons_math=lecons_math,
                             lecons_francais=lecons_francais,
                             lecons_anglais=lecons_anglais,
                             enfants_par_niveau=enfants_par_niveau,
                             exercices_total=exercices_total,
                             exercices_math=exercices_math,
                             exercices_francais=exercices_francais,
                             exercices_anglais=exercices_anglais,
                             sessions_aujourdhui=sessions_aujourdhui,
                             parents_aujourdhui=parents_aujourdhui,
                             toutes_lecons=toutes_lecons)
    except Exception as e:
        flash(f"Erreur lors du chargement du dashboard admin : {str(e)}", "error")
        return redirect(url_for('index'))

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


def _split_name(full_name: str):
    full_name = (full_name or "").strip()
    if not full_name:
        return "", ""
    parts = [p for p in full_name.split(" ") if p]
    if len(parts) == 1:
        return parts[0], ""
    return parts[0], " ".join(parts[1:])


def _login_parent_session(parent_doc):
    flask_session["parent_id"] = str(parent_doc["_id"])
    flask_session["parent_email"] = parent_doc.get("email")
    flask_session["parent_nom"] = parent_doc.get("prenom") or parent_doc.get("nom") or ""


@app.route("/auth/<provider>")
def auth_start(provider):
    """
    Démarre l'authentification OAuth (Google uniquement, pour le moment).
    """
    if provider != "google":
        flash("Provider SSO inconnu.", "danger")
        return redirect(url_for("login"))

    client = oauth.create_client(provider)
    if client is None:
        flash(f"SSO {provider} n'est pas configuré (variables d'environnement manquantes).", "warning")
        return redirect(url_for("login"))

    next_url = request.args.get("next")
    if next_url:
        flask_session["oauth_next"] = next_url

    redirect_uri = url_for("auth_callback", provider=provider, _external=True)
    return client.authorize_redirect(redirect_uri)


@app.route("/auth/<provider>/callback", methods=["GET", "POST"])
def auth_callback(provider):
    """
    Callback OAuth: échange le code, récupère l'utilisateur, puis crée/lie le compte Parent.
    """
    if provider != "google":
        flash("Provider SSO inconnu.", "danger")
        return redirect(url_for("login"))

    client = oauth.create_client(provider)
    if client is None:
        flash("SSO non configuré.", "warning")
        return redirect(url_for("login"))

    try:
        token = client.authorize_access_token()
    except Exception as e:
        print(f"Erreur OAuth ({provider}): {e}")
        flash("Connexion SSO échouée. Veuillez réessayer.", "danger")
        return redirect(url_for("login"))

    try:
        # utile pour debug en dev (ne logge pas les secrets)
        print(f"OAuth token reçu ({provider}): keys={list(token.keys())}")
    except Exception:
        pass

    # OIDC: récupérer les claims
    userinfo = None
    try:
        if "id_token" in token:
            userinfo = client.parse_id_token(token)
    except Exception as e:
        print(f"Erreur parse id_token ({provider}): {e}")

    if not userinfo:
        # fallback: appeler explicitement le userinfo_endpoint depuis la metadata OIDC
        try:
            metadata = getattr(client, "server_metadata", None) or {}
            userinfo_endpoint = None
            if isinstance(metadata, dict):
                userinfo_endpoint = metadata.get("userinfo_endpoint")
            if not userinfo_endpoint and hasattr(client, "load_server_metadata"):
                try:
                    metadata = client.load_server_metadata()
                    if isinstance(metadata, dict):
                        userinfo_endpoint = metadata.get("userinfo_endpoint")
                except Exception:
                    userinfo_endpoint = None

            if userinfo_endpoint:
                resp = client.get(userinfo_endpoint)
                if resp is not None and getattr(resp, "ok", False):
                    userinfo = resp.json()
                else:
                    try:
                        status = getattr(resp, "status_code", None)
                        text = getattr(resp, "text", "")
                        print(f"Userinfo HTTP error ({provider}): status={status} body={text[:500]}")
                    except Exception:
                        pass
            else:
                print(f"Userinfo endpoint introuvable dans la metadata ({provider}).")
        except Exception as e:
            print(f"Erreur userinfo fallback ({provider}): {e}")
            userinfo = None

    if not userinfo:
        flash("Impossible de récupérer votre profil SSO.", "danger")
        return redirect(url_for("login"))

    email = (userinfo.get("email") or userinfo.get("preferred_username") or "").strip().lower()
    sub = (userinfo.get("sub") or "").strip()
    email_verified = userinfo.get("email_verified")

    given_name = userinfo.get("given_name") or ""
    family_name = userinfo.get("family_name") or ""
    if not (given_name or family_name):
        given_name, family_name = _split_name(userinfo.get("name") or "")

    if not email:
        flash("Votre fournisseur SSO n'a pas fourni d'email. Impossible de créer le compte.", "danger")
        return redirect(url_for("login"))

    parent_doc = db.parents.find_one({"email": email})
    oauth_payload = {
        "sub": sub,
        "email": email,
        "email_verified": email_verified,
        "updated_at": datetime.utcnow(),
    }

    if parent_doc:
        db.parents.update_one(
            {"_id": parent_doc["_id"]},
            {"$set": {f"oauth.{provider}": oauth_payload}},
        )
        parent_doc = db.parents.find_one({"_id": parent_doc["_id"]})
    else:
        insert_doc = {
            "nom": family_name or "",
            "prenom": given_name or "",
            "email": email,
            "password_hash": None,
            "telephone": None,
            "date_creation": datetime.utcnow(),
            "active": True,
            "oauth": {provider: oauth_payload},
        }
        result = db.parents.insert_one(insert_doc)
        parent_doc = db.parents.find_one({"_id": result.inserted_id})

    if not parent_doc or not parent_doc.get("active", True):
        flash("Ce compte est désactivé.", "danger")
        return redirect(url_for("login"))

    _login_parent_session(parent_doc)
    flash(f"Bienvenue {parent_doc.get('prenom') or ''} !", "success")

    next_url = flask_session.pop("oauth_next", None)
    return redirect(next_url or url_for("dashboard_parent"))

@app.route('/login', methods=['GET', 'POST'])
def login():
    """Page de connexion parent"""
    google_sso_enabled = oauth.create_client("google") is not None
    if request.method == 'POST':
        email = request.form.get('email', '').strip()
        password = request.form.get('password', '')
        
        # Validation des champs
        if not email:
            flash('Veuillez entrer votre email.', 'danger')
            return render_template('login.html', google_sso_enabled=google_sso_enabled, email_value=email)
        
        if not password:
            flash('Veuillez entrer votre mot de passe.', 'danger')
            return render_template('login.html', google_sso_enabled=google_sso_enabled, email_value=email)
        
        # Chercher le parent dans MongoDB
        parent_data = db.parents.find_one({'email': email})
        
        if parent_data:
            try:
                parent = Parent.from_dict(parent_data)
                
                # Vérifier si le parent est actif
                if not parent.active:
                    flash('Ce compte est désactivé.', 'danger')
                    return render_template('login.html', google_sso_enabled=google_sso_enabled, email_value=email)
                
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
    
    return render_template('login.html', google_sso_enabled=google_sso_enabled, email_value="")

@app.route('/register', methods=['GET', 'POST'])
def register():
    """Page d'inscription parent"""
    google_sso_enabled = oauth.create_client("google") is not None
    form_prefill = {"nom": "", "prenom": "", "email": "", "telephone": ""}
    if request.method == 'POST':
        nom = request.form.get('nom', '').strip()
        prenom = request.form.get('prenom', '').strip()
        email = request.form.get('email', '').strip().lower()
        password = request.form.get('password', '')
        telephone = request.form.get('telephone', '').strip()

        form_prefill = {"nom": nom, "prenom": prenom, "email": email, "telephone": telephone}
        
        # Validation des champs
        if not nom:
            flash('Le nom est obligatoire.', 'danger')
            return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)
        
        if not prenom:
            flash('Le prénom est obligatoire.', 'danger')
            return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)
        
        if not email:
            flash('L\'email est obligatoire.', 'danger')
            return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)
        
        if not password:
            flash('Le mot de passe est obligatoire.', 'danger')
            return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)
        
        if len(password) < 6:
            flash('Le mot de passe doit contenir au moins 6 caractères.', 'danger')
            return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)
        
        # Vérifier si l'email existe déjà
        if db.parents.find_one({'email': email}):
            flash('Cet email est déjà utilisé.', 'danger')
            return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)
        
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
    
    return render_template('register.html', google_sso_enabled=google_sso_enabled, form=form_prefill)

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
        duree_minutes = int(request.form.get('duree_minutes', 30))
        niveau = request.form.get('niveau')
        
        # Récupérer les exercices sélectionnés
        exercices_selectionnes = request.form.getlist('exercices[]')
        
        if not exercices_selectionnes:
            flash('Veuillez sélectionner au moins un exercice.', 'danger')
            return redirect(url_for('session_create'))
        
        # Construire le contenu des exercices avec les rubriques sélectionnées
        contenu_data = {
            'type': 'parcours_personnalise',
            'matiere': matiere,
            'niveau': niveau,
            'nombre_exercices_par_rubrique': nombre_exercices,
            'duree_minutes': duree_minutes,
            'exercices': exercices_selectionnes,
            'rubriques': {}
        }
        
        # Organiser les exercices par rubrique
        for exercice in exercices_selectionnes:
            rubrique = 'methodes' if 'methode' in exercice else 'jeux' if 'jeu' in exercice else 'lecons'
            if rubrique not in contenu_data['rubriques']:
                contenu_data['rubriques'][rubrique] = []
            contenu_data['rubriques'][rubrique].append(exercice)
        
        contenu_exercices = json.dumps(contenu_data)
        
        session = Session(enfant_id, parent_id, titre, description, matiere, 
                         contenu_exercices, nombre_exercices, duree_estimee=None, duree_minutes=duree_minutes)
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
    
    # Récupérer les leçons disponibles depuis MongoDB
    lecons = list(db.lecons.find({'active': True}).sort('numero', 1))
    lecons = convert_objectid_to_str(lecons)
    
    # Récupérer les exercices disponibles depuis la bibliothèque (objets Exercice)
    exercices_math_objects = get_exercices_by_matiere('Math')
    exercices_francais_objects = get_exercices_by_matiere('Français')
    exercices_anglais_objects = get_exercices_by_matiere('Anglais')
    
    # Convertir en dictionnaires pour le template
    exercices_math = [ex.to_json() for ex in exercices_math_objects]
    exercices_francais = [ex.to_json() for ex in exercices_francais_objects]
    exercices_anglais = [ex.to_json() for ex in exercices_anglais_objects]
    
    return render_template('session_create.html', 
                         enfants=enfants, 
                         matieres=matieres, 
                         niveaux=niveaux,
                         lecons=lecons,
                         exercices_math=exercices_math,
                         exercices_francais=exercices_francais,
                         exercices_anglais=exercices_anglais)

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

@app.route('/sessions/enfant/<enfant_id>')
def sessions_enfant(enfant_id):
    """Page des sessions pour un enfant"""
    # Vérifier que l'enfant existe
    enfant = db.enfants.find_one({'_id': ObjectId(enfant_id)})
    if not enfant:
        flash('Enfant non trouvé.', 'danger')
        return redirect(url_for('index'))
    
    # Récupérer les sessions de l'enfant
    sessions_planifiees = list(db.sessions.find({
        'enfant_id': enfant_id,
        'statut': 'planifiee'
    }).sort('date_creation', -1))
    
    sessions_en_cours = list(db.sessions.find({
        'enfant_id': enfant_id,
        'statut': 'en_cours'
    }).sort('date_debut', -1))
    
    sessions_terminees = list(db.sessions.find({
        'enfant_id': enfant_id,
        'statut': 'terminee'
    }).sort('date_fin', -1).limit(10))
    
    # Convertir les ObjectId en string
    sessions_planifiees = convert_objectid_to_str(sessions_planifiees)
    sessions_en_cours = convert_objectid_to_str(sessions_en_cours)
    sessions_terminees = convert_objectid_to_str(sessions_terminees)
    
    # Vérifier si l'utilisateur est le parent de l'enfant
    parent_id = flask_session.get('parent_id')
    is_parent = False
    if parent_id and enfant.get('parent_id') == parent_id:
        is_parent = True
    
    return render_template('sessions_enfant.html',
                         enfant=convert_objectid_to_str(enfant),
                         sessions_planifiees=sessions_planifiees,
                         sessions_en_cours=sessions_en_cours,
                         sessions_terminees=sessions_terminees,
                         is_parent=is_parent,
                         parent_id=parent_id)

@app.route('/sessions/<session_id>/start', methods=['POST'])
def session_start(session_id):
    """Démarrer une session"""
    try:
        session_data = db.sessions.find_one({'_id': ObjectId(session_id)})
        if not session_data:
            return jsonify({'error': 'Session non trouvée'}), 404
        
        # Mettre à jour le statut
        db.sessions.update_one(
            {'_id': ObjectId(session_id)},
            {
                '$set': {
                    'statut': 'en_cours',
                    'date_debut': datetime.utcnow()
                }
            }
        )
        
        return jsonify({'success': True, 'redirect': f'/sessions/{session_id}/play'})
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/sessions/<session_id>/play')
def session_play(session_id):
    """Page de jeu de la session"""
    try:
        session_data = db.sessions.find_one({'_id': ObjectId(session_id)})
        if not session_data:
            flash('Session non trouvée.', 'danger')
            return redirect(url_for('index'))
        
        session = Session.from_dict(session_data)
        
        # Si la session n'est pas encore démarrée, la démarrer
        if session.statut == 'planifiee':
            db.sessions.update_one(
                {'_id': ObjectId(session_id)},
                {
                    '$set': {
                        'statut': 'en_cours',
                        'date_debut': datetime.utcnow()
                    }
                }
            )
            session.statut = 'en_cours'
            session.date_debut = datetime.utcnow()
        
        # Charger le contenu des exercices
        contenu_data = json.loads(session.contenu_exercices) if isinstance(session.contenu_exercices, str) else session.contenu_exercices
        
        # Debug: afficher le contenu des exercices
        exercices_ids = contenu_data.get('exercices', [])
        print(f"🔍 IDs des exercices dans la session: {exercices_ids}")
        
        # Récupérer les détails des exercices depuis la bibliothèque
        exercices_objects = get_exercices_for_session(exercices_ids)
        print(f"🔍 Exercices récupérés: {len(exercices_objects)} sur {len(exercices_ids)}")
        
        # Convertir en dictionnaires pour le template
        exercices_details = [ex.to_json() for ex in exercices_objects if ex]
        print(f"🔍 Détails des exercices: {[ex.get('id') for ex in exercices_details]}")
        
        return render_template('session_play.html',
                             session=convert_objectid_to_str(session.to_dict()),
                             contenu_data=contenu_data,
                             exercices_details=exercices_details)
    except Exception as e:
        flash(f'Erreur : {str(e)}', 'danger')
        return redirect(url_for('index'))

@app.route('/api/sessions/<session_id>/complete', methods=['POST'])
def session_complete(session_id):
    """Terminer une session"""
    try:
        data = request.get_json()
        score = data.get('score', 0)
        score_max = data.get('score_max', 0)
        exercices_completes = data.get('exercices_completes', 0)
        
        # Mettre à jour la session
        db.sessions.update_one(
            {'_id': ObjectId(session_id)},
            {
                '$set': {
                    'statut': 'terminee',
                    'score': score,
                    'score_max': score_max,
                    'date_fin': datetime.utcnow()
                }
            }
        )
        
        return jsonify({'success': True, 'message': 'Session terminée avec succès'})
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/sessions/<session_id>/delete', methods=['POST'])
@login_required
def session_delete(session_id):
    """Supprimer une session (parent uniquement)"""
    try:
        parent_id = flask_session.get('parent_id')
        if not parent_id:
            flash('Vous devez être connecté en tant que parent.', 'danger')
            return redirect(url_for('login'))
        
        # Vérifier que la session existe et appartient au parent
        session_data = db.sessions.find_one({'_id': ObjectId(session_id)})
        if not session_data:
            flash('Session non trouvée.', 'danger')
            return redirect(url_for('dashboard_parent'))
        
        if session_data.get('parent_id') != parent_id:
            flash('Vous n\'avez pas le droit de supprimer cette session.', 'danger')
            return redirect(url_for('dashboard_parent'))
        
        # Supprimer la session
        db.sessions.delete_one({'_id': ObjectId(session_id)})
        
        flash('Session supprimée avec succès.', 'success')
        return redirect(request.referrer or url_for('dashboard_parent'))
    except Exception as e:
        flash(f'Erreur lors de la suppression : {str(e)}', 'danger')
        return redirect(request.referrer or url_for('dashboard_parent'))

@app.route('/sessions/<session_id>/finalize', methods=['POST'])
@login_required
def session_finalize(session_id):
    """Finaliser une session (marquer comme terminée) - parent uniquement"""
    try:
        parent_id = flask_session.get('parent_id')
        if not parent_id:
            flash('Vous devez être connecté en tant que parent.', 'danger')
            return redirect(url_for('login'))
        
        # Vérifier que la session existe et appartient au parent
        session_data = db.sessions.find_one({'_id': ObjectId(session_id)})
        if not session_data:
            flash('Session non trouvée.', 'danger')
            return redirect(url_for('dashboard_parent'))
        
        if session_data.get('parent_id') != parent_id:
            flash('Vous n\'avez pas le droit de finaliser cette session.', 'danger')
            return redirect(url_for('dashboard_parent'))
        
        # Finaliser la session
        db.sessions.update_one(
            {'_id': ObjectId(session_id)},
            {
                '$set': {
                    'statut': 'terminee',
                    'date_fin': datetime.utcnow()
                }
            }
        )
        
        flash('Parcours finalisé avec succès.', 'success')
        return redirect(request.referrer or url_for('dashboard_parent'))
    except Exception as e:
        flash(f'Erreur lors de la finalisation : {str(e)}', 'danger')
        return redirect(request.referrer or url_for('dashboard_parent'))

@app.route('/api/exercices')
def api_exercices():
    """API pour récupérer tous les exercices disponibles"""
    matiere = request.args.get('matiere', None)
    categorie = request.args.get('categorie', None)
    niveau = request.args.get('niveau', None)
    
    exercices = get_all_exercices()
    
    if matiere:
        exercices = [ex for ex in exercices if ex.matiere == matiere]
    
    if categorie:
        exercices = [ex for ex in exercices if ex.categorie == categorie]
    
    if niveau:
        exercices = [ex for ex in exercices if ex.est_compatible_niveau(niveau)]
    
    # Convertir les objets Exercice en dictionnaires pour JSON
    exercices_dict = [ex.to_json() for ex in exercices]
    
    return jsonify({
        'exercices': exercices_dict,
        'count': len(exercices_dict)
    })

@app.route('/api/exercices/<exercice_id>')
def api_exercice_detail(exercice_id):
    """API pour récupérer les détails d'un exercice"""
    exercice = get_exercice_by_id(exercice_id)
    
    if not exercice:
        return jsonify({'error': 'Exercice non trouvé'}), 404
    
    return jsonify(exercice.to_json())

@app.route('/api/exercices/matiere/<matiere>')
def api_exercices_matiere(matiere):
    """API pour récupérer les exercices d'une matière"""
    exercices = get_exercices_by_matiere(matiere)
    
    # Organiser par catégorie
    categories = {}
    exercices_dict = []
    for ex in exercices:
        cat = ex.categorie
        ex_dict = ex.to_json()
        exercices_dict.append(ex_dict)
        if cat not in categories:
            categories[cat] = []
        categories[cat].append(ex_dict)
    
    return jsonify({
        'matiere': matiere,
        'exercices': exercices_dict,
        'par_categorie': categories,
        'count': len(exercices_dict)
    })

def generer_contenu_lecon_generique(exercice):
    """Génère automatiquement le contenu HTML pour une leçon si elle n'est pas dans MongoDB"""
    # Mapping des leçons connues avec leur contenu généré
    lecons_generiques = {
        'lecon_poeme': {
            'numero': 5,
            'titre': 'Poème de rentrée',
            'matiere': 'Français',
            'niveau': 'CP',
            'description': 'Leçon sur le poème de rentrée',
            'generateur': lambda: generer_contenu_poeme_rentree()
        },
        'lecon_verbe': {
            'numero': 8,
            'titre': 'Le verbe',
            'matiere': 'Français',
            'niveau': 'CP',
            'description': 'Identifier les verbes',
            'generateur': lambda: generer_contenu_lecon_verbe()
        },
        'lecon_present': {
            'numero': 9,
            'titre': 'Le présent',
            'matiere': 'Français',
            'niveau': 'CE1',
            'description': 'Conjugaison au présent',
            'generateur': lambda: generer_contenu_lecon_present()
        },
        'lecon_imparfait': {
            'numero': 11,
            'titre': 'L\'imparfait',
            'matiere': 'Français',
            'niveau': 'CE2',
            'description': 'Conjugaison à l\'imparfait',
            'generateur': lambda: generer_contenu_lecon_imparfait()
        },
        'lecon_pluriel': {
            'numero': 25,
            'titre': 'Le pluriel',
            'matiere': 'Français',
            'niveau': 'CE1',
            'description': 'Formation du pluriel',
            'generateur': lambda: generer_contenu_lecon_pluriel()
        },
        'lecon_passe_compose_etre_avoir': {
            'numero': 26,
            'titre': 'Le passé composé avec être et avoir',
            'matiere': 'Français',
            'niveau': 'CE2-CM1',
            'description': 'Apprendre à utiliser être et avoir au passé composé',
            'generateur': lambda: generer_contenu_lecon_passe_compose_etre_avoir()
        },
        'lecon_passe_compose_reguliers': {
            'numero': 27,
            'titre': 'Le passé composé des verbes réguliers',
            'matiere': 'Français',
            'niveau': 'CE2-CM1',
            'description': 'Formation du participe passé des verbes réguliers',
            'generateur': lambda: generer_contenu_lecon_passe_compose_reguliers()
        },
        'lecon_cm11': {
            'numero': 55,
            'titre': 'CM 11 : Soustraire 9, 19, 29, 39 ou 49',
            'matiere': 'Math',
            'niveau': 'CE1-CE2',
            'description': 'Stratégie de calcul mental : soustraire 10/20/30/40/50 puis ajouter 1',
            'generateur': lambda: generer_contenu_lecon_cm11()
        },
        'lecon_mesures_cm_mm': {
            'numero': 56,
            'titre': 'Mesures : centimètre et millimètre',
            'matiere': 'Math',
            'niveau': 'CE1-CE2',
            'description': 'Comprendre les unités cm et mm, et convertir entre elles',
            'generateur': lambda: generer_contenu_lecon_mesures_cm_mm()
        },
        'lecon_anglais_poeme': {
            'numero': None,
            'titre': 'Poème anglais',
            'matiere': 'Anglais',
            'niveau': 'CE1',
            'description': 'Apprends un poème en anglais',
            'generateur': lambda: generer_contenu_lecon_anglais_poeme()
        },
        'lecon_anglais_vocabulaire': {
            'numero': None,
            'titre': 'Vocabulaire anglais',
            'matiere': 'Anglais',
            'niveau': 'CE1',
            'description': 'Apprends du vocabulaire anglais',
            'generateur': lambda: generer_contenu_lecon_anglais_vocabulaire()
        },
        'lecon_villes_gallo_romaines': {
            'numero': 42,
            'titre': 'Villes gallo-romaines',
            'matiere': 'Français',
            'niveau': 'CE2-CM1',
            'description': 'Découvre les villes gallo-romaines en mode interactif',
            'generateur': lambda: generer_contenu_lecon_villes_gallo_romaines()
        },
        'lecon_fractions_equivalentes': {
            'numero': 51,
            'titre': 'Fractions équivalentes',
            'matiere': 'Math',
            'niveau': 'CE2-CM1',
            'description': 'Comprendre et construire des fractions équivalentes',
            'generateur': lambda: generer_contenu_lecon_fractions_equivalentes()
        },
        'lecon_nombres_jusqua_10000': {
            'numero': 52,
            'titre': 'Les nombres jusqu\'à 10 000',
            'matiere': 'Math',
            'niveau': 'CE2-CM1',
            'description': 'Comprendre les relations entre les unités de numération et les représentations des nombres',
            'generateur': lambda: generer_contenu_lecon_nombres_jusqua_10000()
        },
        'lecon_cm7': {
            'numero': 53,
            'titre': 'CM 8 : Ajouter 9, 19, 29 ou 39',
            'matiere': 'Math',
            'niveau': 'CE1-CE2',
            'description': 'Stratégie de calcul mental : ajouter 10/20/30/40 puis soustraire 1',
            'generateur': lambda: generer_contenu_lecon_cm8()
        },
        'lecon_cm8': {
            'numero': 54,
            'titre': 'CM 9 : Ajouter 8, 18, 28 ou 38',
            'matiere': 'Math',
            'niveau': 'CE1-CE2',
            'description': 'Stratégie de calcul mental : ajouter 10/20/30/40 puis soustraire 2',
            'generateur': lambda: generer_contenu_lecon_cm9()
        },
        'lecon_cm11': {
            'numero': 55,
            'titre': 'CM 11 : Soustraire 9, 19, 29, 39 ou 49',
            'matiere': 'Math',
            'niveau': 'CE1-CE2',
            'description': 'Stratégie de calcul mental : soustraire 10/20/30/40/50 puis ajouter 1',
            'generateur': lambda: generer_contenu_lecon_cm11()
        },
        'lecon_passe_compose_etre_avoir': {
            'numero': 26,
            'titre': 'Le passé composé avec être et avoir',
            'matiere': 'Français',
            'niveau': 'CE2-CM1',
            'description': 'Apprendre à utiliser être et avoir au passé composé',
            'generateur': lambda: generer_contenu_lecon_passe_compose_etre_avoir()
        },
        'lecon_passe_compose_reguliers': {
            'numero': 27,
            'titre': 'Le passé composé des verbes réguliers',
            'matiere': 'Français',
            'niveau': 'CE2-CM1',
            'description': 'Formation du participe passé des verbes réguliers',
            'generateur': lambda: generer_contenu_lecon_passe_compose_reguliers()
        },
        'lecon_formes_phrases': {
            'numero': 4,
            'titre': 'Les formes des phrases',
            'matiere': 'Français',
            'niveau': 'CE1-CE2',
            'description': 'Je connais la forme négative et la forme exclamative',
            'generateur': lambda: generer_contenu_lecon_formes_phrases()
        },
        'lecon_classe_mots': {
            'numero': 5,
            'titre': 'La classe des mots',
            'matiere': 'Français',
            'niveau': 'CE1-CE2',
            'description': 'Je connais différentes classes de mots',
            'generateur': lambda: generer_contenu_lecon_classe_mots()
        },
        'lecon_complements': {
            'numero': 10,
            'titre': 'Les compléments',
            'matiere': 'Français',
            'niveau': 'CE2',
            'description': "J'identifie les compléments",
            'generateur': lambda: generer_contenu_lecon_complements()
        }
    }
    
    # Vérifier si c'est une leçon connue
    if exercice.id in lecons_generiques:
        lecon_info = lecons_generiques[exercice.id]
        contenu_html = lecon_info['generateur']()
        
        return {
            'numero': lecon_info['numero'],
            'titre': lecon_info['titre'],
            'matiere': lecon_info['matiere'],
            'niveau': lecon_info['niveau'],
            'description': lecon_info['description'],
            'contenu': contenu_html,
            'exercices': []
        }
    
    # Si aucune leçon générique n'est trouvée, générer un contenu par défaut basé sur l'exercice
    return generer_contenu_lecon_par_defaut(exercice)

def generer_contenu_poeme_rentree():
    """Génère le contenu HTML pour le poème de rentrée"""
    aram_francais = AramFrancais()
    poeme_data = aram_francais.poeme_rentree()
    
    return f"""
    <div class="poeme-lecon-content">
        <h2 style="color: #10b981; text-align: center; margin-bottom: 30px;">
            🌟 {poeme_data['methode']} 🌟
        </h2>
        
        <div class="poeme-text" style="background: linear-gradient(135deg, #f0fdf4, #dcfce7); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #10b981;">
            <pre style="font-family: 'Open Sans', sans-serif; font-size: 1.2rem; line-height: 1.8; white-space: pre-wrap; margin: 0; color: #065f46;">{poeme_data['resultat']}</pre>
        </div>
        
        <div class="poeme-etapes" style="background: white; padding: 25px; border-radius: 12px; margin-bottom: 30px; box-shadow: 0 2px 8px rgba(0,0,0,0.1);">
            <h3 style="color: #10b981; margin-bottom: 20px;"> 
                <i class="fas fa-list-ol"></i> Étapes pour réciter le poème :
            </h3>
            <ol style="line-height: 2; padding-left: 25px;">
                {' '.join([f'<li style="margin-bottom: 10px; color: #374151;">{etape}</li>' for etape in poeme_data['etapes']])}
            </ol>
        </div>
        
        <div class="poeme-message" style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> {poeme_data['message_aram']}
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_verbe():
    """Génère le contenu HTML pour la leçon sur le verbe"""
    return """
    <div class="lecon-verbe-content">
        <h2 style="color: #10b981; text-align: center; margin-bottom: 30px;">
            🎯 Le Verbe
        </h2>
        
        <div style="background: linear-gradient(135deg, #f0fdf4, #dcfce7); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #10b981;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #065f46; margin-bottom: 20px;">
                Le verbe exprime une <strong>action</strong> ou un <strong>état</strong>.
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Exemples :
                </h3>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li><strong>Manger</strong> → action (je mange une pomme)</li>
                    <li><strong>Courir</strong> → action (il court vite)</li>
                    <li><strong>Être</strong> → état (je suis content)</li>
                    <li><strong>Avoir</strong> → état (j'ai un chat)</li>
                </ul>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-question-circle"></i> Comment trouver le verbe ?
                </h3>
                <p style="line-height: 1.8; color: #374151;">
                    Pour trouver le verbe dans une phrase, pose-toi la question : <strong>"Qu'est-ce qui se passe ?"</strong> ou <strong>"Que fait-on ?"</strong>
                </p>
                <p style="line-height: 1.8; color: #374151; margin-top: 15px;">
                    <strong>Exemple :</strong> "Lucas mange une pomme."<br>
                    Que fait Lucas ? Il <strong>mange</strong> → Le verbe est "mange" !
                </p>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Bravo ! Tu comprends maintenant ce qu'est un verbe ! 🎯"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_present():
    """Génère le contenu HTML pour la leçon sur le présent"""
    return """
    <div class="lecon-present-content">
        <h2 style="color: #10b981; text-align: center; margin-bottom: 30px;">
            📝 Le Présent
        </h2>
        
        <div style="background: linear-gradient(135deg, #f0fdf4, #dcfce7); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #10b981;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #065f46; margin-bottom: 20px;">
                Le présent indique une action qui se passe <strong>maintenant</strong>.
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-table"></i> Conjugaison au présent :
                </h3>
                <p style="line-height: 1.8; color: #374151; margin-bottom: 15px;">
                    <strong>Exemple avec le verbe "CHANTER" :</strong>
                </p>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li>Je <strong>chante</strong></li>
                    <li>Tu <strong>chantes</strong></li>
                    <li>Il/Elle <strong>chante</strong></li>
                    <li>Nous <strong>chantons</strong></li>
                    <li>Vous <strong>chantez</strong></li>
                    <li>Ils/Elles <strong>chantent</strong></li>
                </ul>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Astuce :
                </h3>
                <p style="line-height: 1.8; color: #374151;">
                    Au présent, on ajoute généralement les terminaisons : <strong>-e, -es, -e, -ons, -ez, -ent</strong>
                </p>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Excellent ! Tu maîtrises le présent ! 📝"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_imparfait():
    """Génère le contenu HTML pour la leçon sur l'imparfait"""
    return """
    <div class="lecon-imparfait-content">
        <h2 style="color: #10b981; text-align: center; margin-bottom: 30px;">
            ⏰ L'Imparfait
        </h2>
        
        <div style="background: linear-gradient(135deg, #f0fdf4, #dcfce7); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #10b981;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #065f46; margin-bottom: 20px;">
                L'imparfait indique une action qui se passait <strong>dans le passé</strong> et qui durait.
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-table"></i> Conjugaison à l'imparfait :
                </h3>
                <p style="line-height: 1.8; color: #374151; margin-bottom: 15px;">
                    <strong>Exemple avec le verbe "CHANTER" :</strong>
                </p>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li>Je <strong>chantais</strong></li>
                    <li>Tu <strong>chantais</strong></li>
                    <li>Il/Elle <strong>chantait</strong></li>
                    <li>Nous <strong>chantions</strong></li>
                    <li>Vous <strong>chantiez</strong></li>
                    <li>Ils/Elles <strong>chantaient</strong></li>
                </ul>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Astuce :
                </h3>
                <p style="line-height: 1.8; color: #374151;">
                    À l'imparfait, on utilise le radical du verbe + les terminaisons : <strong>-ais, -ais, -ait, -ions, -iez, -aient</strong>
                </p>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Super ! Tu connais maintenant l'imparfait ! ⏰"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_pluriel():
    """Génère le contenu HTML pour la leçon sur le pluriel"""
    return """
    <div class="lecon-pluriel-content">
        <h2 style="color: #10b981; text-align: center; margin-bottom: 30px;">
            📚 Le Pluriel
        </h2>
        
        <div style="background: linear-gradient(135deg, #f0fdf4, #dcfce7); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #10b981;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #065f46; margin-bottom: 20px;">
                Le pluriel indique qu'il y a <strong>plusieurs</strong> choses ou personnes.
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-list-ol"></i> Règles du pluriel :
                </h3>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li>Généralement, on ajoute un <strong>-s</strong> : chat → <strong>chats</strong></li>
                    <li>Si le nom se termine par <strong>-s, -x, -z</strong> : pas de changement (un prix → des prix)</li>
                    <li>Si le nom se termine par <strong>-eau</strong> : on ajoute <strong>-x</strong> (un château → des châteaux)</li>
                    <li>Si le nom se termine par <strong>-al</strong> : on change en <strong>-aux</strong> (un cheval → des chevaux)</li>
                </ul>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #10b981; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Exemples :
                </h3>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li>un chat → des <strong>chats</strong></li>
                    <li>une pomme → des <strong>pommes</strong></li>
                    <li>un château → des <strong>châteaux</strong></li>
                    <li>un cheval → des <strong>chevaux</strong></li>
                </ul>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Parfait ! Tu maîtrises le pluriel ! 📚"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_villes_gallo_romaines():
    """Génère le contenu HTML pour la leçon interactive des villes gallo-romaines"""
    return render_template('lecon_villes_gallo_romaines.html')

def generer_contenu_lecon_fractions_equivalentes():
    """Génère le contenu HTML pour la leçon interactive sur les fractions équivalentes"""
    return render_template('lecon_fractions_equivalentes.html')

def generer_contenu_lecon_nombres_jusqua_10000():
    """Génère le contenu HTML pour la leçon interactive sur les nombres jusqu'à 10 000"""
    return render_template('lecon_nombres_jusqua_10000.html')

def generer_contenu_lecon_cm8():
    """Génère le contenu HTML pour CM 8 : Ajouter 9, 19, 29, 39"""
    return render_template('lecon_cm8.html')

def generer_contenu_lecon_cm9():
    """Génère le contenu HTML pour CM 9 : Ajouter 8, 18, 28, 38"""
    return render_template('lecon_cm9.html')

def generer_contenu_lecon_cm11():
    """Génère le contenu HTML pour CM 11 : Soustraire 9, 19, 29, 39, 49"""
    return render_template('lecon_cm11.html')

def generer_contenu_lecon_mesures_cm_mm():
    """Génère le contenu HTML pour la leçon cm / mm"""
    return render_template('lecon_mesures_cm_mm.html')

def generer_contenu_lecon_passe_compose_etre_avoir():
    """Génère le contenu HTML pour la leçon sur le passé composé avec être et avoir"""
    return """
    <div class="lecon-passe-compose-content">
        <h2 style="color: #8b5cf6; text-align: center; margin-bottom: 30px;">
            ⏳ Le Passé Composé avec Être et Avoir
        </h2>
        
        <div style="background: linear-gradient(135deg, #faf5ff, #f3e8ff); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #8b5cf6;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #6b21a8; margin-bottom: 20px;">
                Le passé composé indique une action qui s'est passée <strong>dans le passé</strong> et qui est terminée.
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-key"></i> Les deux auxiliaires :
                </h3>
                <p style="line-height: 1.8; color: #374151; margin-bottom: 15px;">
                    Le passé composé se forme avec <strong>être</strong> ou <strong>avoir</strong> + le participe passé.
                </p>
                <div style="display: grid; grid-template-columns: 1fr 1fr; gap: 15px; margin-top: 15px;">
                    <div style="background: #fef3c7; padding: 15px; border-radius: 8px; border-left: 4px solid #f59e0b;">
                        <h4 style="color: #92400e; margin-bottom: 10px;">Avec AVOIR</h4>
                        <p style="line-height: 1.6; color: #374151; font-size: 0.95rem;">
                            La plupart des verbes utilisent <strong>avoir</strong> :<br>
                            J'ai <strong>mangé</strong><br>
                            Tu as <strong>joué</strong><br>
                            Il a <strong>parlé</strong>
                        </p>
                    </div>
                    <div style="background: #dbeafe; padding: 15px; border-radius: 8px; border-left: 4px solid #3b82f6;">
                        <h4 style="color: #1e40af; margin-bottom: 10px;">Avec ÊTRE</h4>
                        <p style="line-height: 1.6; color: #374151; font-size: 0.95rem;">
                            Certains verbes utilisent <strong>être</strong> :<br>
                            Je suis <strong>allé(e)</strong><br>
                            Tu es <strong>venu(e)</strong><br>
                            Il est <strong>parti</strong>
                        </p>
                    </div>
                </div>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-table"></i> Conjugaison avec AVOIR :
                </h3>
                <p style="line-height: 1.8; color: #374151; margin-bottom: 15px;">
                    <strong>Exemple avec le verbe "MANGER" :</strong>
                </p>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li>J'<strong>ai mangé</strong></li>
                    <li>Tu <strong>as mangé</strong></li>
                    <li>Il/Elle <strong>a mangé</strong></li>
                    <li>Nous <strong>avons mangé</strong></li>
                    <li>Vous <strong>avez mangé</strong></li>
                    <li>Ils/Elles <strong>ont mangé</strong></li>
                </ul>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-table"></i> Conjugaison avec ÊTRE :
                </h3>
                <p style="line-height: 1.8; color: #374151; margin-bottom: 15px;">
                    <strong>Exemple avec le verbe "ALLER" :</strong>
                </p>
                <ul style="line-height: 2; padding-left: 25px;">
                    <li>Je suis <strong>allé(e)</strong></li>
                    <li>Tu es <strong>allé(e)</strong></li>
                    <li>Il est <strong>allé</strong> / Elle est <strong>allée</strong></li>
                    <li>Nous sommes <strong>allé(e)s</strong></li>
                    <li>Vous êtes <strong>allé(e)s</strong></li>
                    <li>Ils sont <strong>allés</strong> / Elles sont <strong>allées</strong></li>
                </ul>
                <div style="background: #fef3c7; padding: 12px; border-radius: 8px; margin-top: 15px;">
                    <p style="margin: 0; color: #92400e; font-size: 0.9rem;">
                        <strong>💡 Astuce :</strong> Avec être, le participe passé s'accorde avec le sujet !
                    </p>
                </div>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Comment choisir entre être et avoir ?
                </h3>
                <div style="line-height: 1.8; color: #374151;">
                    <p><strong>Verbes qui utilisent ÊTRE :</strong></p>
                    <p style="margin-left: 20px; margin-top: 8px;">
                        Les verbes de mouvement : aller, venir, partir, arriver, entrer, sortir, monter, descendre, rester, tomber, naître, mourir...
                    </p>
                    <p style="margin-top: 15px;"><strong>Astuce :</strong> Pense à la maison d'être ! 🏠</p>
                </div>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Excellent ! Tu maîtrises le passé composé avec être et avoir ! ⏳"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_passe_compose_reguliers():
    """Génère le contenu HTML pour la leçon sur le passé composé des verbes réguliers"""
    return """
    <div class="lecon-passe-compose-reguliers-content">
        <h2 style="color: #8b5cf6; text-align: center; margin-bottom: 30px;">
            📝 Le Passé Composé des Verbes Réguliers
        </h2>
        
        <div style="background: linear-gradient(135deg, #faf5ff, #f3e8ff); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #8b5cf6;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #6b21a8; margin-bottom: 20px;">
                Les verbes réguliers au passé composé suivent des règles simples pour former le participe passé.
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-magic"></i> Les trois groupes de verbes réguliers :
                </h3>
                
                <div style="margin-bottom: 20px;">
                    <h4 style="color: #6b21a8; margin-bottom: 10px;">1️⃣ Verbes en -ER (1er groupe)</h4>
                    <p style="line-height: 1.8; color: #374151; margin-bottom: 10px;">
                        <strong>Règle :</strong> On remplace -er par <strong>-é</strong>
                    </p>
                    <ul style="line-height: 2; padding-left: 25px; margin-bottom: 15px;">
                        <li><strong>manger</strong> → mangé</li>
                        <li><strong>jouer</strong> → joué</li>
                        <li><strong>chanter</strong> → chanté</li>
                        <li><strong>aimer</strong> → aimé</li>
                    </ul>
                    <div style="background: #f0fdf4; padding: 12px; border-radius: 8px;">
                        <p style="margin: 0; color: #065f46; font-size: 0.9rem;">
                            <strong>Exemple :</strong> J'ai <strong>mangé</strong> une pomme. / Tu as <strong>joué</strong> au foot.
                        </p>
                    </div>
                </div>
                
                <div style="margin-bottom: 20px;">
                    <h4 style="color: #6b21a8; margin-bottom: 10px;">2️⃣ Verbes en -IR (2ème groupe)</h4>
                    <p style="line-height: 1.8; color: #374151; margin-bottom: 10px;">
                        <strong>Règle :</strong> On remplace -ir par <strong>-i</strong>
                    </p>
                    <ul style="line-height: 2; padding-left: 25px; margin-bottom: 15px;">
                        <li><strong>finir</strong> → fini</li>
                        <li><strong>choisir</strong> → choisi</li>
                        <li><strong>réussir</strong> → réussi</li>
                        <li><strong>grandir</strong> → grandi</li>
                    </ul>
                    <div style="background: #f0fdf4; padding: 12px; border-radius: 8px;">
                        <p style="margin: 0; color: #065f46; font-size: 0.9rem;">
                            <strong>Exemple :</strong> Il a <strong>fini</strong> ses devoirs. / Nous avons <strong>choisi</strong> un livre.
                        </p>
                    </div>
                </div>
                
                <div>
                    <h4 style="color: #6b21a8; margin-bottom: 10px;">3️⃣ Verbes en -RE (3ème groupe)</h4>
                    <p style="line-height: 1.8; color: #374151; margin-bottom: 10px;">
                        <strong>Règle :</strong> On remplace -re par <strong>-u</strong>
                    </p>
                    <ul style="line-height: 2; padding-left: 25px; margin-bottom: 15px;">
                        <li><strong>vendre</strong> → vendu</li>
                        <li><strong>attendre</strong> → attendu</li>
                        <li><strong>répondre</strong> → répondu</li>
                        <li><strong>perdre</strong> → perdu</li>
                    </ul>
                    <div style="background: #f0fdf4; padding: 12px; border-radius: 8px;">
                        <p style="margin: 0; color: #065f46; font-size: 0.9rem;">
                            <strong>Exemple :</strong> Vous avez <strong>vendu</strong> votre vélo. / Ils ont <strong>attendu</strong> le bus.
                        </p>
                    </div>
                </div>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-table"></i> Tableau récapitulatif :
                </h3>
                <table style="width: 100%; border-collapse: collapse; margin-top: 15px;">
                    <thead>
                        <tr style="background: #f3e8ff;">
                            <th style="padding: 10px; text-align: left; border: 1px solid #e9d5ff;">Groupe</th>
                            <th style="padding: 10px; text-align: left; border: 1px solid #e9d5ff;">Infinitif</th>
                            <th style="padding: 10px; text-align: left; border: 1px solid #e9d5ff;">Participe passé</th>
                            <th style="padding: 10px; text-align: left; border: 1px solid #e9d5ff;">Exemple</th>
                        </tr>
                    </thead>
                    <tbody>
                        <tr>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">1er groupe</td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">-er</td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;"><strong>-é</strong></td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">manger → mangé</td>
                        </tr>
                        <tr style="background: #faf5ff;">
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">2ème groupe</td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">-ir</td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;"><strong>-i</strong></td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">finir → fini</td>
                        </tr>
                        <tr>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">3ème groupe</td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">-re</td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;"><strong>-u</strong></td>
                            <td style="padding: 10px; border: 1px solid #e9d5ff;">vendre → vendu</td>
                        </tr>
                    </tbody>
                </table>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #8b5cf6; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Astuce pour retenir :
                </h3>
                <div style="line-height: 1.8; color: #374151;">
                    <p><strong>Méthode simple :</strong></p>
                    <ul style="line-height: 2; padding-left: 25px; margin-top: 10px;">
                        <li>Verbe en <strong>-er</strong> → participe en <strong>-é</strong></li>
                        <li>Verbe en <strong>-ir</strong> → participe en <strong>-i</strong></li>
                        <li>Verbe en <strong>-re</strong> → participe en <strong>-u</strong></li>
                    </ul>
                    <p style="margin-top: 15px; background: #fef3c7; padding: 12px; border-radius: 8px;">
                        <strong>💡 Rappel :</strong> La plupart des verbes réguliers utilisent <strong>avoir</strong> comme auxiliaire !
                    </p>
                </div>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Super ! Tu connais maintenant le passé composé des verbes réguliers ! 📝"
            </p>
        </div>
    </div>
    """

def generer_pdf_entrainement_cm9():
    """Génère un PDF d'entraînement professionnel pour CM 9"""
    if not REPORTLAB_AVAILABLE:
        return None
    
    buffer = BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4,
                            rightMargin=2*cm, leftMargin=2*cm,
                            topMargin=2*cm, bottomMargin=2*cm)
    
    # Styles
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        'CustomTitle',
        parent=styles['Heading1'],
        fontSize=24,
        textColor=colors.HexColor('#1e3a8a'),
        spaceAfter=30,
        alignment=1  # Centré
    )
    heading_style = ParagraphStyle(
        'CustomHeading',
        parent=styles['Heading2'],
        fontSize=16,
        textColor=colors.HexColor('#1e40af'),
        spaceAfter=12,
        spaceBefore=20
    )
    normal_style = styles['Normal']
    normal_style.fontSize = 12
    normal_style.leading = 16
    
    # Contenu
    story = []
    
    # En-tête
    story.append(Paragraph("CM 8 : Ajouter 9, 19, 29 ou 39", title_style))
    story.append(Paragraph("Stratégie de calcul mental : ajouter 10/20/30/40 puis soustraire 1", 
                           ParagraphStyle('Subtitle', parent=normal_style, fontSize=14, 
                                        textColor=colors.HexColor('#1e40af'), alignment=1)))
    story.append(Spacer(1, 0.5*cm))
    
    # Section stratégie
    story.append(Paragraph("📚 La stratégie", heading_style))
    story.append(Paragraph("Pour ajouter un nombre qui se termine par <b>9</b> (9, 19, 29, 39...), "
                           "on peut utiliser une astuce : <b>ajouter le multiple de 10 suivant puis soustraire 1</b> !", 
                           normal_style))
    story.append(Spacer(1, 0.3*cm))
    
    # Exercices d'entraînement
    story.append(Paragraph("📝 Exercices d'entraînement", heading_style))
    
    # Générer 20 exercices variés
    exercices = []
    types_exercices = [
        (9, "+10 -1"),
        (19, "+20 -1"),
        (29, "+30 -1"),
        (39, "+40 -1")
    ]
    
    for i in range(20):
        nombre_a_ajouter, methode = random.choice(types_exercices)
        nombre_base = random.randint(10, 200)
        resultat = nombre_base + nombre_a_ajouter
        
        exercices.append([
            f"{i+1}. {nombre_base} + {nombre_a_ajouter} = _____",
            f"Indice : {methode}",
            f"Réponse : {resultat}"
        ])
    
    # Tableau des exercices
    data = [["Exercice", "Indice", "Réponse"]]
    for ex in exercices:
        data.append(ex)
    
    table = Table(data, colWidths=[8*cm, 4*cm, 3*cm])
    table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1e40af')),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
        ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTSIZE', (0, 0), (-1, 0), 12),
        ('BOTTOMPADDING', (0, 0), (-1, 0), 12),
        ('BACKGROUND', (0, 1), (-1, -1), colors.beige),
        ('GRID', (0, 0), (-1, -1), 1, colors.black),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#f8fafc')]),
    ]))
    
    story.append(table)
    story.append(Spacer(1, 0.5*cm))
    
    # Note
    story.append(Paragraph("<i>Note : Les réponses sont fournies pour vérification. "
                          "Essaie de résoudre les exercices avant de regarder les réponses !</i>", 
                          ParagraphStyle('Note', parent=normal_style, fontSize=10, 
                                        textColor=colors.grey, fontName='Helvetica-Oblique')))
    
    # Construire le PDF
    doc.build(story)
    buffer.seek(0)
    return buffer

def generer_pdf_entrainement_cm9():
    """Génère un PDF d'entraînement professionnel pour CM 9"""
    if not REPORTLAB_AVAILABLE:
        return None
    
    buffer = BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4,
                            rightMargin=2*cm, leftMargin=2*cm,
                            topMargin=2*cm, bottomMargin=2*cm)
    
    # Styles
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        'CustomTitle',
        parent=styles['Heading1'],
        fontSize=24,
        textColor=colors.HexColor('#1e3a8a'),
        spaceAfter=30,
        alignment=1
    )
    heading_style = ParagraphStyle(
        'CustomHeading',
        parent=styles['Heading2'],
        fontSize=16,
        textColor=colors.HexColor('#1e40af'),
        spaceAfter=12,
        spaceBefore=20
    )
    normal_style = styles['Normal']
    normal_style.fontSize = 12
    normal_style.leading = 16
    
    # Contenu
    story = []
    
    # En-tête
    story.append(Paragraph("CM 9 : Ajouter 8, 18, 28 ou 38", title_style))
    story.append(Paragraph("Stratégie de calcul mental : ajouter 10/20/30/40 puis soustraire 2", 
                           ParagraphStyle('Subtitle', parent=normal_style, fontSize=14, 
                                        textColor=colors.HexColor('#1e40af'), alignment=1)))
    story.append(Spacer(1, 0.5*cm))
    
    # Section stratégie
    story.append(Paragraph("📚 La stratégie", heading_style))
    story.append(Paragraph("Pour ajouter un nombre qui se termine par <b>8</b> (8, 18, 28, 38...), "
                           "on peut utiliser une astuce : <b>ajouter le multiple de 10 suivant puis soustraire 2</b> !", 
                           normal_style))
    story.append(Spacer(1, 0.3*cm))
    
    # Exercices d'entraînement
    story.append(Paragraph("📝 Exercices d'entraînement", heading_style))
    
    # Générer 20 exercices variés
    exercices = []
    types_exercices = [
        (8, "+10 -2"),
        (18, "+20 -2"),
        (28, "+30 -2"),
        (38, "+40 -2")
    ]
    
    for i in range(20):
        nombre_a_ajouter, methode = random.choice(types_exercices)
        nombre_base = random.randint(10, 200)
        resultat = nombre_base + nombre_a_ajouter
        
        exercices.append([
            f"{i+1}. {nombre_base} + {nombre_a_ajouter} = _____",
            f"Indice : {methode}",
            f"Réponse : {resultat}"
        ])
    
    # Tableau des exercices
    data = [["Exercice", "Indice", "Réponse"]]
    for ex in exercices:
        data.append(ex)
    
    table = Table(data, colWidths=[8*cm, 4*cm, 3*cm])
    table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1e40af')),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
        ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTSIZE', (0, 0), (-1, 0), 12),
        ('BOTTOMPADDING', (0, 0), (-1, 0), 12),
        ('BACKGROUND', (0, 1), (-1, -1), colors.beige),
        ('GRID', (0, 0), (-1, -1), 1, colors.black),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#f8fafc')]),
    ]))
    
    story.append(table)
    story.append(Spacer(1, 0.5*cm))
    
    # Note
    story.append(Paragraph("<i>Note : Les réponses sont fournies pour vérification. "
                          "Essaie de résoudre les exercices avant de regarder les réponses !</i>", 
                          ParagraphStyle('Note', parent=normal_style, fontSize=10, 
                                        textColor=colors.grey, fontName='Helvetica-Oblique')))
    
    # Construire le PDF
    doc.build(story)
    buffer.seek(0)
    return buffer

def generer_pdf_entrainement_cm11():
    """Génère un PDF d'entraînement professionnel pour CM 11"""
    if not REPORTLAB_AVAILABLE:
        return None
    
    buffer = BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4,
                            rightMargin=2*cm, leftMargin=2*cm,
                            topMargin=2*cm, bottomMargin=2*cm)
    
    # Styles
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        'CustomTitle',
        parent=styles['Heading1'],
        fontSize=24,
        textColor=colors.HexColor('#92400e'),
        spaceAfter=30,
        alignment=1
    )
    heading_style = ParagraphStyle(
        'CustomHeading',
        parent=styles['Heading2'],
        fontSize=16,
        textColor=colors.HexColor('#d97706'),
        spaceAfter=12,
        spaceBefore=20
    )
    normal_style = styles['Normal']
    normal_style.fontSize = 12
    normal_style.leading = 16
    
    # Contenu
    story = []
    
    # En-tête
    story.append(Paragraph("CM 11 : Soustraire 9, 19, 29, 39 ou 49", title_style))
    story.append(Paragraph("Stratégie de calcul mental : soustraire 10/20/30/40/50 puis ajouter 1", 
                           ParagraphStyle('Subtitle', parent=normal_style, fontSize=14, 
                                        textColor=colors.HexColor('#d97706'), alignment=1)))
    story.append(Spacer(1, 0.5*cm))
    
    # Section stratégie
    story.append(Paragraph("📚 La stratégie", heading_style))
    story.append(Paragraph("Pour soustraire un nombre qui se termine par <b>9</b> (9, 19, 29, 39, 49...), "
                           "on peut utiliser une astuce : <b>soustraire le multiple de 10 suivant puis ajouter 1</b> !", 
                           normal_style))
    story.append(Spacer(1, 0.3*cm))
    
    # Exercices d'entraînement
    story.append(Paragraph("📝 Exercices d'entraînement", heading_style))
    
    # Générer 20 exercices variés
    exercices = []
    types_exercices = [
        (9, "-10 +1"),
        (19, "-20 +1"),
        (29, "-30 +1"),
        (39, "-40 +1"),
        (49, "-50 +1")
    ]
    
    for i in range(20):
        nombre_a_soustraire, methode = random.choice(types_exercices)
        nombre_base = random.randint(20, 200)
        resultat = nombre_base - nombre_a_soustraire
        
        exercices.append([
            f"{i+1}. {nombre_base} - {nombre_a_soustraire} = _____",
            f"Indice : {methode}",
            f"Réponse : {resultat}"
        ])
    
    # Tableau des exercices
    data = [["Exercice", "Indice", "Réponse"]]
    for ex in exercices:
        data.append(ex)
    
    table = Table(data, colWidths=[8*cm, 4*cm, 3*cm])
    table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#d97706')),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
        ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTSIZE', (0, 0), (-1, 0), 12),
        ('BOTTOMPADDING', (0, 0), (-1, 0), 12),
        ('BACKGROUND', (0, 1), (-1, -1), colors.beige),
        ('GRID', (0, 0), (-1, -1), 1, colors.black),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#fffbeb')]),
    ]))
    
    story.append(table)
    story.append(Spacer(1, 0.5*cm))
    
    # Note
    story.append(Paragraph("<i>Note : Les réponses sont fournies pour vérification. "
                          "Essaie de résoudre les exercices avant de regarder les réponses !</i>", 
                          ParagraphStyle('Note', parent=normal_style, fontSize=10, 
                                        textColor=colors.grey, fontName='Helvetica-Oblique')))
    
    # Construire le PDF
    doc.build(story)
    buffer.seek(0)
    return buffer

def generer_pdf_entrainement_mesures_cm_mm():
    """Génère un PDF d'entraînement pour les mesures cm / mm"""
    if not REPORTLAB_AVAILABLE:
        return None
    
    buffer = BytesIO()
    doc = SimpleDocTemplate(buffer, pagesize=A4,
                            rightMargin=2*cm, leftMargin=2*cm,
                            topMargin=2*cm, bottomMargin=2*cm)
    
    styles = getSampleStyleSheet()
    title_style = ParagraphStyle(
        'CustomTitle',
        parent=styles['Heading1'],
        fontSize=22,
        textColor=colors.HexColor('#0f766e'),
        spaceAfter=24,
        alignment=1
    )
    heading_style = ParagraphStyle(
        'CustomHeading',
        parent=styles['Heading2'],
        fontSize=16,
        textColor=colors.HexColor('#0f766e'),
        spaceAfter=12,
        spaceBefore=18
    )
    normal_style = styles['Normal']
    normal_style.fontSize = 12
    normal_style.leading = 16
    
    story = []
    story.append(Paragraph("Mesures : centimètre et millimètre", title_style))
    story.append(Paragraph("Objectif : lire des longueurs et convertir cm ↔ mm", 
                          ParagraphStyle('Subtitle', parent=normal_style, fontSize=13, 
                                         textColor=colors.HexColor('#0f766e'), alignment=1)))
    story.append(Spacer(1, 0.4*cm))
    
    story.append(Paragraph("📌 Rappel", heading_style))
    story.append(Paragraph("<b>1 cm = 10 mm</b>. Le centimètre est dix fois plus grand que le millimètre.", normal_style))
    story.append(Spacer(1, 0.3*cm))
    
    story.append(Paragraph("📝 Exercices d'entraînement", heading_style))
    
    exercices = []
    # 10 conversions cm -> mm
    for i in range(10):
        cm_val = random.randint(1, 9)
        mm_val = cm_val * 10
        exercices.append([
            f"{i+1}. {cm_val} cm = ____ mm",
            "× 10",
            f"Réponse : {mm_val} mm"
        ])
    
    # 10 conversions mm -> cm et mm
    for i in range(10, 20):
        mm_total = random.randint(12, 98)
        cm_val = mm_total // 10
        mm_reste = mm_total % 10
        exercices.append([
            f"{i+1}. {mm_total} mm = ____ cm ____ mm",
            "÷ 10",
            f"Réponse : {cm_val} cm {mm_reste} mm"
        ])
    
    data = [["Exercice", "Indice", "Réponse"]]
    data.extend(exercices)
    
    table = Table(data, colWidths=[8*cm, 3*cm, 4*cm])
    table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#0f766e')),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
        ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTSIZE', (0, 0), (-1, 0), 12),
        ('BOTTOMPADDING', (0, 0), (-1, 0), 10),
        ('BACKGROUND', (0, 1), (-1, -1), colors.beige),
        ('GRID', (0, 0), (-1, -1), 1, colors.black),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#f0fdfa')]),
    ]))
    
    story.append(table)
    story.append(Spacer(1, 0.5*cm))
    
    story.append(Paragraph("<i>Note : Les réponses sont fournies pour vérification. "
                          "Essaie de résoudre les exercices avant de regarder les réponses !</i>", 
                          ParagraphStyle('Note', parent=normal_style, fontSize=10, 
                                        textColor=colors.grey, fontName='Helvetica-Oblique')))
    
    doc.build(story)
    buffer.seek(0)
    return buffer

@app.route('/api/pdf-entrainement/<lecon_id>')
def telecharger_pdf_entrainement(lecon_id):
    """Route pour télécharger le PDF d'entraînement"""
    if not REPORTLAB_AVAILABLE:
        return jsonify({
            'error': 'Génération de PDF non disponible',
            'message': 'La bibliothèque reportlab n\'est pas installée. Veuillez installer reportlab avec: pip install reportlab'
        }), 500
    
    if lecon_id == 'lecon_cm7':
        pdf_buffer = generer_pdf_entrainement_cm9()  # Utiliser CM9 pour CM7 aussi
        filename = 'entrainement_cm8.pdf'
    elif lecon_id == 'lecon_cm8':
        pdf_buffer = generer_pdf_entrainement_cm9()
        filename = 'entrainement_cm9.pdf'
    elif lecon_id == 'lecon_cm9':
        pdf_buffer = generer_pdf_entrainement_cm9()
        filename = 'entrainement_cm9.pdf'
    elif lecon_id == 'lecon_cm11':
        pdf_buffer = generer_pdf_entrainement_cm11()
        filename = 'entrainement_cm11.pdf'
    elif lecon_id == 'lecon_mesures_cm_mm':
        pdf_buffer = generer_pdf_entrainement_mesures_cm_mm()
        filename = 'entrainement_mesures_cm_mm.pdf'
    else:
        return jsonify({'error': 'Leçon non trouvée'}), 404
    
    try:
        if pdf_buffer is None:
            return jsonify({
                'error': 'Erreur lors de la génération du PDF',
                'message': 'Impossible de générer le PDF. Veuillez réessayer.'
            }), 500
        
        response = make_response(pdf_buffer.getvalue())
        response.headers['Content-Type'] = 'application/pdf'
        response.headers['Content-Disposition'] = f'attachment; filename={filename}'
        return response
    except Exception as e:
        return jsonify({
            'error': 'Erreur lors de la génération du PDF',
            'message': f'Une erreur est survenue: {str(e)}'
        }), 500

def generer_contenu_lecon_formes_phrases():
    """Génère le contenu HTML pour la leçon sur les formes des phrases"""
    return render_template('lecon_formes_phrases.html')

def generer_contenu_lecon_classe_mots():
    """Génère le contenu HTML pour la leçon sur la classe des mots"""
    return render_template('lecon_classe_mots.html')

def generer_contenu_lecon_complements():
    """Génère le contenu HTML pour la leçon sur les compléments"""
    return render_template('lecon_complements.html')

def generer_contenu_lecon_anglais_poeme():
    """Génère le contenu HTML pour la leçon sur le poème anglais"""
    return """
    <div class="lecon-anglais-poeme-content">
        <h2 style="color: #dc2626; text-align: center; margin-bottom: 30px;">
            🇬🇧 Learning English
        </h2>
        
        <div style="background: linear-gradient(135deg, #fef2f2, #fee2e2); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #dc2626;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #991b1b; margin-bottom: 20px;">
                Apprends l'anglais avec ce magnifique poème !
            </p>
            
            <div style="background: white; padding: 25px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #dc2626; margin-bottom: 15px;">
                    <i class="fas fa-feather-alt"></i> Poème "Learning English" :
                </h3>
                <pre style="font-family: 'Open Sans', sans-serif; font-size: 1.1rem; line-height: 1.8; white-space: pre-wrap; margin: 0; color: #374151;">
Hello, hello, how are you?
I'm fine, I'm fine, and you?
Learning English is so fun,
With words and songs, we're done!

ABC, 123,
English is for you and me!
                </pre>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #dc2626; margin-bottom: 15px;">
                    <i class="fas fa-translate"></i> Traduction :
                </h3>
                <p style="line-height: 1.8; color: #374151;">
                    Bonjour, bonjour, comment allez-vous ?<br>
                    Je vais bien, je vais bien, et vous ?<br>
                    Apprendre l'anglais est si amusant,<br>
                    Avec des mots et des chansons, nous avons fini !<br><br>
                    ABC, 123,<br>
                    L'anglais est pour toi et moi !
                </p>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Bravo ! Tu apprends l'anglais ! 🇬🇧"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_anglais_vocabulaire():
    """Génère le contenu HTML pour la leçon sur le vocabulaire anglais"""
    return """
    <div class="lecon-anglais-vocabulaire-content">
        <h2 style="color: #dc2626; text-align: center; margin-bottom: 30px;">
            📚 Vocabulaire Anglais
        </h2>
        
        <div style="background: linear-gradient(135deg, #fef2f2, #fee2e2); padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid #dc2626;">
            <p style="font-size: 1.2rem; line-height: 1.8; color: #991b1b; margin-bottom: 20px;">
                Apprends les mots anglais de base !
            </p>
            
            <div style="background: white; padding: 20px; border-radius: 8px; margin-bottom: 20px;">
                <h3 style="color: #dc2626; margin-bottom: 15px;">
                    <i class="fas fa-book"></i> Mots de base :
                </h3>
                <div style="display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 15px;">
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Hello</strong> = Bonjour
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Goodbye</strong> = Au revoir
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Please</strong> = S'il te plaît
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Thank you</strong> = Merci
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Yes</strong> = Oui
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">No</strong> = Non
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Cat</strong> = Chat
                    </div>
                    <div style="padding: 15px; background: #f9fafb; border-radius: 8px;">
                        <strong style="color: #dc2626;">Dog</strong> = Chien
                    </div>
                </div>
            </div>
            
            <div style="background: white; padding: 20px; border-radius: 8px;">
                <h3 style="color: #dc2626; margin-bottom: 15px;">
                    <i class="fas fa-lightbulb"></i> Astuce :
                </h3>
                <p style="line-height: 1.8; color: #374151;">
                    Répète les mots à voix haute plusieurs fois pour mieux les mémoriser !
                </p>
            </div>
        </div>
        
        <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
            <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                <i class="fas fa-robot"></i> Aram dit : "Excellent ! Tu apprends le vocabulaire anglais ! 📚"
            </p>
        </div>
    </div>
    """

def generer_contenu_lecon_par_defaut(exercice):
    """Génère un contenu par défaut pour une leçon non reconnue"""
    # Déterminer la couleur selon la matière
    couleur_matiere = {
        'Français': '#10b981',
        'Anglais': '#dc2626',
        'Math': '#667eea'
    }.get(exercice.matiere, '#667eea')
    
    gradient_matiere = {
        'Français': 'linear-gradient(135deg, #f0fdf4, #dcfce7)',
        'Anglais': 'linear-gradient(135deg, #fef2f2, #fee2e2)',
        'Math': 'linear-gradient(135deg, #eff6ff, #dbeafe)'
    }.get(exercice.matiere, 'linear-gradient(135deg, #f0fdf4, #dcfce7)')
    
    couleur_texte = {
        'Français': '#065f46',
        'Anglais': '#991b1b',
        'Math': '#1e40af'
    }.get(exercice.matiere, '#065f46')
    
    return {
        'numero': exercice.lecon_numero or 0,
        'titre': exercice.nom,
        'matiere': exercice.matiere,
        'niveau': exercice.niveau[0] if exercice.niveau else 'CP',
        'description': exercice.description,
        'contenu': f"""
        <div class="lecon-default-content">
            <h2 style="color: {couleur_matiere}; text-align: center; margin-bottom: 30px;">
                📖 {exercice.nom}
            </h2>
            
            <div style="background: {gradient_matiere}; padding: 30px; border-radius: 12px; margin-bottom: 30px; border-left: 5px solid {couleur_matiere};">
                <p style="font-size: 1.2rem; line-height: 1.8; color: {couleur_texte}; margin-bottom: 20px;">
                    {exercice.description}
                </p>
                
                <div style="background: white; padding: 20px; border-radius: 8px;">
                    <p style="line-height: 1.8; color: #374151;">
                        Cette leçon est en cours de préparation. Le contenu complet sera bientôt disponible !
                    </p>
                </div>
            </div>
            
            <div style="background: linear-gradient(135deg, #667eea, #764ba2); color: white; padding: 20px; border-radius: 12px; text-align: center;">
                <p style="margin: 0; font-size: 1.1rem; font-weight: 600;">
                    <i class="fas fa-robot"></i> Aram dit : "Je prépare cette leçon pour toi ! 📖"
                </p>
            </div>
        </div>
        """,
        'exercices': []
    }

@app.route('/api/exercice/component/<exercice_id>')
def api_exercice_component(exercice_id):
    """API pour récupérer le composant HTML d'un exercice"""
    exercice = get_exercice_by_id(exercice_id)
    
    if not exercice:
        return jsonify({'error': 'Exercice non trouvé'}), 404
    
    # Charger le composant selon le type d'exercice
    try:
        if exercice.type == 'methode':
            # Pour les méthodes mathématiques
            if exercice.methode_id:
                return render_template('components/methode_component.html', 
                                     exercice=exercice.to_json(),
                                     methode_id=exercice.methode_id)
            else:
                # Méthode sans methode_id - retourner un message d'erreur
                return jsonify({'error': f'Méthode "{exercice.nom}" sans identifiant de méthode'}), 400
                
        elif exercice.type == 'jeu':
            # Pour les jeux - toujours retourner le composant
            return render_template('components/jeu_component.html', 
                                 exercice=exercice.to_json())
                                 
        elif exercice.type == 'lecon':
            # Pour les leçons - Système générique avec garantie de contenu
            lecon_data = None
            
            # Chercher d'abord dans MongoDB si la leçon a un numéro
            if exercice.lecon_numero:
                query = {'numero': exercice.lecon_numero, 'active': True}
                if exercice.matiere:
                    query['matiere'] = exercice.matiere
                
                lecon_db = db.lecons.find_one(query)
                if lecon_db:
                    lecon_data = convert_objectid_to_str(lecon_db)
            
            # Si pas trouvé dans MongoDB, générer automatiquement le contenu
            if not lecon_data:
                lecon_data = generer_contenu_lecon_generique(exercice)
            
            # S'assurer qu'on a toujours du contenu (fallback final)
            if not lecon_data:
                lecon_data = generer_contenu_lecon_par_defaut(exercice)
            
            # Double vérification - ne jamais retourner None
            if not lecon_data:
                return jsonify({'error': f'Impossible de générer le contenu pour la leçon "{exercice.nom}"'}), 500
            
            return render_template('components/lecon_component.html', 
                                 exercice=exercice.to_json(),
                                 lecon_data=lecon_data)
        else:
            return jsonify({'error': f'Type d\'exercice non supporté: {exercice.type}'}), 400
            
    except Exception as e:
        # Gestion d'erreur globale pour toutes les cartes
        print(f"❌ Erreur lors du chargement de l'exercice {exercice_id}: {str(e)}")
        return jsonify({'error': f'Erreur lors du chargement de l\'exercice: {str(e)}'}), 500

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

# ============================================================================
# ROUTES OCR - AGENT D'EXTRACTION DE TEXTE
# ============================================================================

# Initialisation de l'agent OCR
OCR_AVAILABLE = False
ocr_agent = None
ocr_error_message = None

try:
    from ocr_agent import OCRAgent
    ocr_agent = OCRAgent()
    OCR_AVAILABLE = True
except ImportError as e:
    OCR_AVAILABLE = False
    ocr_error_message = f"Bibliothèques Python manquantes: {str(e)}. Installez avec: pip install pytesseract pdf2image Pillow"
    print(f"⚠️  {ocr_error_message}")
except RuntimeError as e:
    OCR_AVAILABLE = False
    ocr_error_message = str(e)
    print(f"⚠️  Agent OCR non disponible: {ocr_error_message}")
except Exception as e:
    OCR_AVAILABLE = False
    ocr_error_message = f"Erreur inattendue: {str(e)}"
    print(f"⚠️  Agent OCR non disponible: {ocr_error_message}")

@app.route('/api/admin/lecons/<lecon_id>/delete', methods=['DELETE'])
@admin_required
def api_admin_delete_lecon(lecon_id):
    """API pour supprimer une leçon"""
    try:
        # Vérifier que l'ID est valide
        try:
            lecon_oid = ObjectId(lecon_id)
        except:
            return jsonify({
                'success': False,
                'error': 'ID de leçon invalide'
            }), 400
        
        # Vérifier que la leçon existe
        lecon = db.lecons.find_one({'_id': lecon_oid})
        if not lecon:
            return jsonify({
                'success': False,
                'error': 'Leçon non trouvée'
            }), 404
        
        # Supprimer la leçon
        db.lecons.delete_one({'_id': lecon_oid})
        
        return jsonify({
            'success': True,
            'message': f'Leçon "{lecon.get("titre", "sans titre")}" supprimée avec succès'
        })
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': f'Erreur lors de la suppression: {str(e)}'
        }), 500

@app.route('/admin/ocr')
@admin_required
def admin_ocr():
    """Page admin pour l'agent OCR"""
    # Récupérer toutes les leçons pour la sélection
    lecons = list(db.lecons.find({'active': True}).sort('numero', 1))
    lecons = convert_objectid_to_str(lecons)
    
    # Log pour debug
    print(f"🔍 OCR Status - OCR_AVAILABLE: {OCR_AVAILABLE}, ocr_agent: {ocr_agent is not None}, error: {ocr_error_message}")
    
    return render_template('admin_ocr.html', 
                         lecons=lecons,
                         ocr_available=OCR_AVAILABLE,
                         ocr_error_message=ocr_error_message)

@app.route('/api/ocr/upload', methods=['POST'])
@admin_required
def api_ocr_upload():
    """API pour upload et traitement OCR d'un fichier"""
    if not OCR_AVAILABLE or not ocr_agent:
        error_msg = ocr_error_message or 'OCR non disponible. Vérifiez l\'installation de Tesseract.'
        return jsonify({
            'success': False,
            'error': error_msg
        }), 503
    
    try:
        # Vérifier qu'un fichier a été envoyé
        if 'file' not in request.files:
            return jsonify({
                'success': False,
                'error': 'Aucun fichier fourni'
            }), 400
        
        file = request.files['file']
        
        if file.filename == '':
            return jsonify({
                'success': False,
                'error': 'Nom de fichier vide'
            }), 400
        
        # Lire les données du fichier
        file_data = file.read()
        filename = file.filename
        
        # Traiter le fichier avec l'agent OCR
        try:
            result = ocr_agent.process_file(file_data, filename)
            
            if not result.get('success'):
                return jsonify({
                    'success': False,
                    'error': result.get('error', 'Erreur lors de l\'extraction OCR')
                }), 500
            
            return jsonify({
                'success': True,
                'text': result.get('text', ''),  # Texte nettoyé
                'raw_text': result.get('raw_text', ''),  # Texte brut original
                'html_text': result.get('html_text', ''),  # Version HTML formatée avec Claude
                'confidence': result.get('confidence', 0),
                'word_count': result.get('word_count', 0),
                'page_count': result.get('page_count', 1),
                'pages': result.get('pages', [])  # Chaque page contient text, raw_text, html_text
            })
        except Exception as e:
            import traceback
            error_details = traceback.format_exc()
            print(f"❌ Erreur lors du traitement OCR: {error_details}")
            return jsonify({
                'success': False,
                'error': f'Erreur lors du traitement: {str(e)}'
            }), 500
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': f'Erreur lors du traitement: {str(e)}'
        }), 500

@app.route('/api/ocr/integrate', methods=['POST'])
@admin_required
def api_ocr_integrate():
    """API pour intégrer le texte OCR dans une leçon"""
    try:
        data = request.get_json()
        
        if not data:
            return jsonify({
                'success': False,
                'error': 'Données JSON manquantes'
            }), 400
        
        text = data.get('text', '').strip()
        if not text:
            return jsonify({
                'success': False,
                'error': 'Texte vide'
            }), 400
        
        action = data.get('action', 'new')  # 'new' ou 'update'
        lecon_id = data.get('lecon_id', None)
        titre = data.get('titre', '').strip()
        matiere = data.get('matiere', 'Français')
        niveau = data.get('niveau', 'CE1')
        description = data.get('description', '').strip()
        
        if action == 'new':
            # Créer une nouvelle leçon
            if not titre:
                return jsonify({
                    'success': False,
                    'error': 'Titre requis pour une nouvelle leçon'
                }), 400
            
            # Trouver le prochain numéro de leçon
            last_lecon = db.lecons.find_one(sort=[('numero', -1)])
            next_numero = (last_lecon.get('numero', 0) + 1) if last_lecon else 1
            
            # Formater le texte pour la leçon
            if OCR_AVAILABLE and ocr_agent:
                formatted_text = ocr_agent.format_text_for_lesson(text, titre)
            else:
                # Formatage simple si OCR non disponible
                paragraphs = [p.strip() for p in text.split('\n\n') if p.strip()]
                formatted_text = '\n'.join([f'<p>{p}</p>' for p in paragraphs])
            
            # Créer la nouvelle leçon
            new_lecon = {
                'numero': next_numero,
                'titre': titre,
                'matiere': matiere,
                'niveau': niveau,
                'description': description or f'Leçon créée depuis OCR - {datetime.utcnow().strftime("%Y-%m-%d")}',
                'contenu': formatted_text,
                'exercices': [],
                'date_creation': datetime.utcnow(),
                'active': True
            }
            
            result = db.lecons.insert_one(new_lecon)
            
            return jsonify({
                'success': True,
                'message': f'Leçon "{titre}" créée avec succès',
                'lecon_id': str(result.inserted_id),
                'numero': next_numero
            })
        
        elif action == 'update':
            # Mettre à jour une leçon existante
            if not lecon_id:
                return jsonify({
                    'success': False,
                    'error': 'ID de leçon requis pour la mise à jour'
                }), 400
            
            try:
                lecon_oid = ObjectId(lecon_id)
            except:
                return jsonify({
                    'success': False,
                    'error': 'ID de leçon invalide'
                }), 400
            
            lecon = db.lecons.find_one({'_id': lecon_oid})
            if not lecon:
                return jsonify({
                    'success': False,
                    'error': 'Leçon non trouvée'
                }), 404
            
            # Formater le texte
            if OCR_AVAILABLE and ocr_agent:
                formatted_text = ocr_agent.format_text_for_lesson(text, titre or lecon.get('titre'))
            else:
                paragraphs = [p.strip() for p in text.split('\n\n') if p.strip()]
                formatted_text = '\n'.join([f'<p>{p}</p>' for p in paragraphs])
            
            # Mettre à jour la leçon
            update_data = {
                'contenu': formatted_text
            }
            
            if titre:
                update_data['titre'] = titre
            if matiere:
                update_data['matiere'] = matiere
            if niveau:
                update_data['niveau'] = niveau
            if description:
                update_data['description'] = description
            
            db.lecons.update_one(
                {'_id': lecon_oid},
                {'$set': update_data}
            )
            
            return jsonify({
                'success': True,
                'message': f'Leçon "{lecon.get("titre", "sans titre")}" mise à jour avec succès',
                'lecon_id': lecon_id
            })
        
        else:
            return jsonify({
                'success': False,
                'error': f'Action invalide: {action}'
            }), 400
    
    except Exception as e:
        return jsonify({
            'success': False,
            'error': f'Erreur lors de l\'intégration: {str(e)}'
        }), 500

if __name__ == '__main__':
    port = int(os.getenv('PORT', 80))
    # Ne jamais forcer debug=True en production (risque majeur: debugger exposé)
    flask_env = (os.getenv('FLASK_ENV') or os.getenv('ENV') or '').lower()
    debug_flag = (os.getenv('FLASK_DEBUG') or os.getenv('DEBUG') or '').strip()
    debug = False
    if debug_flag in ('1', 'true', 'yes', 'on'):
        debug = True
    elif flask_env and flask_env != 'production':
        debug = True

    app.run(debug=debug, host='0.0.0.0', port=port)
