import Foundation
import Combine
import SwiftUI

class BoostViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    @Published var selectedPackage: BoostPackage?
    @Published var targetAudience: [String] = []
    @Published var customAmount: Double = 0.0
    @Published var customDuration: Int = 3
    
    // Boost Response Data
    @Published var paymentIntentId: String?
    @Published var clientSecret: String?
    @Published var boostInitialized = false
    
    // Stats
    @Published var boostStats: BoostStats?
    @Published var activeBoostedReels: [Reel] = []
    
    // MARK: - Services
    private let boostService = BoostService.shared
    private let authViewModel: AuthViewModel
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Computed Properties
    var estimatedImpressions: Int {
        let amount = selectedPackage?.amount ?? customAmount
        return boostService.calculateEstimatedImpressions(amount: amount)
    }
    
    var totalAmount: Double {
        return selectedPackage?.amount ?? customAmount
    }
    
    var durationDays: Int {
        return selectedPackage?.durationDays ?? customDuration
    }
    
    var isValidBoost: Bool {
        return totalAmount >= 5.0 && durationDays >= 1
    }
    
    // MARK: - Init
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
        setupObservers()
    }
    
    private func setupObservers() {
        // Observer les changements de package sélectionné
        $selectedPackage
            .sink { [weak self] package in
                if let package = package {
                    self?.customAmount = 0
                    self?.customDuration = package.durationDays
                    print("📦 [BoostVM] Package selected: \(package.name) - $\(package.amount)")
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Boost Actions
    
    /// Initier le boosting d'un reel
    func boostReel(_ reelId: String) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentification requise"
            return
        }
        
        guard isValidBoost else {
            errorMessage = "Montant minimum: $5.00"
            return
        }
        
        let request = BoostReelRequest(
            reelId: reelId,
            amount: totalAmount,
            durationDays: durationDays,
            targetAudience: targetAudience.isEmpty ? nil : targetAudience
        )
        
        // Validation
        let validation = boostService.validateBoostRequest(request)
        guard case .success = validation else {
            if case .failure(let error) = validation {
                errorMessage = error.localizedDescription
            }
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        print("🚀 [BoostVM] Initiating boost...")
        print("   Reel ID: \(reelId)")
        print("   Amount: $\(totalAmount)")
        print("   Duration: \(durationDays) days")
        
        boostService.boostReel(request, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                switch completion {
                case .finished:
                    print("✅ [BoostVM] Boost initialization completed")
                    
                case .failure(let error):
                    print("❌ [BoostVM] Boost failed: \(error)")
                    self?.errorMessage = self?.parseError(error)
                    self?.boostInitialized = false
                }
            } receiveValue: { [weak self] responseData in
                print("🎉 [BoostVM] Boost initialized successfully!")
                
                self?.paymentIntentId = responseData.payment_intent.payment_intent_id
                self?.clientSecret = responseData.payment_intent.client_secret
                self?.boostInitialized = true
                
                print("   Payment Intent: \(responseData.payment_intent.payment_intent_id)")
                print("   Client Secret: \(responseData.payment_intent.client_secret.prefix(20))...")
                
                // Maintenant, l'utilisateur doit compléter le paiement Stripe
                // Le frontend doit ouvrir Stripe Payment Sheet avec clientSecret
            }
            .store(in: &cancellables)
    }
    
    /// Confirmer le paiement après succès Stripe
    func confirmBoostPayment(paymentIntentId: String, receiptUrl: String? = nil) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentification requise"
            return
        }
        
        isLoading = true
        
        print("✅ [BoostVM] Confirming boost payment...")
        
        boostService.confirmBoostPayment(
            paymentIntentId: paymentIntentId,
            receiptUrl: receiptUrl,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            switch completion {
            case .finished:
                print("🎉 [BoostVM] Boost confirmed and activated!")
                self?.successMessage = "Votre reel est maintenant boosté!"
                self?.resetForm()
                
                // Notifier que le boost est actif
                NotificationCenter.default.post(
                    name: NSNotification.Name("BoostActivated"),
                    object: nil
                )
                
            case .failure(let error):
                print("❌ [BoostVM] Confirmation failed: \(error)")
                self?.errorMessage = self?.parseError(error)
            }
        } receiveValue: { [weak self] boostedReel in
            print("✅ [BoostVM] Reel updated with boost status")
            print("   Boost Status: active")
            print("   Max Impressions: \(boostedReel.boost_details?.max_impressions ?? 0)")
        }
        .store(in: &cancellables)
    }
    
    /// Annuler un boost actif
    func cancelBoost(_ reelId: String, completion: @escaping (Bool) -> Void) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentification requise"
            completion(false)
            return
        }
        
        let request = CancelBoostRequest(reelId: reelId)
        
        isLoading = true
        errorMessage = nil
        
        print("🚫 [BoostVM] Cancelling boost for: \(reelId)")
        
        boostService.cancelBoost(request, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] result in
                self?.isLoading = false
                
                switch result {
                case .finished:
                    print("✅ [BoostVM] Boost cancelled successfully")
                    self?.successMessage = "Boost annulé"
                    completion(true)
                    
                case .failure(let error):
                    print("❌ [BoostVM] Cancel failed: \(error)")
                    self?.errorMessage = self?.parseError(error)
                    completion(false)
                }
            } receiveValue: { [weak self] cancelData in
                if let refund = cancelData.refund_amount, refund > 0 {
                    self?.successMessage = "Boost annulé. Remboursement: $\(refund)"
                    print("💰 [BoostVM] Refund: $\(refund)")
                }
            }
            .store(in: &cancellables)
    }
    
    /// Récupérer les statistiques d'un boost
    func fetchBoostStats(_ reelId: String) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentification requise"
            return
        }
        
        isLoading = true
        
        print("📊 [BoostVM] Fetching boost stats for: \(reelId)")
        
        boostService.getBoostStats(reelId: reelId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    print("❌ [BoostVM] Stats fetch failed: \(error)")
                    self?.errorMessage = self?.parseError(error)
                }
            } receiveValue: { [weak self] stats in
                print("✅ [BoostVM] Stats received")
                self?.boostStats = stats
                
                print("   Impressions: \(stats.performance.impressions)")
                print("   Engagement Rate: \(stats.performance.engagement_rate)%")
                print("   ROI: \(stats.metrics.roi)%")
            }
            .store(in: &cancellables)
    }
    
    /// Récupérer les reels boostés actifs
    func fetchActiveBoostedReels() {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentification requise"
            return
        }
        
        isLoading = true
        
        print("🔥 [BoostVM] Fetching active boosted reels")
        
        boostService.getActiveBoostedReels(token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    print("❌ [BoostVM] Fetch failed: \(error)")
                    self?.errorMessage = self?.parseError(error)
                }
            } receiveValue: { [weak self] reels in
                print("✅ [BoostVM] \(reels.count) active boosted reels")
                self?.activeBoostedReels = reels
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Helper Methods
    
    func selectPackage(_ package: BoostPackage) {
        selectedPackage = package
        print("📦 [BoostVM] Package selected: \(package.name)")
    }
    
    func toggleAudience(_ category: String) {
        if targetAudience.contains(category) {
            targetAudience.removeAll { $0 == category }
            print("🎯 [BoostVM] Removed audience: \(category)")
        } else {
            targetAudience.append(category)
            print("🎯 [BoostVM] Added audience: \(category)")
        }
    }
    
    func resetForm() {
        selectedPackage = nil
        targetAudience = []
        customAmount = 0
        customDuration = 3
        boostInitialized = false
        paymentIntentId = nil
        clientSecret = nil
        print("🔄 [BoostVM] Form reset")
    }
    
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
    
    private func parseError(_ error: Error) -> String {
        if let boostError = error as? BoostService.BoostAPIError {
            return boostError.localizedDescription
        }
        return error.localizedDescription
    }
    
    // MARK: - Formatting Helpers
    
    func formattedAmount(_ amount: Double) -> String {
        return boostService.formatCurrency(amount)
    }
    
    func formattedImpressions(_ count: Int) -> String {
        return boostService.formatImpressions(count)
    }
    
    func progressPercentage(current: Int, max: Int) -> Double {
        guard max > 0 else { return 0 }
        return Double(current) / Double(max) * 100
    }
    
    deinit {
        print("🧹 [BoostVM] Deinitialized")
        cancellables.forEach { $0.cancel() }
    }
}
