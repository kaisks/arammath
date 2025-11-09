// JavaScript pour le chatbot Aram avec Claude

document.addEventListener('DOMContentLoaded', function() {
    const chatMessages = document.getElementById('chatMessages');
    const chatInput = document.getElementById('chatInput');
    const sendButton = document.getElementById('sendButton');
    const loadingIndicator = document.getElementById('loadingIndicator');
    
    // Historique de conversation
    let conversationHistory = [];
    
    // Variable pour stocker la question à envoyer automatiquement
    let questionAutoSend = null;
    
    // Vérifier si une question est passée en paramètre URL
    const urlParams = new URLSearchParams(window.location.search);
    const questionParam = urlParams.get('question');
    if (questionParam) {
        // Stocker la question pour l'envoyer automatiquement après le chargement
        questionAutoSend = decodeURIComponent(questionParam);
        chatInput.value = questionAutoSend;
    }
    
    // Focus automatique sur l'input
    chatInput.focus();
    
    // Fonction pour ajouter un message à l'interface
    function addMessage(content, role, timestamp = null) {
        const messageDiv = document.createElement('div');
        messageDiv.className = `message message-${role}`;
        
        if (role === 'assistant') {
            messageDiv.innerHTML = `
                <div class="message-avatar">
                    <i class="fas fa-robot"></i>
                </div>
                <div class="message-content">
                    <div class="message-text">${formatMessage(content)}</div>
                    <div class="message-time">${timestamp || getCurrentTime()}</div>
                </div>
            `;
        } else {
            messageDiv.innerHTML = `
                <div class="message-content">
                    <div class="message-text">${formatMessage(content)}</div>
                    <div class="message-time">${timestamp || getCurrentTime()}</div>
                </div>
            `;
        }
        
        chatMessages.appendChild(messageDiv);
        scrollToBottom();
    }
    
    // Fonction pour formater le message (support Markdown simple)
    function formatMessage(text) {
        // Convertir les sauts de ligne en <br>
        let formatted = text.replace(/\n/g, '<br>');
        
        // Convertir les listes simples (avec - ou *)
        formatted = formatted.replace(/^[-*]\s+(.+)$/gm, '<li>$1</li>');
        if (formatted.includes('<li>')) {
            formatted = '<ul style="margin: 10px 0; padding-left: 20px;">' + formatted + '</ul>';
        }
        
        // Convertir les **gras**
        formatted = formatted.replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>');
        
        // Convertir les *italique*
        formatted = formatted.replace(/\*(.+?)\*/g, '<em>$1</em>');
        
        return formatted;
    }
    
    // Fonction pour obtenir l'heure actuelle
    function getCurrentTime() {
        const now = new Date();
        return now.toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });
    }
    
    // Fonction pour faire défiler vers le bas
    function scrollToBottom() {
        chatMessages.scrollTop = chatMessages.scrollHeight;
    }
    
    // Fonction pour envoyer un message
    async function sendMessage() {
        const message = chatInput.value.trim();
        
        if (!message) {
            return;
        }
        
        // Désactiver l'input et le bouton
        chatInput.disabled = true;
        sendButton.disabled = true;
        
        // Ajouter le message de l'utilisateur à l'interface
        addMessage(message, 'user');
        
        // Ajouter à l'historique
        conversationHistory.push({
            role: 'user',
            content: message
        });
        
        // Vider l'input
        chatInput.value = '';
        
        // Afficher l'indicateur de chargement
        loadingIndicator.style.display = 'block';
        scrollToBottom();
        
        try {
            // Envoyer la requête à l'API
            const response = await fetch('/api/chat', {
                method: 'POST',
                headers: {
                    'Content-Type': 'application/json'
                },
                body: JSON.stringify({
                    message: message,
                    history: conversationHistory
                })
            });
            
            // Vérifier le type de contenu
            const contentType = response.headers.get('content-type');
            if (!contentType || !contentType.includes('application/json')) {
                // Si ce n'est pas du JSON, lire comme texte
                const text = await response.text();
                console.error('Réponse non-JSON reçue:', text.substring(0, 200));
                throw new Error("Oups ! Il y a eu un problème avec le serveur. Peux-tu réessayer ? 😊");
            }
            
            const data = await response.json();
            
            if (!response.ok) {
                throw new Error(data.message || data.error || 'Erreur lors de l\'envoi du message');
            }
            
            // Vérifier que data.message existe
            if (!data || !data.message) {
                throw new Error("Réponse invalide du serveur");
            }
            
            // Ajouter la réponse d'Aram à l'interface
            addMessage(data.message, 'assistant');
            
            // Ajouter à l'historique
            conversationHistory.push({
                role: 'assistant',
                content: data.message
            });
            
        } catch (error) {
            console.error('Erreur:', error);
            
            // Afficher un message d'erreur
            const errorMessage = error.message || "Oups ! Il y a eu un problème. Peux-tu réessayer ? 😊";
            addMessage(errorMessage, 'assistant');
            
            // Ajouter à l'historique même en cas d'erreur
            conversationHistory.push({
                role: 'assistant',
                content: errorMessage
            });
        } finally {
            // Réactiver l'input et le bouton
            chatInput.disabled = false;
            sendButton.disabled = false;
            loadingIndicator.style.display = 'none';
            
            // Remettre le focus sur l'input
            chatInput.focus();
            
            // Scroll vers le bas
            scrollToBottom();
        }
    }
    
    // Gérer le clic sur le bouton d'envoi
    sendButton.addEventListener('click', sendMessage);
    
    // Gérer la touche Entrée
    chatInput.addEventListener('keypress', function(e) {
        if (e.key === 'Enter' && !e.shiftKey) {
            e.preventDefault();
            sendMessage();
        }
    });
    
    // Envoyer automatiquement la question si elle a été passée en paramètre URL
    if (questionAutoSend) {
        setTimeout(() => {
            sendMessage();
        }, 800); // Délai pour s'assurer que tout est chargé
    }
    
    // Scroll automatique au chargement
    scrollToBottom();
    
    // Animation d'entrée pour les messages
    const observer = new IntersectionObserver(function(entries) {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.style.opacity = '0';
                entry.target.style.transform = 'translateY(20px)';
                
                setTimeout(() => {
                    entry.target.style.transition = 'all 0.3s ease';
                    entry.target.style.opacity = '1';
                    entry.target.style.transform = 'translateY(0)';
                }, 100);
            }
        });
    }, { threshold: 0.1 });
    
    // Observer les nouveaux messages
    const messageObserver = new MutationObserver(function(mutations) {
        mutations.forEach(mutation => {
            mutation.addedNodes.forEach(node => {
                if (node.nodeType === 1 && node.classList && node.classList.contains('message')) {
                    observer.observe(node);
                }
            });
        });
    });
    
    messageObserver.observe(chatMessages, { childList: true });
});

