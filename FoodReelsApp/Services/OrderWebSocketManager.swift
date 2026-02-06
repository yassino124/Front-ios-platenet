// OrderWebSocketManager.swift - VERSION CORRIGÉE
import Foundation
import Combine

class OrderWebSocketManager: ObservableObject {
    private var webSocketTask: URLSessionWebSocketTask?
    private let urlSession = URLSession(configuration: .default)
    
    @Published var orderStatus: String = ""
    @Published var connected: Bool = false
    @Published var lastMessage: String = ""
    @Published var connectionError: String = ""
    
    func connect(userId: String, token: String) {
        // ✅ CORRECTION: Utiliser le schéma WebSocket (ws://)
        guard let socketURL = URL(string: "ws://localhost:3000/orders") else {
            print("❌ URL WebSocket invalide")
            connectionError = "URL WebSocket invalide"
            return
        }
        
        var request = URLRequest(url: socketURL)
        
        // ✅ AJOUT: Headers pour l'authentification
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(userId, forHTTPHeaderField: "X-User-ID")
        request.setValue("websocket", forHTTPHeaderField: "Upgrade")
        request.setValue("Upgrade", forHTTPHeaderField: "Connection")
        
        print("🔌 Tentative de connexion WebSocket vers: \(socketURL)")
        print("🔑 User ID: \(userId)")
        print("🔐 Token: \(token.prefix(20))...")
        
        webSocketTask = urlSession.webSocketTask(with: request)
        webSocketTask?.resume()
        
        connected = true
        connectionError = ""
        print("✅ Connexion WebSocket initialisée")
        
        listenForMessages()
        sendHandshake(userId: userId, token: token)
    }
    
    // ✅ AJOUT: Méthode pour rejoindre la room utilisateur
    func joinUserRoom(userId: String) {
        let joinMessage = """
        {
            "type": "join_user_room",
            "userId": "\(userId)"
        }
        """
        sendMessage(joinMessage)
        print("👤 Rejoindre room utilisateur: \(userId)")
    }
    
    // ✅ AJOUT: Méthode pour rejoindre la room restaurant
    func joinRestaurantRoom(restaurantId: String) {
        let joinMessage = """
        {
            "type": "join_restaurant_room", 
            "restaurantId": "\(restaurantId)"
        }
        """
        sendMessage(joinMessage)
        print("🏪 Rejoindre room restaurant: \(restaurantId)")
    }
    
