//
//  OrderViewModel.swift
//  FoodReelsApp
//

import Foundation
import Combine
import UIKit

class OrderViewModel: ObservableObject {
    @Published var orders: [Order] = []
    @Published var managedOrders: [Order] = []
    @Published var currentOrder: Order?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var createOrderSuccess = false
    
    // Stripe Payment Properties
    @Published var shouldShowStripePayment = false
    @Published var currentPaymentIntent: OrderPaymentIntentData?
    
    private let orderService = OrderService.shared
    private let authViewModel: AuthViewModel
    var cancellables = Set<AnyCancellable>()
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
    }
    
    // MARK: - Create Order
    func createOrder(reelId: String, quantity: Int, customerNotes: String? = nil,
                    customUnitPrice: Double? = nil, paymentMethod: String = "cash") {
        print("🔄 Création commande avec méthode: \(paymentMethod)")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Veuillez vous connecter"
            return
        }
        
        isLoading = true
        errorMessage = nil
        createOrderSuccess = false
        
        orderService.createOrder(
            reelId: reelId,
            quantity: quantity,
            customerNotes: customerNotes,
            customUnitPrice: customUnitPrice,
            paymentMethod: paymentMethod,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            if case .failure(let error) = completion {
                print("❌ Erreur création commande: \(error)")
                self?.errorMessage = self?.parseErrorMessage(error)
                self?.createOrderSuccess = false
            }
        } receiveValue: { [weak self] order in
            print("✅ Commande créée: \(order.orderId)")
            print("📊 Statut: \(order.status.rawValue)")
            print("💳 Paiement: \(order.paymentStatus?.rawValue ?? "unknown")")
            
            self?.orders.insert(order, at: 0)
            self?.currentOrder = order
            
            // Traiter le paiement selon la méthode et le statut
            switch (paymentMethod, order.paymentStatus) {
            case ("card", .pending):
                // Paiement carte nécessaire
                self?.processStripePayment(for: order)
            case ("wallet", .paid):
                // Paiement wallet réussi
                self?.createOrderSuccess = true
                self?.successMessage = "Commande créée avec succès!"
            case ("cash", _), ("wallet", _), ("card", .paid):
                // Commandes avec paiement cash ou déjà payées
                self?.createOrderSuccess = true
                self?.successMessage = "Commande créée avec succès!"
            default:
                self?.createOrderSuccess = true
                self?.successMessage = "Commande créée avec succès!"
            }
        }
        .store(in: &cancellables)
    }
    
    // MARK: - Process Stripe Payment
    private func processStripePayment(for order: Order) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Erreur lors du traitement du paiement"
            return
        }
        
        print("💳 Traitement paiement Stripe pour commande: \(order.orderId)")
        
        orderService.createOrderPaymentIntent(orderId: order.orderId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    print("❌ Erreur création Payment Intent: \(error)")
                    self?.errorMessage = "Erreur de paiement: \(error.localizedDescription)"
                }
            } receiveValue: { [weak self] paymentIntent in
                print("✅ Payment Intent créé: \(paymentIntent.paymentIntentId)")
                print("💰 Montant: \(paymentIntent.amount)")
                print("🔐 Client Secret: \(paymentIntent.clientSecret)")
                self?.currentPaymentIntent = paymentIntent
                self?.shouldShowStripePayment = true
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Present Stripe Payment Sheet - VERSION CORRIGÉE
    func presentStripePayment(from viewController: UIViewController) {
        guard let paymentIntent = currentPaymentIntent,
              let currentOrder = currentOrder else {
            errorMessage = "Erreur de configuration du paiement"
            return
        }
        
        print("🎯 Présentation Stripe Payment POUR COMMANDE:")
        print("   📋 Order ID: \(currentOrder.orderId)")
        print("   💰 Amount: \(paymentIntent.amount)")
        print("   🔑 Payment Intent ID: \(paymentIntent.paymentIntentId)")
        print("   🔐 Client Secret: \(paymentIntent.clientSecret)")
        
        let stripeService = StripeService()
        stripeService.initialize()
        
        // ✅ CORRECTION CRITIQUE: Utiliser le Payment Intent de la COMMANDE
        stripeService.prepareWithExistingClientSecret(
            paymentIntent.clientSecret,
            amount: paymentIntent.amount
        )
        
        stripeService.presentPaymentSheet(from: viewController) { [weak self] success, paymentIntentId in
            if success {
                // ✅ TOUJOURS utiliser le Payment Intent ID de la COMMANDE
                let intentId = paymentIntent.paymentIntentId
                print("✅ Paiement Stripe réussi pour commande!")
                print("   🎯 Confirmation avec: \(intentId)")
                self?.confirmStripePayment(orderId: currentOrder.orderId, paymentIntentId: intentId)
            } else {
                self?.errorMessage = "Paiement échoué ou annulé"
                self?.shouldShowStripePayment = false
            }
        }
    }
    
    // MARK: - Confirm Stripe Payment
    private func confirmStripePayment(orderId: String, paymentIntentId: String) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            shouldShowStripePayment = false
            return
        }
        
        print("✅ Confirmation paiement Stripe:")
        print("   📋 Order ID: \(orderId)")
        print("   🔑 Payment Intent ID: \(paymentIntentId)")
        
        orderService.confirmOrderPayment(orderId: orderId, paymentIntentId: paymentIntentId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.shouldShowStripePayment = false
                
                if case .failure(let error) = completion {
                    print("❌ Erreur confirmation paiement: \(error)")
                    self?.errorMessage = "Erreur de confirmation du paiement: \(error.localizedDescription)"
                }
            } receiveValue: { [weak self] confirmedOrder in
                print("✅ Paiement confirmé pour commande: \(confirmedOrder.orderId)")
                print("📊 Nouveau statut: \(confirmedOrder.status.rawValue)")
                print("💳 Statut paiement: \(confirmedOrder.paymentStatus?.rawValue ?? "unknown")")
                
                self?.createOrderSuccess = true
                self?.successMessage = "Paiement effectué et commande confirmée!"
                
                // Mettre à jour la commande
                if let index = self?.orders.firstIndex(where: { $0.orderId == orderId }) {
                    self?.orders[index] = confirmedOrder
                }
                self?.currentOrder = confirmedOrder
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Helper Methods
    private func parseErrorMessage(_ error: Error) -> String {
        if let apiError = error as? APIError {
            return apiError.errorDescription ?? "Unknown error"
        }
        return error.localizedDescription
    }
    
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
    
    func clearSuccess() {
        createOrderSuccess = false
    }
    
    // MARK: - Fetch User Orders
    func fetchUserOrders() {
        print("🔄 [OrderViewModel] FETCH USER ORDERS - FORCE RELOAD")
        
        guard let token = authViewModel.getToken() else {
            print("❌ [OrderViewModel] Pas de token")
            errorMessage = "Authentication required"
            return
        }
        
        print("✅ [OrderViewModel] Token: \(token.prefix(30))...")
        
        // ✅ VIDER LE CACHE AVANT LA REQUÊTE
        URLCache.shared.removeAllCachedResponses()
        
        isLoading = true
        
        orderService.getUserOrders(token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    print("❌ [OrderViewModel] Erreur: \(error)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] orders in
                print("🎉 [OrderViewModel] COMMANDES REÇUES: \(orders.count)")
                
                // ✅ DEBUG DÉTAILLÉ
                for (i, order) in orders.enumerated() {
                    print("   📦 \(i+1). \(order.orderId) - \(order.dishName)")
                }
                
                self?.orders = orders.sorted { $0.createdAt > $1.createdAt }
                
                print("✅ [OrderViewModel] Array mis à jour: \(self?.orders.count ?? 0)")
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Fetch Managed Orders
    func fetchManagedOrders() {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        
        orderService.getManagedOrders(token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] orders in
                self?.managedOrders = orders.sorted { $0.createdAt > $1.createdAt }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Update Order Status
    func updateOrderStatus(orderId: String, status: OrderStatus,
                          estimatedPreparationTime: Int? = nil,
                          pickupInstructions: String? = nil) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        orderService.updateOrderStatus(
            orderId: orderId,
            status: status,
            estimatedPreparationTime: estimatedPreparationTime,
            pickupInstructions: pickupInstructions,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            if case .failure(let error) = completion {
                self?.errorMessage = self?.parseErrorMessage(error)
            }
        } receiveValue: { [weak self] updatedOrder in
            // Update in orders array
            if let index = self?.orders.firstIndex(where: { $0.orderId == orderId }) {
                self?.orders[index] = updatedOrder
            }
            // Update in managed orders array
            if let index = self?.managedOrders.firstIndex(where: { $0.orderId == orderId }) {
                self?.managedOrders[index] = updatedOrder
            }
            
            self?.successMessage = "Statut de commande mis à jour: \(status.displayName)"
        }
        .store(in: &cancellables)
    }
    
    // MARK: - Cancel Order
    func cancelOrder(orderId: String, reason: String) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        orderService.cancelOrder(orderId: orderId, reason: reason, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] cancelledOrder in
                if let index = self?.orders.firstIndex(where: { $0.orderId == orderId }) {
                    self?.orders[index] = cancelledOrder
                }
                
                self?.successMessage = "Commande annulée avec succès"
            }
            .store(in: &cancellables)
    }
    // ✅ AJOUTER CES MÉTHODES DANS OrderViewModel.swift

    // MARK: - Accept Order (Restaurant)
    func acceptOrder(
        orderId: String,
        estimatedPreparationTime: Int? = nil,
        acceptanceNotes: String? = nil
    ) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        orderService.acceptOrder(
            orderId: orderId,
            estimatedPreparationTime: estimatedPreparationTime,
            acceptanceNotes: acceptanceNotes,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            if case .failure(let error) = completion {
                self?.errorMessage = self?.parseErrorMessage(error)
            }
        } receiveValue: { [weak self] acceptedOrder in
            print("✅ Commande acceptée: \(acceptedOrder.orderId)")
            
            // Mettre à jour dans la liste des commandes gérées
            if let index = self?.managedOrders.firstIndex(where: { $0.orderId == orderId }) {
                self?.managedOrders[index] = acceptedOrder
            }
            
            self?.successMessage = "Commande acceptée! Le client a été notifié."
        }
        .store(in: &cancellables)
    }

    // MARK: - Reject Order (Restaurant)
    func rejectOrder(orderId: String, reason: String) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        orderService.rejectOrder(
            orderId: orderId,
            reason: reason,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            if case .failure(let error) = completion {
                self?.errorMessage = self?.parseErrorMessage(error)
            }
        } receiveValue: { [weak self] rejectedOrder in
            print("❌ Commande rejetée: \(rejectedOrder.orderId)")
            
            // Mettre à jour dans la liste
            if let index = self?.managedOrders.firstIndex(where: { $0.orderId == orderId }) {
                self?.managedOrders[index] = rejectedOrder
            }
            
            self?.successMessage = "Commande rejetée. Le client a été notifié."
        }
        .store(in: &cancellables)
    }
}
// MARK: - Extension for OrderHistoryView
extension OrderViewModel {
    // MARK: - Complete Order
    func completeOrder(orderId: String) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        orderService.completeOrder(orderId: orderId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] completedOrder in
                print("✅ Commande marquée comme complétée: \(completedOrder.orderId)")
                
                // Mettre à jour dans la liste
                if let index = self?.orders.firstIndex(where: { $0.orderId == orderId }) {
                    self?.orders[index] = completedOrder
                }
                
                self?.successMessage = "Commande marquée comme récupérée!"
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Mark Order as Completed (alias pour completeOrder)
    func markOrderAsCompleted(orderId: String) {
        completeOrder(orderId: orderId)
    }
    
    // MARK: - Clear Error
    func clearError() {
        errorMessage = nil
    }
}
