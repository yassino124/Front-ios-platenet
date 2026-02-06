//
//  OrderTrackingViewModel.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 26/11/2025.
//

// OrderTrackingViewModel.swift - Gestion du tracking temps réel
import Foundation
import Combine

class OrderTrackingViewModel: ObservableObject {
    @Published var currentOrder: Order
    @Published var isConnected = false
    @Published var estimatedTime: Int?
    @Published var statusHistory: [StatusEvent] = []
    @Published var showCancelConfirmation = false
    @Published var pulseAnimation = false
    
    private let authViewModel: AuthViewModel
    private let orderService = OrderService.shared
    private var webSocketManager: OrderWebSocketManager?
    private var cancellables = Set<AnyCancellable>()
    
    struct StatusEvent: Identifiable {
        let id = UUID()
        let status: OrderStatus
        let timestamp: Date
        let description: String
    }
    
    init(order: Order, authViewModel: AuthViewModel) {
        self.currentOrder = order
        self.authViewModel = authViewModel
        setupWebSocket()
        startPulseAnimation()
    }
    
    // MARK: - WebSocket Setup
    private func setupWebSocket() {
        guard let token = authViewModel.getToken(),
              let userId = authViewModel.currentUser?.id else {
            print("❌ Token ou user ID manquant pour WebSocket")
            return
        }
        
        webSocketManager = OrderWebSocketManager()
        webSocketManager?.connect(userId: userId, token: token)
        
        // Observer la connexion
        webSocketManager?.$connected
            .receive(on: DispatchQueue.main)
            .assign(to: \.isConnected, on: self)
            .store(in: &cancellables)
        
        // Observer les mises à jour de statut
        NotificationCenter.default.publisher(for: NSNotification.Name("OrderStatusUpdated"))
            .sink { [weak self] notification in
                self?.handleStatusUpdate(notification)
            }
            .store(in: &cancellables)
        
        // ✅ AJOUT: Observer l'acceptation de commande
        NotificationCenter.default.publisher(for: NSNotification.Name("OrderAccepted"))
            .sink { [weak self] notification in
                self?.handleOrderAccepted(notification)
            }
            .store(in: &cancellables)
        
        // Observer la préparation
        NotificationCenter.default.publisher(for: NSNotification.Name("OrderPreparing"))
            .sink { [weak self] notification in
                self?.handleOrderPreparing(notification)
            }
            .store(in: &cancellables)
        
        // Observer commande prête
        NotificationCenter.default.publisher(for: NSNotification.Name("OrderReady"))
            .sink { [weak self] notification in
                self?.handleOrderReady(notification)
            }
            .store(in: &cancellables)
        
        // Observer annulation
        NotificationCenter.default.publisher(for: NSNotification.Name("OrderCancelled"))
            .sink { [weak self] notification in
                self?.handleOrderCancelled(notification)
            }
            .store(in: &cancellables)
    }
    private func handleOrderAccepted(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let orderId = userInfo["order_id"] as? String,
              orderId == currentOrder.orderId else {
            return
        }
        
        print("✅ Commande acceptée par le restaurant!")
        
        // Rafraîchir les détails complets
        refreshOrderDetails()
        
        // Ajouter à l'historique
        statusHistory.append(StatusEvent(
            status: .accepted,
            timestamp: Date(),
            description: "Commande acceptée par le restaurant"
        ))
        
        // Afficher une notification
        showLocalNotification(for: .accepted)
    }
    // MARK: - Tracking Control
    func startTracking() {
        print("🎯 Démarrage tracking pour commande: \(currentOrder.orderId)")
        
        // Rejoindre la room WebSocket
        if let userId = authViewModel.currentUser?.id {
            webSocketManager?.joinUserRoom(userId: userId)
        }
        
        // Charger l'historique initial
        loadOrderHistory()
        
        // Rafraîchir les détails de la commande
        refreshOrderDetails()
    }
    
    func stopTracking() {
        print("🛑 Arrêt tracking pour commande: \(currentOrder.orderId)")
        webSocketManager?.disconnect()
    }
    
    // MARK: - Data Loading
    private func loadOrderHistory() {
        guard let token = authViewModel.getToken() else { return }
        
        // Construire l'historique à partir de la commande actuelle
        var history: [StatusEvent] = []
        
        history.append(StatusEvent(
            status: .pending,
            timestamp: ISO8601DateFormatter().date(from: currentOrder.createdAt) ?? Date(),
            description: "Commande créée"
        ))
        
        // Ajouter les autres événements selon les timestamps disponibles
        // À adapter selon votre modèle Order
        
        statusHistory = history
    }
    
