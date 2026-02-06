//
//  MessageModel.swift
//  FoodReelsApp
//

import Foundation

enum MessageType: String, Codable, CaseIterable {
    case orderCreated = "order_created"
    case orderStatusUpdated = "order_status_updated"
    case orderCancelled = "order_cancelled"
    case orderCompleted = "order_completed"
    case customerMessage = "customer_message"
    case restaurantMessage = "restaurant_message"
    case systemNotification = "system_notification"
    case orderApproved = "order_approved"
    case orderRejected = "order_rejected"
    
    var displayName: String {
        switch self {
        case .orderCreated: return "Nouvelle commande"
        case .orderStatusUpdated: return "Statut mis à jour"
        case .orderCancelled: return "Commande annulée"
        case .orderCompleted: return "Commande terminée"
        case .customerMessage: return "Message client"
        case .restaurantMessage: return "Message restaurant"
        case .systemNotification: return "Notification système"
        case .orderApproved: return "Commande approuvée"
        case .orderRejected: return "Commande rejetée"
        }
    }
    
    var icon: String {
        switch self {
        case .orderCreated: return "cart.fill"
        case .orderStatusUpdated: return "arrow.triangle.2.circlepath"
        case .orderCancelled: return "xmark.circle.fill"
        case .orderCompleted: return "checkmark.circle.fill"
        case .customerMessage: return "message.fill"
        case .restaurantMessage: return "building.2.fill"
        case .systemNotification: return "bell.fill"
        case .orderApproved: return "checkmark.circle.fill"
        case .orderRejected: return "xmark.circle.fill"
        }
    }
    
    var iconColor: String {
        switch self {
        case .orderCreated: return "FFA500"
        case .orderStatusUpdated: return "0000FF"
        case .orderCancelled: return "FF0000"
        case .orderCompleted: return "008000"
        case .customerMessage: return "6A0DAD"
        case .restaurantMessage: return "FF69B4"
        case .systemNotification: return "808080"
        case .orderApproved: return "008000" // Vert
        case .orderRejected: return "FF0000" // Rouge
        }
    }
}

// MARK: - Modèles pour les objets populés
struct MessageSender: Codable {
    let id: String?
    let userId: String?
    let username: String?
    let fullName: String?
    let profilePicture: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case userId = "user_id"
        case username
        case fullName = "full_name"
        case profilePicture = "profile_picture"
    }
    
    // Obtenir le nom à afficher
    var displayName: String {
        fullName ?? username ?? "Utilisateur"
    }
}

struct MessageOrder: Codable {
    let id: String?
    let orderId: String?
    let dishName: String?
    let quantity: Int?
    let status: String?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case orderId = "order_id"
        case dishName = "dish_name"
        case quantity
        case status
    }
}

struct Message: Codable, Identifiable {
    let id: String
    let messageId: String
    let recipientId: String
    let sender: MessageSender?      // Objet populé
    let order: MessageOrder?        // Objet populé
    let messageType: MessageType
    let title: String
    let content: String
    var isRead: Bool
    let readAt: String?
    let metadata: MessageMetadata?
    let createdAt: String
    
    // Propriétés calculées pour compatibilité
    var senderId: String? {
        sender?.id ?? sender?.userId
    }
    
