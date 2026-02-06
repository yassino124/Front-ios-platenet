//
//  MessageService.swift
//  FoodReelsApp
//

import Foundation
import Combine

class MessageService: ObservableObject {
    private let apiService = APIService.shared
    static let shared = MessageService()
    
    // MARK: - Get Messages (avec pagination)
    func getMessages(token: String, page: Int = 1, limit: Int = 20) -> AnyPublisher<[Message], Error> {
        let endpoint = "/messages/inbox?page=\(page)&limit=\(limit)"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: MessagesPageResponse) in
                print("✅ Messages récupérés: \(response.data.messages.count)")
                return response.data.messages
            }
            .mapError { error in
                self.logDecodingError(error)
                return error
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Get Unread Count
    func getUnreadCount(token: String) -> AnyPublisher<Int, Error> {
        let endpoint = "/messages/unread-count"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: UnreadCountResponse) in
                print("✅ Messages non lus: \(response.data.unreadCount)")
                return response.data.unreadCount
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Mark as Read
    func markAsRead(messageId: String, token: String) -> AnyPublisher<Message?, Error> {
        let endpoint = "/messages/\(messageId)/read"
        
        return apiService.apiRequest(endpoint, method: "PUT", token: token)
            .tryMap { (response: MessageActionResponse) in
                print("✅ Message marqué comme lu: \(messageId)")
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Mark All as Read
    func markAllAsRead(token: String) -> AnyPublisher<Int, Error> {
        let endpoint = "/messages/read-all"
        
        return apiService.apiRequest(endpoint, method: "PUT", token: token)
            .tryMap { (response: MarkAllReadResponse) in
                print("✅ Tous les messages marqués comme lus: \(response.data.modifiedCount)")
                return response.data.modifiedCount
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Delete Message
    func deleteMessage(messageId: String, token: String) -> AnyPublisher<Bool, Error> {
        let endpoint = "/messages/\(messageId)"
        
        return apiService.apiRequest(endpoint, method: "DELETE", token: token)
            .tryMap { (response: DeleteMessageResponse) in
                print("✅ Message supprimé: \(messageId)")
                return response.data.deletedCount > 0
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Debug helper
    private func logDecodingError(_ error: Error) {
        if let decodingError = error as? DecodingError {
            print("📊 Decoding error details:")
            switch decodingError {
            case .keyNotFound(let key, let context):
                print("   🔑 Missing key: \(key.stringValue)")
                print("   📝 Context: \(context.debugDescription)")
                print("   🛣️ Path: \(context.codingPath.map { $0.stringValue })")
            case .typeMismatch(let type, let context):
                print("   🔄 Type mismatch: \(type)")
                print("   📝 Context: \(context.debugDescription)")
                print("   🛣️ Path: \(context.codingPath.map { $0.stringValue })")
            case .valueNotFound(let type, let context):
                print("   ❓ Missing value: \(type)")
                print("   📝 Context: \(context.debugDescription)")
            case .dataCorrupted(let context):
                print("   💥 Corrupted data")
                print("   📝 Context: \(context.debugDescription)")
            @unknown default:
                print("   ❓ Unknown error: \(decodingError)")
            }
        }
    }
}

// MARK: - Additional Response Types
struct MarkAllReadResponse: Codable {
    let statusCode: Int
    let message: String
    let data: ModifiedCount
}

struct ModifiedCount: Codable {
    let modifiedCount: Int
    
    enum CodingKeys: String, CodingKey {
        case modifiedCount = "modified_count"
    }
}
