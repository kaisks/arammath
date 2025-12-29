// JavaScript principal pour l'application Aram

document.addEventListener('DOMContentLoaded', function() {
    // Animation d'entrée pour les cartes
    const cards = document.querySelectorAll('.feature-card, .method-card, .methode-card');
    cards.forEach((card, index) => {
        card.style.opacity = '0';
        card.style.transform = 'translateY(30px)';
        
        setTimeout(() => {
            card.style.transition = 'all 0.6s ease';
            card.style.opacity = '1';
            card.style.transform = 'translateY(0)';
        }, index * 100);
    });

    // Animation de survol pour les boutons
    const buttons = document.querySelectorAll('.btn');
    buttons.forEach(button => {
        button.addEventListener('mouseenter', function() {
            this.style.transform = 'translateY(-3px)';
        });
        
        button.addEventListener('mouseleave', function() {
            this.style.transform = 'translateY(0)';
        });
    });

    // Animation de clic pour les cartes
    const clickableCards = document.querySelectorAll('.method-card, .methode-card');
    clickableCards.forEach(card => {
        card.addEventListener('click', function() {
            this.style.transform = 'scale(0.95)';
            setTimeout(() => {
                this.style.transform = 'scale(1)';
            }, 150);
        });
    });

    // Effet de parallaxe pour le hero
    const hero = document.querySelector('.hero-section');
    if (hero) {
        window.addEventListener('scroll', function() {
            const scrolled = window.pageYOffset;
            const rate = scrolled * -0.5;
            hero.style.transform = `translateY(${rate}px)`;
        });
    }

    // Animation de compteur pour les scores
    function animateCounter(element, start, end, duration) {
        const startTime = performance.now();
        
        function updateCounter(currentTime) {
            const elapsed = currentTime - startTime;
            const progress = Math.min(elapsed / duration, 1);
            const current = Math.floor(start + (end - start) * progress);
            element.textContent = current;
            
            if (progress < 1) {
                requestAnimationFrame(updateCounter);
            }
        }
        
        requestAnimationFrame(updateCounter);
    }

    // Observer pour les animations au scroll
    const observerOptions = {
        threshold: 0.1,
        rootMargin: '0px 0px -50px 0px'
    };

    const observer = new IntersectionObserver(function(entries) {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('animate-in');
            }
        });
    }, observerOptions);

    // Observer tous les éléments avec la classe 'animate-on-scroll'
    const animateElements = document.querySelectorAll('.feature-card, .method-card, .methode-card');
    animateElements.forEach(el => {
        el.classList.add('animate-on-scroll');
        observer.observe(el);
    });

    // Gestion des erreurs AJAX
    window.addEventListener('error', function(e) {
        console.error('Erreur JavaScript:', e.error);
    });

    // Préchargement des images et ressources
    const preloadLinks = [
        '/static/css/style.css',
        '/static/js/main.js'
    ];

    preloadLinks.forEach(href => {
        const link = document.createElement('link');
        link.rel = 'preload';
        link.href = href;
        link.as = href.endsWith('.css') ? 'style' : 'script';
        document.head.appendChild(link);
    });
});

// Fonction utilitaire pour les animations
function fadeIn(element, duration = 300) {
    element.style.opacity = '0';
    element.style.display = 'block';
    
    let start = performance.now();
    
    function animate(currentTime) {
        const elapsed = currentTime - start;
        const progress = Math.min(elapsed / duration, 1);
        element.style.opacity = progress;
        
        if (progress < 1) {
            requestAnimationFrame(animate);
        }
    }
    
    requestAnimationFrame(animate);
}

function fadeOut(element, duration = 300) {
    let start = performance.now();
    const startOpacity = parseFloat(getComputedStyle(element).opacity);
    
    function animate(currentTime) {
        const elapsed = currentTime - start;
        const progress = Math.min(elapsed / duration, 1);
        element.style.opacity = startOpacity * (1 - progress);
        
        if (progress < 1) {
            requestAnimationFrame(animate);
        } else {
            element.style.display = 'none';
        }
    }
    
    requestAnimationFrame(animate);
}

// Fonction pour afficher les notifications d'Aram
function showAramNotification(message, type = 'info') {
    const notification = document.createElement('div');
    notification.className = `aram-notification aram-notification-${type}`;
    notification.innerHTML = `
        <div class="aram-avatar-small">
            <i class="fas fa-robot"></i>
        </div>
        <p>${message}</p>
    `;
    
    // Styles pour la notification
    notification.style.cssText = `
        position: fixed;
        top: 20px;
        right: 20px;
        background: linear-gradient(135deg, var(--primary-color), var(--secondary-color));
        color: white;
        padding: 15px 20px;
        border-radius: 12px;
        box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1);
        display: flex;
        align-items: center;
        gap: 10px;
        z-index: 3000;
        animation: slideInRight 0.3s ease;
    `;
    
    document.body.appendChild(notification);
    
    setTimeout(() => {
        notification.style.animation = 'slideOutRight 0.3s ease';
        setTimeout(() => {
            document.body.removeChild(notification);
        }, 300);
    }, 3000);
}