    var orderId: String? {
        order?.id ?? order?.orderId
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
    
    var timeAgo: String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        guard let date = dateFormatter.date(from: createdAt) else { return "" }
        
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.minute, .hour, .day], from: date, to: now)
        
        if let days = components.day, days > 0 {
            return "\(days)j"
        } else if let hours = components.hour, hours > 0 {
            return "\(hours)h"
        } else if let minutes = components.minute, minutes > 0 {
            return "\(minutes)min"
        } else {
            return "Maintenant"
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case messageId = "message_id"
        case recipientId = "recipient_id"
        case sender = "sender_id"       // Backend renvoie l'objet sous cette clé
        case order = "order_id"         // Backend renvoie l'objet sous cette clé
        case messageType = "message_type"
        case title, content
        case isRead = "is_read"
        case readAt = "read_at"
        case metadata
        case createdAt = "created_at"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Propriétés requises
        id = try container.decode(String.self, forKey: .id)
        messageId = try container.decode(String.self, forKey: .messageId)
        messageType = try container.decode(MessageType.self, forKey: .messageType)
        title = try container.decode(String.self, forKey: .title)
        content = try container.decode(String.self, forKey: .content)
        isRead = try container.decodeIfPresent(Bool.self, forKey: .isRead) ?? false
        createdAt = try container.decode(String.self, forKey: .createdAt)
        
        // recipient_id peut être String ou Object
        if let recipientObj = try? container.decode(MessageSender.self, forKey: .recipientId) {
            recipientId = recipientObj.id ?? recipientObj.userId ?? ""
        } else if let recipientStr = try? container.decode(String.self, forKey: .recipientId) {
            recipientId = recipientStr
        } else {
            recipientId = ""
        }
        
        // sender_id - décodage flexible (String ou Object)
        if let senderObj = try? container.decode(MessageSender.self, forKey: .sender) {
            sender = senderObj
        } else if let senderStr = try? container.decode(String.self, forKey: .sender) {
            sender = MessageSender(id: senderStr, userId: senderStr, username: nil, fullName: nil, profilePicture: nil)
        } else {
            sender = nil
        }
        
        // order_id - décodage flexible (String ou Object)
        if let orderObj = try? container.decode(MessageOrder.self, forKey: .order) {
            order = orderObj
        } else if let orderStr = try? container.decode(String.self, forKey: .order) {
            order = MessageOrder(id: orderStr, orderId: orderStr, dishName: nil, quantity: nil, status: nil)
        } else {
            order = nil
        }
        
        // Optionnels
        readAt = try container.decodeIfPresent(String.self, forKey: .readAt)
        metadata = try container.decodeIfPresent(MessageMetadata.self, forKey: .metadata)
        
        print("✅ Message decoded: \(messageId)")
    }
}

struct MessageMetadata: Codable {
    let orderStatus: String?
    let newStatus: String?
    let restaurantName: String?
    let customerName: String?
    let dishName: String?
    let quantity: Int?
    let totalPrice: Double?
    let orderId: String?
    let estimatedPreparationTime: Int?
    let pickupInstructions: String?
    let cancellationReason: String?
    let isApproved: Bool?
    let rejectionReason: String?
    let refundExpected: Bool?
    
    enum CodingKeys: String, CodingKey {
        case orderStatus = "order_status"
        case newStatus = "new_status"
        case restaurantName = "restaurant_name"
        case customerName = "customer_name"
        case dishName = "dish_name"
        case quantity
        case totalPrice = "total_price"
        case orderId = "order_id"
        case estimatedPreparationTime = "estimated_preparation_time"
        case pickupInstructions = "pickup_instructions"
        case cancellationReason = "cancellation_reason"
        case isApproved = "is_approved"
        case rejectionReason = "rejection_reason"
        case refundExpected = "refund_expected"
    }
}

// MARK: - Response models
struct MessagesPageResponse: Codable {
    let statusCode: Int
    let message: String
    let data: MessagesData
}

struct MessagesData: Codable {
    let messages: [Message]
    let pagination: PaginationInfo
}

struct PaginationInfo1: Codable {
    let page: Int
    let limit: Int
    let total: Int
    let pages: Int
    let hasMore: Bool
    
    enum CodingKeys: String, CodingKey {
        case page, limit, total, pages
        case hasMore = "has_more"
    }
}

struct UnreadCountResponse: Codable {
    let statusCode: Int
    let message: String
    let data: UnreadCountData
}

struct UnreadCountData: Codable {
    let unreadCount: Int
    
    enum CodingKeys: String, CodingKey {
        case unreadCount = "unread_count"
    }
}

struct MessageActionResponse: Codable {
    let statusCode: Int
    let message: String
    let data: Message?
}

struct DeleteMessageResponse: Codable {
    let statusCode: Int
    let message: String
    let data: DeletedCount
}

struct DeletedCount: Codable {
    let deletedCount: Int
    
    enum CodingKeys: String, CodingKey {
        case deletedCount = "deleted_count"
    }
}