    private func refreshOrderDetails() {
        guard let token = authViewModel.getToken() else { return }
        
        orderService.getOrderById(orderId: currentOrder.orderId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("❌ Erreur refresh commande: \(error)")
                }
            } receiveValue: { [weak self] order in
                self?.currentOrder = order
                print("✅ Commande rafraîchie: \(order.status.rawValue)")
            }
            .store(in: &cancellables)
    }
    
    // MARK: - WebSocket Event Handlers - CORRIGÉ
    private func handleStatusUpdate(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let orderId = userInfo["order_id"] as? String,
              orderId == currentOrder.orderId else {
            return
        }
        
        print("📢 Mise à jour statut reçue pour commande: \(orderId)")
        
        if let statusString = userInfo["status"] as? String,
           let newStatus = OrderStatus(rawValue: statusString) {
            
            DispatchQueue.main.async {
                // CORRECTION: Au lieu de modifier la propriété status directement,
                // on rafraîchit toute la commande depuis l'API
                self.refreshOrderDetails()
                
                // Ajouter à l'historique
                self.statusHistory.append(StatusEvent(
                    status: newStatus,
                    timestamp: Date(),
                    description: self.getStatusDescription(newStatus)
                ))
                
                // Afficher une notification locale
                self.showLocalNotification(for: newStatus)
            }
        }
    }
    
    private func handleOrderPreparing(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let orderId = userInfo["order_id"] as? String,
              orderId == currentOrder.orderId else {
            return
        }
        
        print("👨‍🍳 Commande en préparation")
        
        if let estimatedTime = userInfo["estimated_time"] as? Int {
            DispatchQueue.main.async {
                self.estimatedTime = estimatedTime
            }
        }
        
        // Rafraîchir les détails complets
        refreshOrderDetails()
    }
    
    private func handleOrderReady(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let orderId = userInfo["order_id"] as? String,
              orderId == currentOrder.orderId else {
            return
        }
        
        print("🎉 Commande prête!")
        
        // Rafraîchir les détails complets
        refreshOrderDetails()
        
        // Afficher une notification importante
        showLocalNotification(for: .ready)
    }
    
    private func handleOrderCancelled(_ notification: Notification) {
        guard let userInfo = notification.userInfo,
              let orderId = userInfo["order_id"] as? String,
              orderId == currentOrder.orderId else {
            return
        }
        
        print("❌ Commande annulée")
        
        if let reason = userInfo["reason"] as? String {
            DispatchQueue.main.async {
                self.statusHistory.append(StatusEvent(
                    status: .cancelled,
                    timestamp: Date(),
                    description: "Annulée: \(reason)"
                ))
            }
        }
        
        // Rafraîchir les détails complets
        refreshOrderDetails()
    }
    
    // MARK: - Actions
    func markAsCompleted() {
        guard let token = authViewModel.getToken() else { return }
        
        orderService.markOrderAsCompleted(orderId: currentOrder.orderId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("❌ Erreur marquage complété: \(error)")
                }
            } receiveValue: { [weak self] order in
                print("✅ Commande marquée comme complétée")
                self?.currentOrder = order
                
                // Ajouter à l'historique
                self?.statusHistory.append(StatusEvent(
                    status: .completed,
                    timestamp: Date(),
                    description: "Commande récupérée"
                ))
            }
            .store(in: &cancellables)
    }
    
    func cancelOrder() {
        guard let token = authViewModel.getToken() else { return }
        
        orderService.cancelOrder(
            orderId: currentOrder.orderId,
            reason: "Annulé par le client",
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { completion in
            if case .failure(let error) = completion {
                print("❌ Erreur annulation: \(error)")
            }
        } receiveValue: { [weak self] order in
            print("✅ Commande annulée")
            self?.currentOrder = order
        }
        .store(in: &cancellables)
    }
    
    // MARK: - Helpers
    private func getStatusDescription(_ status: OrderStatus) -> String {
        switch status {
        case .pending: return "En attente de confirmation"
        case .pending_payment: return "En attente de paiement"
        case .accepted: return "Acceptée par le restaurant"
        case .preparing: return "En cours de préparation"
        case .ready: return "Prête à récupérer"
        case .completed: return "Récupérée"
        case .cancelled: return "Annulée"
        }
    }
    
    private func showLocalNotification(for status: OrderStatus) {
        // Implémenter les notifications locales si nécessaire
        print("🔔 Notification locale: \(status.displayName)")
    }
    
    private func startPulseAnimation() {
        pulseAnimation = true
    }
    
    deinit {
        stopTracking()
    }
    
}
