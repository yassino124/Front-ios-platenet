//
//  TransactionModel.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 27/11/2025.
//

import Foundation

enum TransactionType: String, Codable {
    case deposit = "deposit"
    case payment = "payment"
    case refund = "refund"
    case withdrawal = "withdrawal"
    case transfer = "transfer"
    case fee = "fee"
}

enum TransactionStatus: String, Codable {
    case pending = "pending"
    case completed = "completed"
    case failed = "failed"
    case cancelled = "cancelled"
}

struct Transaction: Codable, Identifiable {
    let id: String
    let transactionId: String
    let userId: String
    let type: TransactionType
    let status: TransactionStatus
    let amount: Double
    let currency: String
    let description: String?
    let orderId: String?
    let stripePaymentIntentId: String?
    let stripeChargeId: String?
    let balanceBefore: Double
    let balanceAfter: Double
    let createdAt: String
    let completedAt: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case transactionId = "transaction_id"
        case userId = "user_id"
        case type, status, amount, currency, description
        case orderId = "order_id"
        case stripePaymentIntentId = "stripe_payment_intent_id"
        case stripeChargeId = "stripe_charge_id"
        case balanceBefore = "balance_before"
        case balanceAfter = "balance_after"
        case createdAt = "created_at"
        case completedAt = "completed_at"
    }
    
    // Initialiser personnalisé pour gérer les champs manquants
    init(id: String, transactionId: String, userId: String, type: TransactionType, status: TransactionStatus,
         amount: Double, currency: String, description: String?, orderId: String?,
         stripePaymentIntentId: String?, stripeChargeId: String?, balanceBefore: Double,
         balanceAfter: Double, createdAt: String, completedAt: String?) {
        self.id = id
        self.transactionId = transactionId
        self.userId = userId
        self.type = type
        self.status = status
        self.amount = amount
        self.currency = currency
        self.description = description
        self.orderId = orderId
        self.stripePaymentIntentId = stripePaymentIntentId
        self.stripeChargeId = stripeChargeId
        self.balanceBefore = balanceBefore
        self.balanceAfter = balanceAfter
        self.createdAt = createdAt
        self.completedAt = completedAt
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Décodez avec valeurs par défaut pour les champs optionnels
        id = try container.decodeIfPresent(String.self, forKey: .id) ?? UUID().uuidString
        transactionId = try container.decodeIfPresent(String.self, forKey: .transactionId) ?? "unknown_\(UUID().uuidString.prefix(8))"
        userId = try container.decodeIfPresent(String.self, forKey: .userId) ?? "unknown_user"
        type = try container.decode(TransactionType.self, forKey: .type)
        status = try container.decode(TransactionStatus.self, forKey: .status)
        amount = try container.decodeIfPresent(Double.self, forKey: .amount) ?? 0.0
        currency = try container.decodeIfPresent(String.self, forKey: .currency) ?? "USD"
        description = try container.decodeIfPresent(String.self, forKey: .description)
        orderId = try container.decodeIfPresent(String.self, forKey: .orderId)
        stripePaymentIntentId = try container.decodeIfPresent(String.self, forKey: .stripePaymentIntentId)
        stripeChargeId = try container.decodeIfPresent(String.self, forKey: .stripeChargeId)
        balanceBefore = try container.decodeIfPresent(Double.self, forKey: .balanceBefore) ?? 0.0
        balanceAfter = try container.decodeIfPresent(Double.self, forKey: .balanceAfter) ?? 0.0
        
        // Gestion robuste des dates
        if let createdAtString = try container.decodeIfPresent(String.self, forKey: .createdAt) {
            createdAt = createdAtString
        } else {
            createdAt = ISO8601DateFormatter().string(from: Date())
        }
        
        completedAt = try container.decodeIfPresent(String.self, forKey: .completedAt)
    }
}

struct BalanceResponse: Codable {
    let balance: Double
    let currency: String
    let formattedBalance: String
    let hasStripeAccount: Bool
    
    enum CodingKeys: String, CodingKey {
        case balance, currency
        case formattedBalance = "formatted_balance"
        case hasStripeAccount = "has_stripe_account"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        balance = try container.decodeIfPresent(Double.self, forKey: .balance) ?? 0.0
        currency = try container.decodeIfPresent(String.self, forKey: .currency) ?? "USD"
        formattedBalance = try container.decodeIfPresent(String.self, forKey: .formattedBalance) ?? "0.00 USD"
        hasStripeAccount = try container.decodeIfPresent(Bool.self, forKey: .hasStripeAccount) ?? false
    }
}

struct TransactionHistoryResponse: Codable {
    let transactions: [Transaction]
    let pagination: Pagination
    

    
    enum CodingKeys: String, CodingKey {
        case transactions, pagination
    }
}

struct DepositRequest: Codable {
    let amount: Double
    let paymentMethodId: String
    
    enum CodingKeys: String, CodingKey {
        case amount
        case paymentMethodId = "payment_method_id"
    }
}

struct PaymentRequest: Codable {
    let amount: Double
}

struct DepositResponse: Codable {
    let success: Bool
    let paymentIntentId: String
    let transactionId: String
    let status: String
    let newBalance: Double
    
    enum CodingKeys: String, CodingKey {
        case success
        case paymentIntentId = "payment_intent_id"
        case transactionId = "transaction_id"
        case status
        case newBalance = "new_balance"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        success = try container.decodeIfPresent(Bool.self, forKey: .success) ?? false
        paymentIntentId = try container.decodeIfPresent(String.self, forKey: .paymentIntentId) ?? ""
        transactionId = try container.decodeIfPresent(String.self, forKey: .transactionId) ?? ""
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "unknown"
        newBalance = try container.decodeIfPresent(Double.self, forKey: .newBalance) ?? 0.0
    }
}

struct PaymentIntentRequest1: Codable {
    let amount: Double
    let currency: String?
    
    init(amount: Double, currency: String? = "USD") {
        self.amount = amount
        self.currency = currency
    }
}

struct PaymentIntentResponse1: Codable {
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
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        clientSecret = try container.decodeIfPresent(String.self, forKey: .clientSecret) ?? ""
        paymentIntentId = try container.decodeIfPresent(String.self, forKey: .paymentIntentId) ?? ""
        status = try container.decodeIfPresent(String.self, forKey: .status) ?? "unknown"
        amount = try container.decodeIfPresent(Double.self, forKey: .amount) ?? 0.0
    }
}

struct VerifyPaymentRequest: Codable {
    let paymentIntentId: String
    
    enum CodingKeys: String, CodingKey {
        case paymentIntentId = "payment_intent_id"
    }
}
