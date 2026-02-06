//
//  WalletService.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 27/11/2025.
//

import Foundation
import Combine

class WalletService: ObservableObject {
    static let shared = WalletService()
    private let apiService = APIService.shared
    
    private init() {}
    
    // ✅ CREATE PAYMENT INTENT
    func createPaymentIntent(amount: Double, token: String) -> AnyPublisher<PaymentIntentResponse1, Error> {
        let endpoint = "/wallet/create-payment-intent"
        
        let request = PaymentIntentRequest1(amount: amount, currency: "usd")
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            print("🌐 Creating Payment Intent: \(amount) USD")
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .handleEvents(receiveOutput: { response in
                    print("✅ Payment Intent created: \(response.data.paymentIntentId)")
                }, receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        print("❌ Payment Intent error: \(error)")
                    }
                })
                .tryMap { (response: WalletResponse<PaymentIntentResponse1>) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            print("❌ Encoding error: \(error)")
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // ✅ GET BALANCE - CORRIGÉ POUR 304
    func getBalance(token: String) -> AnyPublisher<BalanceResponse, Error> {
        let endpoint = "/wallet/balance"
        
        print("🌐 Fetching balance...")
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .handleEvents(receiveOutput: { response in
                print("✅ Balance received: \(response.data.balance) \(response.data.currency)")
            }, receiveCompletion: { completion in
                if case .failure(let error) = completion {
                    print("❌ Balance error: \(error)")
                }
            })
            .tryMap { (response: WalletResponse<BalanceResponse>) in
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // ✅ GET TRANSACTIONS - CORRIGÉ POUR 304 ET DONNÉES MANQUANTES
    func getTransactionHistory(page: Int = 1, limit: Int = 20, token: String) -> AnyPublisher<TransactionHistoryResponse, Error> {
      let endpoint = "/wallet/transactions?page=\(page)&limit=\(limit)"
      
      print("🌐 [DEBUG] Fetching transactions from: \(endpoint)")
      
      return apiService.apiRequest(endpoint, method: "GET", token: token)
        .tryMap { (response: WalletResponse<TransactionHistoryResponse>) -> TransactionHistoryResponse in
          print("📦 [DEBUG] Raw response: \(response)")
          print("📊 [DEBUG] Status code: \(response.statusCode)")
          
          if response.statusCode == 304 {
            print("⚠️ [DEBUG] 304 Not Modified - utiliser le cache")
          }
          
          return response.data
        }
        .eraseToAnyPublisher()
    }
    
    // ✅ VALIDER ET CORRIGER LES TRANSACTIONS
    private func validateAndFixTransaction(_ transaction: Transaction) -> Transaction? {
        // Vérifier que les champs requis ne sont pas vides
        guard !transaction.id.isEmpty else {
            print("⚠️ Transaction ignorée: ID manquant")
            return nil
        }
        
        return transaction
    }
    
    // ✅ VERIFY PAYMENT
    func verifyPayment(paymentIntentId: String, token: String) -> AnyPublisher<Transaction, Error> {
        let endpoint = "/wallet/verify-payment"
        
        print("🔍 Verifying payment: \(paymentIntentId)")
        
        let request = VerifyPaymentRequest(paymentIntentId: paymentIntentId)
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: WalletResponse<Transaction>) -> Transaction in
                    return response.data
                }
                .handleEvents(receiveOutput: { transaction in
                    print("✅ Payment verified: \(transaction.amount) \(transaction.currency)")
                }, receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        print("❌ Verification error: \(error)")
                    }
                })
                .eraseToAnyPublisher()
        } catch {
            print("❌ Encoding error: \(error)")
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Recharger le wallet
    func depositToWallet(amount: Double, paymentMethodId: String, token: String) -> AnyPublisher<DepositResponse, Error> {
        let endpoint = "/wallet/deposit"
        
        let request = DepositRequest(
            amount: amount,
            paymentMethodId: paymentMethodId
        )
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: WalletResponse<DepositResponse>) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Payer une commande avec wallet
    func payOrderWithWallet(orderId: String, amount: Double, token: String) -> AnyPublisher<Transaction, Error> {
        let endpoint = "/wallet/pay-order/\(orderId)"
        
        let request = PaymentRequest(amount: amount)
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: WalletResponse<Transaction>) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Remboursement
    func refundOrder(orderId: String, amount: Double, token: String) -> AnyPublisher<Transaction, Error> {
        let endpoint = "/wallet/refund/\(orderId)"
        
        let request = PaymentRequest(amount: amount)
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: WalletResponse<Transaction>) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Initialiser Stripe
    func initializeStripeAccount(token: String) -> AnyPublisher<StripeAccountResponse, Error> {
        let endpoint = "/wallet/initialize-stripe"
        
        return apiService.apiRequest(endpoint, method: "POST", token: token)
            .tryMap { (response: WalletResponse<StripeAccountResponse>) in
                return response.data
            }
            .eraseToAnyPublisher()
    }
}

// MARK: - Response Models
struct WalletResponse<T: Codable>: Codable {
    let statusCode: Int
    let message: String
    let data: T
}

struct StripeAccountResponse: Codable {
    let customerId: String
    let message: String
    
    enum CodingKeys: String, CodingKey {
        case customerId = "customer_id"
        case message
    }
}
