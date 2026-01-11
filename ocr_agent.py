#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Agent OCR pour extraction de texte depuis images et PDF
"""

import os
import re
import json
from io import BytesIO
from typing import Optional, Dict, List, Tuple

# Import pour Claude API
try:
    from anthropic import Anthropic
    ANTHROPIC_AVAILABLE = True
except ImportError:
    ANTHROPIC_AVAILABLE = False
    Anthropic = None

try:
    import pytesseract
    from PIL import Image, ImageEnhance, ImageFilter
    from pdf2image import convert_from_bytes
    OCR_AVAILABLE = True
except ImportError as e:
    OCR_AVAILABLE = False
    print(f"⚠️  Bibliothèques OCR non disponibles: {e}")
    print("Installez: pip install pytesseract pdf2image Pillow")

# NumPy est optionnel (non utilisé actuellement)
try:
    import numpy as np
except ImportError:
    np = None

class OCRAgent:
    """Agent OCR pour extraction de texte depuis images et PDF"""
    
    def __init__(self):
        # Vérifier d'abord que les imports sont disponibles
        if not OCR_AVAILABLE:
            raise RuntimeError("OCR non disponible. Les bibliothèques Python ne sont pas installées: pip install pytesseract pdf2image Pillow")
        
        self.available = True
        
        # Vérifier que Tesseract est installé et accessible
        try:
            pytesseract.get_tesseract_version()
        except Exception as e:
            error_msg = f"Tesseract n'est pas installé ou non accessible. Erreur: {str(e)}"
            if "tesseract" in str(e).lower() or "not found" in str(e).lower():
                error_msg += "\nInstallez Tesseract: sudo apt-get install tesseract-ocr tesseract-ocr-fra tesseract-ocr-eng"
            raise RuntimeError(error_msg)
        
        # Configuration Tesseract optimisée pour qualité moderne
        # --oem 3 : LSTM OCR Engine (meilleure qualité)
        # --psm 6 : Uniform block of text (meilleur pour documents)
        # -l fra+eng : Français + Anglais
        # --dpi 300 : Haute résolution
        self.tesseract_config = '--oem 3 --psm 6 -l fra+eng --dpi 300'
        
        # Configuration alternative pour meilleure détection
        self.tesseract_config_alt = '--oem 3 --psm 3 -l fra+eng --dpi 300'  # PSM 3 = Fully automatic page segmentation
        
        # Initialiser le client Claude si disponible
        self.claude_client = None
        self.claude_api_key = os.getenv('ANTHROPIC_API_KEY')
        if ANTHROPIC_AVAILABLE and self.claude_api_key:
            try:
                self.claude_client = Anthropic(api_key=self.claude_api_key)
            except Exception as e:
                print(f"⚠️  Erreur lors de l'initialisation du client Claude: {e}")
    
    def _preprocess_image(self, image) -> any:
        """
        Prétraite l'image pour améliorer la qualité OCR
        
        Args:
            image: Image PIL à prétraiter
        
        Returns:
            Image prétraitée
        """
        # Convertir en RGB si nécessaire
        if image.mode != 'RGB':
            image = image.convert('RGB')
        
        # Augmenter la taille si trop petite (minimum 300 DPI équivalent)
        width, height = image.size
        min_size = 1200  # Taille minimale pour bonne qualité
        if width < min_size or height < min_size:
            scale = max(min_size / width, min_size / height)
            new_width = int(width * scale)
            new_height = int(height * scale)
            image = image.resize((new_width, new_height), Image.Resampling.LANCZOS)
        
        # Améliorer le contraste
        enhancer = ImageEnhance.Contrast(image)
        image = enhancer.enhance(1.2)  # Augmenter le contraste de 20%
        
        # Améliorer la netteté
        enhancer = ImageEnhance.Sharpness(image)
        image = enhancer.enhance(1.1)  # Augmenter la netteté de 10%
        
        # Améliorer la luminosité si nécessaire
        enhancer = ImageEnhance.Brightness(image)
        image = enhancer.enhance(1.05)  # Légère augmentation de luminosité
        
        # Réduire le bruit avec un filtre
        image = image.filter(ImageFilter.MedianFilter(size=3))
        
        return image
    
    def extract_text_from_image(self, image_data: bytes, image_format: str = 'PNG') -> Dict[str, any]:
        """
        Extrait le texte d'une image avec qualité moderne
        
        Args:
            image_data: Données binaires de l'image
            image_format: Format de l'image (PNG, JPEG, etc.)
        
        Returns:
            Dict avec 'text' (texte nettoyé), 'raw_text' (texte brut original), 
            'html_text' (version HTML), 'confidence' (confiance moyenne), 'word_count'
        """
        try:
            # Ouvrir l'image depuis les bytes
            image = Image.open(BytesIO(image_data))
            
            # Prétraiter l'image pour améliorer la qualité OCR
            processed_image = self._preprocess_image(image)
            
            # Essayer avec la configuration principale
            try:
                raw_text = pytesseract.image_to_string(processed_image, config=self.tesseract_config)
                data = pytesseract.image_to_data(processed_image, config=self.tesseract_config, output_type=pytesseract.Output.DICT)
            except:
                # Fallback sur configuration alternative
                raw_text = pytesseract.image_to_string(processed_image, config=self.tesseract_config_alt)
                data = pytesseract.image_to_data(processed_image, config=self.tesseract_config_alt, output_type=pytesseract.Output.DICT)
            
            # Obtenir les données détaillées avec structure (pour HTML fidèle)
            data_structured = pytesseract.image_to_data(processed_image, config=self.tesseract_config, output_type=pytesseract.Output.DICT)
            
            # Calculer la confiance moyenne
            confidences = [int(conf) for conf in data['conf'] if int(conf) > 0]
            avg_confidence = sum(confidences) / len(confidences) if confidences else 0
            
            # Compter les mots
            words = raw_text.split()
            word_count = len(words)
            
            # Nettoyer le texte
            cleaned_text = self._clean_text(raw_text)
            
            # Générer la version HTML formatée avec Claude API pour présentation moderne
            html_text = self.format_text_with_claude(cleaned_text)
            
            return {
                'text': cleaned_text,  # Texte nettoyé
                'raw_text': raw_text,  # Texte brut original
                'html_text': html_text,  # Version HTML formatée fidèle
                'confidence': round(avg_confidence, 2),
                'word_count': word_count,
                'success': True
            }
        except Exception as e:
            return {
                'text': '',
                'raw_text': '',
                'html_text': '',
                'confidence': 0,
                'word_count': 0,
                'success': False,
                'error': str(e)
            }
    
    def extract_text_from_pdf(self, pdf_data: bytes, dpi: int = 300) -> Dict[str, any]:
        """
        Extrait le texte d'un PDF en convertissant chaque page en image
        
        Args:
            pdf_data: Données binaires du PDF
            dpi: Résolution pour la conversion (300 par défaut pour qualité)
        
        Returns:
            Dict avec 'text' (texte complet), 'pages' (liste par page), 'confidence', 'word_count'
        """
        try:
            # Convertir le PDF en images (une par page)
            images = convert_from_bytes(pdf_data, dpi=dpi)
            
            all_text = []
            all_pages = []
            all_confidences = []
            total_words = 0
            
            all_raw_text = []  # Texte brut original par page
            all_html_text = []  # Version HTML formatée par page
            
            for page_num, image in enumerate(images, 1):
                # Extraire le texte de chaque page
                page_result = self.extract_text_from_image(
                    self._image_to_bytes(image),
                    'PNG'
                )
                
                if page_result['success']:
                    raw_text = page_result['raw_text']  # Texte brut original
                    cleaned_text = page_result['text']  # Texte nettoyé
                    
                    # Générer la version HTML formatée avec Claude API pour présentation moderne
                    html_text = self.format_text_with_claude(cleaned_text, f"Page {page_num}")
                    
                    all_text.append(cleaned_text)
                    all_raw_text.append(raw_text)
                    all_html_text.append(html_text)
                    
                    all_pages.append({
                        'page': page_num,
                        'text': cleaned_text,  # Texte nettoyé
                        'raw_text': raw_text,  # Texte brut original
                        'html_text': html_text,  # Version HTML formatée
                        'word_count': page_result['word_count'],
                        'confidence': page_result['confidence']
                    })
                    all_confidences.append(page_result['confidence'])
                    total_words += page_result['word_count']
            
            # Texte complet (nettoyé)
            full_text = '\n\n--- Page {page} ---\n\n'.join(
                [f"Page {i+1}:\n{text}" for i, text in enumerate(all_text)]
            ) if len(all_text) > 1 else (all_text[0] if all_text else '')
            
            # Texte brut complet (original)
            full_raw_text = '\n\n--- Page {page} ---\n\n'.join(
                [f"Page {i+1}:\n{text}" for i, text in enumerate(all_raw_text)]
            ) if len(all_raw_text) > 1 else (all_raw_text[0] if all_raw_text else '')
            
            # HTML complet (toutes les pages formatées)
            full_html_text = '\n\n'.join(all_html_text)
            
            # Confiance moyenne
            avg_confidence = sum(all_confidences) / len(all_confidences) if all_confidences else 0
            
            return {
                'text': full_text,  # Texte nettoyé
                'raw_text': full_raw_text,  # Texte brut original
                'html_text': full_html_text,  # Version HTML formatée
                'pages': all_pages,
                'page_count': len(images),
                'confidence': round(avg_confidence, 2),
                'word_count': total_words,
                'success': True
            }
        except Exception as e:
            return {
                'text': '',
                'raw_text': '',
                'pages': [],
                'page_count': 0,
                'confidence': 0,
                'word_count': 0,
                'success': False,
                'error': str(e)
            }
    
    def format_text_with_claude(self, text: str, title: Optional[str] = None) -> str:
        """
        Formate le texte extrait en HTML moderne en utilisant Claude API
        Retourne le formatage basique si Claude n'est pas disponible ou en cas d'erreur
        """
        if not text:
            return ''
        
        # Par défaut, utiliser le formatage basique (plus fiable)
        # Claude sera utilisé seulement si disponible et si le texte n'est pas trop long
        use_claude = (
            (self.claude_client or self.claude_api_key) and 
            len(text) < 3000  # Utiliser Claude seulement pour textes courts
        )
        
        if not use_claude:
            return self.format_text_for_lesson(text, title)
        
        # Limiter la taille du texte pour éviter les timeouts (max 3000 caractères pour Claude)
        text_to_format = text[:3000] if len(text) > 3000 else text
        if len(text) > 3000:
            print(f"⚠️  Texte tronqué à 3000 caractères pour Claude API")
        
        try:
            system_prompt = """Tu es un expert en formatage de contenu pédagogique. 