    private func sendHandshake(userId: String, token: String) {
        let handshakeMessage = """
        {
            "type": "auth",
            "token": "\(token)",
            "userId": "\(userId)"
        }
        """
        sendMessage(handshakeMessage)
    }
    
    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        connected = false
        print("🔌 Déconnexion WebSocket")
    }
    
    private func listenForMessages() {
        webSocketTask?.receive { [weak self] result in
            switch result {
            case .failure(let error):
                print("❌ Erreur réception WebSocket: \(error)")
                DispatchQueue.main.async {
                    self?.connected = false
                    self?.connectionError = error.localizedDescription
                }
                
                // ✅ TENTATIVE DE RECONNEXION AUTOMATIQUE
                DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                    self?.attemptReconnect()
                }
                
            case .success(let message):
                switch message {
                case .string(let text):
                    print("📨 Message WebSocket reçu: \(text)")
                    DispatchQueue.main.async {
                        self?.handleWebSocketMessage(text)
                    }
                case .data(let data):
                    print("📨 Données WebSocket reçues: \(data.count) bytes")
                    if let text = String(data: data, encoding: .utf8) {
                        DispatchQueue.main.async {
                            self?.handleWebSocketMessage(text)
                        }
                    }
                @unknown default:
                    break
                }
                
                // Continuer à écouter
                self?.listenForMessages()
            }
        }
    }
    
    private func attemptReconnect() {
        print("🔄 Tentative de reconnexion WebSocket...")
        // Vous devrez stocker userId et token pour la reconnexion
        // connect(userId: savedUserId, token: savedToken)
    }
    
    private func sendMessage(_ message: String) {
        guard connected else {
            print("❌ Impossible d'envoyer: WebSocket non connecté")
            return
        }
        
        webSocketTask?.send(.string(message)) { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    print("❌ Erreur envoi WebSocket: \(error)")
                    self?.connectionError = error.localizedDescription
                    self?.connected = false
                } else {
                    print("📤 Message WebSocket envoyé: \(message)")
                }
            }
        }
    }
    
    private func handleWebSocketMessage(_ message: String) {
        self.lastMessage = message
        
        guard let data = message.data(using: .utf8) else {
            print("❌ Impossible de convertir le message en data")
            return
        }
        
        do {
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            
            // Gérer les différents types de messages
            if let event = json?["event"] as? String {
                handleSocketEvent(event, data: json ?? [:])
            } else if let type = json?["type"] as? String {
                handleMessageType(type, data: json ?? [:])
            } else if let message = json?["message"] as? String {
                print("📢 Message serveur: \(message)")
            } else {
                print("📨 Message non reconnu: \(message)")
            }
        } catch {
            print("❌ Erreur parsing JSON: \(error)")
            print("📨 Message brut: \(message)")
        }
    }
    
    private func handleSocketEvent(_ event: String, data: [String: Any]) {
        switch event {
        case "order_status_updated":
            handleOrderStatusUpdate(data)
        case "new_order":
            handleNewOrder(data)
        case "order_preparing":
            handleOrderPreparing(data)
        case "order_ready":
            handleOrderReady(data)
        case "order_cancelled_by_restaurant":
            handleOrderCancelled(data)
        case "connection_established":
            print("✅ Connexion WebSocket établie avec succès")
            DispatchQueue.main.async {
                self.connectionError = ""
            }
        // ✅ AJOUT: Gestionnaire pour commande acceptée
        case "order_accepted":
            handleOrderAccepted(data)
        default:
            print("📨 Événement WebSocket non géré: \(event)")
        }
    }
    
    private func handleMessageType(_ type: String, data: [String: Any]) {
        switch type {
        case "auth_success":
            print("✅ Authentification WebSocket réussie")
        case "join_success":
            if let room = data["room"] as? String {
                print("✅ Rejoint la room: \(room)")
            }
        case "error":
            if let error = data["message"] as? String {
                print("❌ Erreur WebSocket: \(error)")
                DispatchQueue.main.async {
                    self.connectionError = error
                }
            }
        default:
            print("📨 Type de message non géré: \(type)")
        }
    }
    
    private func handleOrderStatusUpdate(_ data: [String: Any]) {
        if let status = data["status"] as? String {
            self.orderStatus = status
            print("📦 Statut commande mis à jour: \(status)")
        }
        
        // Notifier l'application
        NotificationCenter.default.post(
            name: NSNotification.Name("OrderStatusUpdated"),
            object: nil,
            userInfo: data
        )
    }
    
    private func handleNewOrder(_ data: [String: Any]) {
        print("🆕 Nouvelle commande reçue: \(data)")
        NotificationCenter.default.post(
            name: NSNotification.Name("NewOrderReceived"),
            object: nil,
            userInfo: data
        )
    }
    
    private func handleOrderPreparing(_ data: [String: Any]) {
        print("👨‍🍳 Commande en préparation: \(data)")
        if let estimatedTime = data["estimated_time"] as? Int {
            print("⏱️ Temps estimé: \(estimatedTime) min")
        }
    }
    
    private func handleOrderReady(_ data: [String: Any]) {
        print("🎉 Commande prête: \(data)")
        if let instructions = data["pickup_instructions"] as? String {
            print("📋 Instructions: \(instructions)")
        }
    }
    
    private func handleOrderCancelled(_ data: [String: Any]) {
        print("❌ Commande annulée: \(data)")
        if let reason = data["reason"] as? String {
            print("📝 Raison: \(reason)")
        }
    }
    
    deinit {
        disconnect()
    }
    // Dans OrderWebSocketManager.swift - AJOUTER

    // Envoyer mise à jour statut
    func sendStatusUpdate(orderId: String, status: OrderStatus, estimatedTime: Int? = nil) {
        var message = """
        {
            "type": "status_update",
            "orderId": "\(orderId)",
            "status": "\(status.rawValue)"
        """
        
        if let time = estimatedTime {
            message += ",\n\"estimatedTime\": \(time)"
        }
        
        message += "\n}"
        
        sendMessage(message)
        print("📤 Envoi mise à jour statut: \(status.rawValue)")
    }

    // ✅ AJOUT: Gestionnaire pour commande acceptée par le restaurant
    private func handleOrderAccepted(_ data: [String: Any]) {
        print("✅ Commande acceptée par le restaurant: \(data)")
        
        // Notifier l'application
        NotificationCenter.default.post(
            name: NSNotification.Name("OrderAccepted"),
            object: nil,
            userInfo: data
        )
        
        // Créer une notification pour le client
        if let orderId = data["order_id"] as? String {
            let notification = [
                "order_id": orderId,
                "message": "Votre commande a été acceptée par le restaurant!",
                "timestamp": Date(),
                "type": "order_accepted"
            ] as [String : Any]
            
            NotificationCenter.default.post(
                name: NSNotification.Name("NewOrderMessage"),
                object: nil,
                userInfo: notification
            )
        }
    }
    
}
