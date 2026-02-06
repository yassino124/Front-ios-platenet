//
//  OrderModel.swift
//  FoodReelsApp
//

import Foundation

enum OrderStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case pending_payment = "pending_payment"
    case accepted = "accepted"
    case preparing = "preparing"
    case ready = "ready"
    case completed = "completed"
    case cancelled = "cancelled"
    
    var displayName: String {
        switch self {
        case .pending: return "En attente"
        case .pending_payment: return "En attente de paiement"
        case .accepted: return "Acceptée"
        case .preparing: return "En préparation"
        case .ready: return "Prête"
        case .completed: return "Terminée"
        case .cancelled: return "Annulée"
        }
    }
    
    var color: String {
        switch self {
        case .pending: return "FFA500"
        case .pending_payment: return "FFA500"
        case .accepted: return "0000FF"
        case .preparing: return "FFD700"
        case .ready: return "008000"
        case .completed: return "808080"
        case .cancelled: return "FF0000"
        }
    }
}

enum PaymentMethod: String, Codable {
    case cash = "cash"
    case wallet = "wallet"
    case card = "card"
    
    var displayName: String {
        switch self {
        case .cash: return "Paiement à la livraison"
        case .wallet: return "Portefeuille"
        case .card: return "Carte bancaire"
        }
    }
}

enum PaymentStatus: String, Codable {
    case pending = "pending"
    case paid = "paid"
    case failed = "failed"
    case refunded = "refunded"
    case cancelled = "cancelled"
    case cash_on_delivery = "cash_on_delivery"
    
    var displayName: String {
        switch self {
        case .pending: return "En attente"
        case .paid: return "Payé"
        case .failed: return "Échoué"
        case .refunded: return "Remboursé"
        case .cancelled: return "Annulé"
        case .cash_on_delivery: return "Paiement à la livraison"
        }
    }
}

// MARK: - Modèles pour les objets populés
struct OrderUser: Codable {
    let id: String?
    let userId: String?
    let username: String?
    let fullName: String?
    let profilePicture: String?
    let phoneNumber: String?
    let role: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case userId = "user_id"
        case username
        case fullName = "full_name"
        case profilePicture = "profile_picture"
        case phoneNumber = "phone_number"
        case role
    }
}

struct OrderReel: Codable {
    let id: String?
    let reelId: String?
    let videoUrl: String?
    let thumbnailUrl: String?
    let caption: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case reelId = "reel_id"
        case videoUrl = "video_url"
        case thumbnailUrl = "thumbnail_url"
        case caption
    }
}

struct Order: Codable, Identifiable {
    let id: String
    let orderId: String
    let user: OrderUser?
    let reel: OrderReel?
    let restaurant: OrderUser?
    let dishName: String
    let quantity: Int
    let unitPrice: Double?
    let totalPrice: Double?
    let status: OrderStatus
    let paymentMethod: PaymentMethod?
    let paymentStatus: PaymentStatus?
    let customerNotes: String?
    let cancellationReason: String?
    let estimatedPreparationTime: Int?
    let pickupInstructions: String?
    let stripePaymentIntentId: String?
    let createdAt: String
    let updatedAt: String
    let acceptedAt: String?
    let preparingAt: String?
    let readyAt: String?
    let completedAt: String?
    let cancelledAt: String?
    
    var userId: String {
        user?.id ?? user?.userId ?? ""
    }
    
    var reelId: String {
        reel?.id ?? reel?.reelId ?? ""
    }
    
    var restaurantId: String {
        restaurant?.id ?? restaurant?.userId ?? ""
    }
    