// CSS pour les animations de notification
const style = document.createElement('style');
style.textContent = `
    @keyframes slideInRight {
        from {
            transform: translateX(100%);
            opacity: 0;
        }
        to {
            transform: translateX(0);
            opacity: 1;
        }
    }
    
    @keyframes slideOutRight {
        from {
            transform: translateX(0);
            opacity: 1;
        }
        to {
            transform: translateX(100%);
            opacity: 0;
        }
    }
    
    .animate-on-scroll {
        opacity: 0;
        transform: translateY(30px);
        transition: all 0.6s ease;
    }
    
    .animate-in {
        opacity: 1;
        transform: translateY(0);
    }
`;
document.head.appendChild(style);

// Widget chat flottant (séparé du DOMContentLoaded ci-dessus)
document.addEventListener('DOMContentLoaded', function() {

    // Widget chat flottant
    const chatToggle = document.getElementById('chatToggle');
    const chatPopup = document.getElementById('chatPopup');
    const chatClose = document.getElementById('chatClose');
    const chatInput = document.getElementById('chatPopupInput');
    const chatSend = document.getElementById('chatPopupSend');
    const chatMessages = document.getElementById('chatPopupMessages');
    const chatBadge = document.getElementById('chatBadge');
    
    // Si le widget n'est pas présent sur la page, on n'initialise rien
    if (chatToggle && chatPopup && chatInput && chatSend && chatMessages) {
        // Toggle du popup
        chatToggle.addEventListener('click', function(e) {
            e.preventDefault();
            e.stopPropagation();
            chatPopup.classList.toggle('active');
            if (chatPopup.classList.contains('active')) {
                if (chatBadge) chatBadge.classList.remove('show');
                if (chatInput) chatInput.focus();
            }
        });
        
        // Fermer le popup
        if (chatClose) {
            chatClose.addEventListener('click', function() {
                chatPopup.classList.remove('active');
            });
        }
        
        // Historique de conversation pour le popup
        let popupHistory = [];
        
        // Fonction pour ajouter un message dans le popup
        function addPopupMessage(content, role) {
            if (!chatMessages) return;
            const messageDiv = document.createElement('div');
            messageDiv.className = `message message-${role}`;
            
            if (role === 'assistant') {
                messageDiv.innerHTML = `
                    <div class="message-avatar">
                        <i class="fas fa-robot"></i>
                    </div>
                    <div class="message-content">
                        <div class="message-text">${formatMessage(content)}</div>
                    </div>
                `;
            } else {
                messageDiv.innerHTML = `
                    <div class="message-content">
                        <div class="message-text">${formatMessage(content)}</div>
                    </div>
                `;
            }
            
            chatMessages.appendChild(messageDiv);
            chatMessages.scrollTop = chatMessages.scrollHeight;
        }
        
        // Fonction pour formater le message
        function formatMessage(text) {
            let formatted = text.replace(/\n/g, '<br>');
            formatted = formatted.replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');
            formatted = formatted.replace(/\*(.+?)\*/g, '<em>$1</em>');
            return formatted;
        }
        
        // Envoyer un message via le popup
        async function sendPopupMessage() {
            const message = chatInput.value.trim();
            if (!message) return;
            
            // Désactiver l'input
            chatInput.disabled = true;
            chatSend.disabled = true;
            
            // Ajouter le message de l'utilisateur
            addPopupMessage(message, 'user');
            popupHistory.push({ role: 'user', content: message });
            
            // Vider l'input
            chatInput.value = '';
            
            try {
                const response = await fetch('/api/chat', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ message, history: popupHistory })
                });
                
                // Vérifier le type de contenu
                const contentType = response.headers.get('content-type');
                if (!contentType || !contentType.includes('application/json')) {
                    const text = await response.text();
                    console.error('Réponse non-JSON reçue:', text.substring(0, 200));
                    addPopupMessage('Oups ! Problème avec le serveur... 😊', 'assistant');
                    return;
                }
                
                const data = await response.json();
                
                if (response.ok && data && data.message) {
                    addPopupMessage(data.message, 'assistant');
                    popupHistory.push({ role: 'assistant', content: data.message });
                } else {
                    addPopupMessage(data.message || data.error || 'Oups ! Erreur...', 'assistant');
                }
            } catch (error) {
                console.error('Erreur chat popup:', error);
                addPopupMessage('Oups ! Problème de connexion... 😊', 'assistant');
            } finally {
                chatInput.disabled = false;
                chatSend.disabled = false;
                chatInput.focus();
            }
        }
        
        // Gérer l'envoi du message
        if (chatSend) {
            chatSend.addEventListener('click', sendPopupMessage);
        }
        
        if (chatInput) {
            chatInput.addEventListener('keypress', function(e) {
                if (e.key === 'Enter') {
                    sendPopupMessage();
                }
            });
        }
    }
});
