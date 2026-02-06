//
//  StripeService.swift
//  FoodReelsApp
//

import Foundation
import StripePaymentSheet
import Combine
import UIKit

class StripeService: ObservableObject {
    @Published var paymentSheet: PaymentSheet?
    @Published var paymentResult: PaymentSheetResult?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var currentPaymentIntentId: String?
    
    private let backendBaseURL = "http://localhost:3000"
    //private let baseURL = "https://platenet-api-mlm5.onrender.com"
    private var cancellables = Set<AnyCancellable>()
    
    func initialize() {
        StripeAPI.defaultPublishableKey = "pk_test_51SX6K4PhTgyf9vGveXXsizsWtpqp6kvu9wllt5dYgDtimaEd4b6CiR3k8K24v6DFfozN6jFzdUIgEFhyCXOEBesn00I90YDDtQ"
    }
    
    // ✅ POUR RECHARGER LE WALLET
    func prepareWalletDeposit(amount: Double, currency: String = "usd", token: String?) async throws {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        guard let token = token else {
            throw NSError(domain: "StripeService", code: 5, userInfo: [NSLocalizedDescriptionKey: "Token d'authentification manquant"])
        }
        
        let walletService = WalletService.shared
        
        do {
            let paymentIntentResponse = try await walletService.createPaymentIntent(amount: amount, token: token)
                .eraseToAnyPublisher()
                .async()
            
            await MainActor.run {
                self.currentPaymentIntentId = paymentIntentResponse.paymentIntentId
                
                var configuration = PaymentSheet.Configuration()
                configuration.merchantDisplayName = "PlateNet"
                configuration.returnURL = "foodreelsapp://stripe-redirect"
                
                self.paymentSheet = PaymentSheet(
                    paymentIntentClientSecret: paymentIntentResponse.clientSecret,
                    configuration: configuration
                )
                self.isLoading = false
                
                print("✅ Payment Sheet préparé avec succès")
                print("🔑 Payment Intent ID: \(paymentIntentResponse.paymentIntentId)")
                print("💰 Montant: \(paymentIntentResponse.amount)")
                print("📊 Statut: \(paymentIntentResponse.status)")
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.errorMessage = "Erreur lors de la création du Payment Intent: \(error.localizedDescription)"
                print("❌ Erreur création Payment Intent: \(error)")
            }
            throw error
        }
    }
    
    // ✅ POUR LES COMMANDES - UTILISER LE PAYMENT INTENT EXISTANT
    func prepareWithExistingClientSecret(_ clientSecret: String, amount: Double? = nil) {
        isLoading = true
        errorMessage = nil
        
        // Extraire le payment intent ID du client secret
        let components = clientSecret.split(separator: "_")
        if components.count >= 2 {
            self.currentPaymentIntentId = "pi_\(components[1])"
        }
        
        var configuration = PaymentSheet.Configuration()
        configuration.merchantDisplayName = "PlateNet"
        configuration.returnURL = "foodreelsapp://stripe-redirect"
        
        self.paymentSheet = PaymentSheet(
            paymentIntentClientSecret: clientSecret,
            configuration: configuration
        )
        self.isLoading = false
        
        print("✅ Payment Sheet préparé avec client secret existant")
        print("🔑 Client Secret: \(clientSecret)")
        if let paymentIntentId = self.currentPaymentIntentId {
            print("🎯 Payment Intent ID: \(paymentIntentId)")
        }
        if let amount = amount {
            print("💰 Montant: \(amount)")
        }
    }
    
    // ✅ PRÉSENTER LE PAYMENT SHEET AVEC COMPLÉTION
    func presentPaymentSheet(from presentingViewController: UIViewController, completion: @escaping (Bool, String?) -> Void) {
        guard let paymentSheet = paymentSheet else {
            errorMessage = "Payment Sheet non initialisé"
            completion(false, "Payment Sheet non initialisé")
            return
        }
        
        paymentSheet.present(from: presentingViewController) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .completed:
                    self?.paymentResult = .completed
                    self?.errorMessage = nil
                    print("✅ Paiement Stripe réussi!")
                    
                    // ✅ APPELER LE COMPLÉTION AVEC SUCCÈS
                    if let paymentIntentId = self?.currentPaymentIntentId {
                        completion(true, paymentIntentId)
                    } else {
                        completion(true, nil)
                    }
                    
                case .canceled:
                    self?.paymentResult = .canceled
                    self?.errorMessage = nil
                    print("❌ Paiement annulé")
                    completion(false, "Paiement annulé")
                    
                case .failed(let error):
                    self?.paymentResult = .failed(error: error)
                    self?.errorMessage = error.localizedDescription
                    print("❌ Erreur paiement: \(error.localizedDescription)")
                    completion(false, error.localizedDescription)
                }
            }
        }
    }
    
    func reset() {
        paymentSheet = nil
        paymentResult = nil
        errorMessage = nil
        isLoading = false
        currentPaymentIntentId = nil
    }
    
    func getCurrentPaymentIntentId() -> String? {
        return currentPaymentIntentId
    }
}

// ✅ Extension pour utiliser Combine avec async/await
extension Publisher {
    func async() async throws -> Output {
        try await withCheckedThrowingContinuation { continuation in
            var cancellable: AnyCancellable?
            cancellable = self
                .sink(
                    receiveCompletion: { completion in
                        switch completion {
                        case .finished:
                            break
                        case .failure(let error):
                            continuation.resume(throwing: error)
                        }
                        cancellable?.cancel()
                    },
                    receiveValue: { value in
                        continuation.resume(returning: value)
                    }
                )
        }
    }
}

// ✅ Modèles de données pour Stripe
struct PaymentIntentData1: Codable {
    let clientSecret: String
    let paymentIntentId: String
    let status: String
    let amount: Double
    
    enum CodingKeys: String, CodingKey {
        case clientSecret = "client_secret"
        case paymentIntentId = "payment_intent_id"
        case status
        case amount
    }
}

enum PaymentSheetResult {
    case completed
    case canceled
    case failed(error: Error)
}