    var formattedCreatedAt: String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        if let date = dateFormatter.date(from: createdAt) {
            dateFormatter.dateFormat = "dd/MM/yyyy HH:mm"
            return dateFormatter.string(from: date)
        }
        return createdAt
    }
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case orderId = "order_id"
        case user = "user_id"
        case reel = "reel_id"
        case restaurant = "restaurant_id"
        case dishName = "dish_name"
        case quantity
        case unitPrice = "unit_price"
        case totalPrice = "total_price"
        case status
        case paymentMethod = "payment_method"
        case paymentStatus = "payment_status"
        case customerNotes = "customer_notes"
        case cancellationReason = "cancellation_reason"
        case estimatedPreparationTime = "estimated_preparation_time"
        case pickupInstructions = "pickup_instructions"
        case stripePaymentIntentId = "stripe_payment_intent_id"
        case createdAt = "created_at"
        case updatedAt = "updated_at"
        case acceptedAt = "accepted_at"
        case preparingAt = "preparing_at"
        case readyAt = "ready_at"
        case completedAt = "completed_at"
        case cancelledAt = "cancelled_at"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        orderId = try container.decode(String.self, forKey: .orderId)
        dishName = try container.decode(String.self, forKey: .dishName)
        quantity = try container.decode(Int.self, forKey: .quantity)
        status = try container.decode(OrderStatus.self, forKey: .status)
        createdAt = try container.decode(String.self, forKey: .createdAt)
        updatedAt = try container.decode(String.self, forKey: .updatedAt)
        
        // Décodage flexible pour user_id
        if let userObj = try? container.decode(OrderUser.self, forKey: .user) {
            user = userObj
        } else if let userStr = try? container.decode(String.self, forKey: .user) {
            user = OrderUser(id: userStr, userId: userStr, username: nil, fullName: nil, profilePicture: nil, phoneNumber: nil, role: nil)
        } else {
            user = nil
        }
        
        // Décodage flexible pour reel_id
        if let reelObj = try? container.decode(OrderReel.self, forKey: .reel) {
            reel = reelObj
        } else if let reelStr = try? container.decode(String.self, forKey: .reel) {
            reel = OrderReel(id: reelStr, reelId: reelStr, videoUrl: nil, thumbnailUrl: nil, caption: nil)
        } else {
            reel = nil
        }
        
        // Décodage flexible pour restaurant_id
        if let restaurantObj = try? container.decode(OrderUser.self, forKey: .restaurant) {
            restaurant = restaurantObj
        } else if let restaurantStr = try? container.decode(String.self, forKey: .restaurant) {
            restaurant = OrderUser(id: restaurantStr, userId: restaurantStr, username: nil, fullName: nil, profilePicture: nil, phoneNumber: nil, role: nil)
        } else {
            restaurant = nil
        }
        
        // Optionnels
        unitPrice = try container.decodeIfPresent(Double.self, forKey: .unitPrice)
        totalPrice = try container.decodeIfPresent(Double.self, forKey: .totalPrice)
        paymentMethod = try container.decodeIfPresent(PaymentMethod.self, forKey: .paymentMethod)
        paymentStatus = try container.decodeIfPresent(PaymentStatus.self, forKey: .paymentStatus)
        customerNotes = try container.decodeIfPresent(String.self, forKey: .customerNotes)
        cancellationReason = try container.decodeIfPresent(String.self, forKey: .cancellationReason)
        estimatedPreparationTime = try container.decodeIfPresent(Int.self, forKey: .estimatedPreparationTime)
        pickupInstructions = try container.decodeIfPresent(String.self, forKey: .pickupInstructions)
        stripePaymentIntentId = try container.decodeIfPresent(String.self, forKey: .stripePaymentIntentId)
        acceptedAt = try container.decodeIfPresent(String.self, forKey: .acceptedAt)
        preparingAt = try container.decodeIfPresent(String.self, forKey: .preparingAt)
        readyAt = try container.decodeIfPresent(String.self, forKey: .readyAt)
        completedAt = try container.decodeIfPresent(String.self, forKey: .completedAt)
        cancelledAt = try container.decodeIfPresent(String.self, forKey: .cancelledAt)
    }
}

// MARK: - Requests
struct CreateOrderRequest: Codable {
    let reelId: String
    let quantity: Int
    let customerNotes: String?
    let paymentMethod: String?
    let customUnitPrice: Double?
    
    enum CodingKeys: String, CodingKey {
        case reelId = "reel_id"
        case quantity
        case customerNotes = "customer_notes"
        case paymentMethod = "payment_method"
        case customUnitPrice = "custom_unit_price"
    }
    
    init(reelId: String, quantity: Int, customerNotes: String? = nil,
         paymentMethod: String? = nil, customUnitPrice: Double? = nil) {
        self.reelId = reelId
        self.quantity = quantity
        self.customerNotes = customerNotes
        self.paymentMethod = paymentMethod
        self.customUnitPrice = customUnitPrice
    }
}

struct ConfirmPaymentRequest: Codable {
    let paymentIntentId: String
    
    enum CodingKeys: String, CodingKey {
        case paymentIntentId = "payment_intent_id"
    }
}

// MARK: - Responses
struct OrderResponse: Codable {
    let statusCode: Int
    let message: String
    let data: Order
}

struct OrdersResponse: Codable {
    let statusCode: Int
    let message: String
    let data: OrdersData
}

struct OrdersData: Codable {
    let orders: [Order]
    let pagination: Pagination
}

struct Pagination1: Codable {
    let total: Int
    let page: Int
    let limit: Int
    let pages: Int
}

// ✅ CORRECTION: Renommer pour éviter l'ambiguïté
struct OrderPaymentIntentResponse: Codable {
    let statusCode: Int
    let message: String
    let data: OrderPaymentIntentData
}

struct OrderPaymentIntentData: Codable {
    let clientSecret: String
    let paymentIntentId: String
    let amount: Double
    let currency: String
    let orderId: String
    let status: String
    
    enum CodingKeys: String, CodingKey {
        case clientSecret = "client_secret"
        case paymentIntentId = "payment_intent_id"
        case amount, currency
        case orderId = "order_id"
        case status
    }
}