Tu dois transformer le texte brut extrait par OCR en HTML moderne, élégant et professionnel.

Règles importantes:
- Préserve fidèlement le contenu original
- Détecte automatiquement les titres, sous-titres, listes, paragraphes
- Utilise une structure HTML sémantique (h2, h3, h4, p, ul, ol, li)
- Ajoute des styles CSS inline modernes et élégants
- Utilise des couleurs professionnelles (bleus, gris foncés)
- Espacement cohérent et lisible
- Police: 'Times New Roman', serif pour le contenu
- Justifie les paragraphes
- Détecte les listes à puces et numérotées
- Identifie les titres (lignes courtes, majuscules, sans ponctuation finale)
- Retourne UNIQUEMENT le HTML, sans markdown, sans explications

Format de réponse: HTML pur avec styles inline."""
            
            user_message = f"""Voici le texte extrait par OCR{' pour ' + title if title else ''}:

{text_to_format}

Transforme ce texte en HTML moderne et professionnel, en préservant fidèlement le contenu original."""
            
            if self.claude_client:
                # Utiliser un timeout plus court et limiter les tokens
                try:
                    # Limiter encore plus le texte si très long (pour éviter les timeouts)
                    if len(text_to_format) > 5000:
                        text_to_format = text_to_format[:5000] + "\n\n[... texte tronqué ...]"
                    
                    response = self.claude_client.messages.create(
                        model="claude-3-5-sonnet-20240620",
                        max_tokens=2000,  # Réduit pour éviter les timeouts
                        system=system_prompt,
                        messages=[{"role": "user", "content": user_message[:5000]}]  # Limiter le message aussi
                    )
                    
                    html_result = ""
                    if hasattr(response, 'content'):
                        for block in response.content:
                            if hasattr(block, 'text'):
                                html_result += block.text
                            elif isinstance(block, dict) and block.get('type') == 'text':
                                html_result += block.get('text', '')
                    
                    if html_result.strip():
                        if not html_result.strip().startswith('<'):
                            html_result = self.format_text_for_lesson(text, title)
                        return html_result.strip()
                except Exception as claude_error:
                    error_msg = str(claude_error)
                    print(f"⚠️  Erreur Claude API: {error_msg}")
                    # Toujours utiliser le fallback en cas d'erreur
                    return self.format_text_for_lesson(text, title)
            
            return self.format_text_for_lesson(text, title)
            
        except Exception as e:
            print(f"⚠️  Erreur lors du formatage avec Claude: {e}")
            import traceback
            traceback.print_exc()
            # Fallback sur le formatage basique en cas d'erreur
            return self.format_text_for_lesson(text, title)
    
    def _image_to_bytes(self, image, format: str = 'PNG') -> bytes:
        """Convertit une image PIL en bytes"""
        buffer = BytesIO()
        image.save(buffer, format=format)
        return buffer.getvalue()
    
    def _clean_text(self, text: str) -> str:
        """
        Nettoie le texte extrait :
        - Supprime les espaces multiples
        - Corrige les retours à la ligne
        - Supprime les caractères non imprimables
        """
        if not text:
            return ''
        
        # Supprimer les caractères non imprimables (sauf espaces, retours à la ligne, tabulations)
        text = re.sub(r'[^\x20-\x7E\n\r\t]', '', text)
        
        # Normaliser les retours à la ligne
        text = re.sub(r'\r\n', '\n', text)
        text = re.sub(r'\r', '\n', text)
        
        # Supprimer les espaces multiples (sauf retours à la ligne)
        lines = text.split('\n')
        cleaned_lines = []
        for line in lines:
            # Supprimer les espaces multiples dans la ligne
            cleaned_line = re.sub(r' +', ' ', line.strip())
            if cleaned_line:  # Garder seulement les lignes non vides
                cleaned_lines.append(cleaned_line)
        
        return '\n'.join(cleaned_lines)
    
    def process_file(self, file_data: bytes, filename: str) -> Dict[str, any]:
        """
        Traite un fichier (image ou PDF) et extrait le texte
        
        Args:
            file_data: Données binaires du fichier
            filename: Nom du fichier (pour déterminer le type)
        
        Returns:
            Dict avec les résultats de l'extraction
        """
        filename_lower = filename.lower()
        
        # Déterminer le type de fichier
        if filename_lower.endswith('.pdf'):
            return self.extract_text_from_pdf(file_data)
        elif filename_lower.endswith(('.png', '.jpg', '.jpeg', '.gif', '.bmp', '.tiff', '.webp')):
            # Déterminer le format d'image
            image_format = 'PNG' if filename_lower.endswith('.png') else 'JPEG'
            return self.extract_text_from_image(file_data, image_format)
        else:
            return {
                'text': '',
                'raw_text': '',
                'success': False,
                'error': f'Format de fichier non supporté: {filename}'
            }
    
    def format_text_for_lesson(self, text: str, title: Optional[str] = None) -> str:
        """
        Formate le texte extrait pour l'intégration dans une leçon
        
        Args:
            text: Texte brut extrait
            title: Titre optionnel de la leçon
        
        Returns:
            Texte formaté en HTML pour une leçon
        """
        if not text:
            return ''
        
        # Diviser en paragraphes (lignes vides)
        paragraphs = [p.strip() for p in text.split('\n\n') if p.strip()]
        
        html_parts = []
        
        if title:
            html_parts.append(f'<h2>{title}</h2>')
        
        for para in paragraphs:
            # Si le paragraphe est court et semble être un titre
            if len(para) < 100 and not para.endswith(('.', '!', '?')):
                html_parts.append(f'<h3>{para}</h3>')
            else:
                # Formater comme paragraphe normal
                html_parts.append(f'<p>{para}</p>')
        
        return '\n'.join(html_parts)

