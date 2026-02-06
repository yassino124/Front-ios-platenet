import Foundation
import Combine
import UIKit

class WalletViewModel: ObservableObject {
    @Published var balance: Double = 0.0
    @Published var transactions: [Transaction] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    private let walletService = WalletService.shared
    private let authViewModel: AuthViewModel
    private var cancellables = Set<AnyCancellable>()
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
    }
    
    // ✅ RECHARGER LE WALLET AVEC STRIPE - VERSION CORRIGÉE
    func processWalletDeposit(amount: Double, presentingViewController: UIViewController) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        let stripeService = StripeService()
        stripeService.initialize()
        
        Task {
            do {
                // 1. Créer le Payment Intent
                try await stripeService.prepareWalletDeposit(amount: amount, token: token)
                
                await MainActor.run {
                    self.isLoading = false
                    
                    // 2. Présenter le payment sheet
                    stripeService.presentPaymentSheet(from: presentingViewController) { [weak self] success, paymentIntentId in
                        if success, let paymentIntentId = paymentIntentId {
                            // ✅ 3. VÉRIFIER IMMÉDIATEMENT LE PAIEMENT
                            self?.verifyAndCreditPayment(paymentIntentId: paymentIntentId, amount: amount)
                        } else {
                            self?.errorMessage = "Paiement annulé ou échoué"
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    self.isLoading = false
                    self.errorMessage = "Erreur: \(error.localizedDescription)"
                }
            }
        }
    }
    private func verifyAndCreditPayment(paymentIntentId: String, amount: Double) {
        guard let token = authViewModel.getToken() else { return }
        
        print("🔍 Vérification immédiate du paiement: \(paymentIntentId)")
        
        // 1. D'abord vérifier le statut
        walletService.verifyPayment(paymentIntentId: paymentIntentId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    print("⚠️ Vérification échouée: \(error)")
                    // Essayer avec le webhook après 2 secondes
                    self?.waitForWebhookFallback()
                }
            } receiveValue: { [weak self] transaction in
                print("✅ Paiement vérifié! Nouveau solde: \(transaction.balanceAfter)")
                
                // Mettre à jour le solde immédiatement
                self?.balance = transaction.balanceAfter
                self?.fetchTransactions()
                self?.successMessage = "Rechargement réussi! 🎉"
            }
            .store(in: &cancellables)
    }
    // ✅ FALLBACK: Attendre le webhook si la vérification échoue
    private func waitForWebhookFallback() {
        print("⏳ Attente du webhook Stripe (fallback)...")
        
        // Rafraîchir après 3 secondes
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.fetchBalance()
            self?.fetchTransactions()
            self?.successMessage = "Rechargement en cours de traitement..."
        }
        
        // Rafraîchir à nouveau après 6 secondes pour être sûr
        DispatchQueue.main.asyncAfter(deadline: .now() + 6.0) { [weak self] in
            self?.fetchBalance()
        }
    }
    // ✅ GÉRER LE SUCCÈS DU PAIEMENT - VERSION COMPLÈTE
    private func handleSuccessfulPayment(paymentIntentId: String?, amount: Double) {
        guard let paymentIntentId = paymentIntentId else {
            // Si pas d'ID, on rafraîchit simplement
            fetchBalance()
            fetchTransactions()
            successMessage = "Paiement réussi! Vérification en cours..."
            return
        }
        
        successMessage = "Paiement réussi! Mise à jour du solde..."
        
        // ✅ OPTION 1: Attendre le webhook (recommandé)
        waitForWebhookAndRefresh()
        
        // ✅ OPTION 2: Vérification manuelle immédiate (backup)
        verifyPaymentManually(paymentIntentId: paymentIntentId, amount: amount)
    }
    
    // ✅ ATTENDRE LE WEBHOOK STRIPE
    private func waitForWebhookAndRefresh() {
        // Attendre 3 secondes pour que le webhook Stripe crédite le wallet
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) { [weak self] in
            self?.fetchBalance()
            self?.fetchTransactions()
            self?.successMessage = "Rechargement réussi! 🎉"
        }
    }
    
    // ✅ VÉRIFICATION MANUELLE DE SÉCURITÉ
    private func verifyPaymentManually(paymentIntentId: String, amount: Double) {
        guard let token = authViewModel.getToken() else { return }
        
        // Vérifier après 5 secondes supplémentaires
        DispatchQueue.main.asyncAfter(deadline: .now() + 5.0) { [weak self] in
            self?.walletService.verifyPayment(paymentIntentId: paymentIntentId, token: token)
                .receive(on: DispatchQueue.main)
                .sink { completion in
                    if case .failure(let error) = completion {
                        print("⚠️ Vérification échouée: \(error)")
                        // On ne fait rien, le webhook devrait gérer ça
                    }
                } receiveValue: { [weak self] transaction in
                    print("✅ Paiement vérifié manuellement!")
                    self?.balance = transaction.balanceAfter
                    self?.fetchTransactions()
                }
                .store(in: &self!.cancellables)
        }
    }
    
    // ✅ OBTENIR LE SOLDE
    func fetchBalance() {
        guard let token = authViewModel.getToken() else { return }
        
        // ✅ Zid timestamp bech yforce refresh
        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        let endpoint = "/wallet/balance?_t=\(timestamp)"
        
        walletService.getBalance(token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                // ...
            } receiveValue: { [weak self] balanceResponse in
                self?.balance = balanceResponse.balance
                print("✅ Solde: \(balanceResponse.balance)")
            }
            .store(in: &cancellables)
    }
    
    // ✅ HISTORIQUE DES TRANSACTIONS
    func fetchTransactions(page: Int = 1, limit: Int = 20) {
        guard let token = authViewModel.getToken() else { return }
        
        // ✅ Zid timestamp
        let timestamp = Int(Date().timeIntervalSince1970 * 1000)
        let endpoint = "/wallet/transactions?page=\(page)&limit=\(limit)&_t=\(timestamp)"
        
        print("🔄 Force refresh avec timestamp: \(timestamp)")
        
        walletService.getTransactionHistory(page: page, limit: limit, token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                // ...
            } receiveValue: { [weak self] response in
                self?.transactions = response.transactions
                print("✅ \(response.transactions.count) transactions")
            }
            .store(in: &cancellables)
    }

    
    // ✅ PAIER UNE COMMANDE
    func payOrder(orderId: String, amount: Double) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        
        walletService.payOrderWithWallet(orderId: orderId, amount: amount, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] transaction in
                self?.balance = transaction.balanceAfter
                self?.successMessage = "Paiement effectué avec succès"
                self?.fetchBalance()
                self?.fetchTransactions()
            }
            .store(in: &cancellables)
    }
    
    // ✅ REMBOURSEMENT
    func refundOrder(orderId: String, amount: Double) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        
        walletService.refundOrder(orderId: orderId, amount: amount, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] transaction in
                self?.balance = transaction.balanceAfter
                self?.successMessage = "Remboursement effectué"
                self?.fetchBalance()
                self?.fetchTransactions()
            }
            .store(in: &cancellables)
    }
    
    // ✅ INITIALISER STRIPE
    func initializeStripeAccount() {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        
        walletService.initializeStripeAccount(token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] response in
                self?.successMessage = response.message
                print("✅ Compte Stripe initialisé: \(response.customerId)")
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Helpers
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
}
