//
//  MessageViewModel.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 22/11/2025.
//

import Foundation
import Combine

class MessageViewModel: ObservableObject {
    @Published var messages: [Message] = []
    @Published var unreadCount: Int = 0
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedCategory: String = "Tous"
    
    let categories = ["Tous", "Non lus", "Commandes", "Messages", "Système"]
    
    private let messageService = MessageService.shared
     let authViewModel: AuthViewModel
    private var cancellables = Set<AnyCancellable>()
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
    }
    
    // MARK: - Fetch Messages
    func fetchMessages(page: Int = 1, limit: Int = 20) {
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        
        messageService.getMessages(token: token, page: page, limit: limit)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] messages in
                if page == 1 {
                    self?.messages = messages.sorted { $0.createdAt > $1.createdAt }
                } else {
                    self?.messages.append(contentsOf: messages)
                }
                self?.fetchUnreadCount()
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Fetch Unread Count
    func fetchUnreadCount() {
        guard let token = authViewModel.getToken() else {
            return
        }
        
        messageService.getUnreadCount(token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                // Handle error silently for unread count
            } receiveValue: { [weak self] count in
                self?.unreadCount = count
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Mark as Read
    func markAsRead(messageId: String) {
        guard let token = authViewModel.getToken() else {
            return
        }
        
        // Mettre à jour localement d'abord
        if let index = messages.firstIndex(where: { $0.id == messageId }) {
            var updatedMessage = messages[index]
            updatedMessage.isRead = true
            messages[index] = updatedMessage
            
            // Mettre à jour le compteur non lu
            if unreadCount > 0 {
                unreadCount -= 1
            }
        }
        
        messageService.markAsRead(messageId: messageId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("Error marking message as read: \(error)")
                }
            } receiveValue: { _ in
                // Déjà mis à jour localement
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Mark All as Read
    func markAllAsRead() {
        guard let token = authViewModel.getToken() else {
            return
        }
        
        // Mettre à jour localement d'abord
        for i in 0..<messages.count {
            var message = messages[i]
            message.isRead = true
            messages[i] = message
        }
        unreadCount = 0
        
        messageService.markAllAsRead(token: token)
            .receive(on: DispatchQueue.main)
            .sink { completion in
                // Handle error silently
            } receiveValue: { _ in
                // Déjà mis à jour localement
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Delete Message
    func deleteMessage(messageId: String) {
        guard let token = authViewModel.getToken() else {
            return
        }
        
        // Sauvegarder l'index pour rollback si nécessaire
        guard let index = messages.firstIndex(where: { $0.id == messageId }) else { return }
        let deletedMessage = messages[index]
        
        // Supprimer localement d'abord
        messages.remove(at: index)
        
        // Mettre à jour le compteur non lu si nécessaire
        if !deletedMessage.isRead && unreadCount > 0 {
            unreadCount -= 1
        }
        
        messageService.deleteMessage(messageId: messageId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    print("Failed to delete message: \(error)")
                    // Rollback en cas d'erreur
                    self?.messages.insert(deletedMessage, at: index)
                    if !deletedMessage.isRead {
                        self?.unreadCount += 1
                    }
                    self?.errorMessage = "Échec de la suppression du message"
                }
            } receiveValue: { _ in
                // Suppression réussie
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Filtered Messages
    var filteredMessages: [Message] {
        switch selectedCategory {
        case "Tous":
            return messages
        case "Non lus":
            return messages.filter { !$0.isRead }
        case "Commandes":
            return messages.filter { message in
                message.messageType == .orderCreated ||
                message.messageType == .orderStatusUpdated ||
                message.messageType == .orderCancelled ||
                message.messageType == .orderCompleted
            }
        case "Messages":
            return messages.filter { message in
                message.messageType == .customerMessage ||
                message.messageType == .restaurantMessage
            }
        case "Système":
            return messages.filter { $0.messageType == .systemNotification }
        default:
            return messages
        }
    }
    
    // MARK: - Select Category
    func selectCategory(_ category: String) {
        selectedCategory = category
    }
    
    // MARK: - Helper Methods
    private func parseErrorMessage(_ error: Error) -> String {
        if let apiError = error as? APIError {
            return apiError.errorDescription ?? "Unknown error"
        }
        return error.localizedDescription
    }
    
    func clearError() {
        errorMessage = nil
    }
    
}
