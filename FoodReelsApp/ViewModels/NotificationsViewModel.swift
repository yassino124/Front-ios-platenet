import Foundation
import SwiftUI  // Ajouter cet import pour Color
import Combine

class NotificationsViewModel: ObservableObject {
    @Published var selectedCategory = "All"
    @Published var notifications: [NotificationItem] = []
    
    let categories = ["All", "Likes", "Comments", "AI Tips"]
    
    init() {
        loadNotifications()
    }
    
    private func loadNotifications() {
        notifications = [
            NotificationItem(
                icon: "heart.fill",
                iconColor: Color.red,  // Ajouter Color.
                title: "Sarah Chen liked your Reel",
                subtitle: "2m ago",
                hasAction: false
            ),
            NotificationItem(
                icon: "sparkles",
                iconColor: Color.orange,  // Ajouter Color.
                title: "AI Assistant: Your Reel is trending!",
                subtitle: "+2.4K views in the last hour • 15m ago",
                hasAction: true
            ),
            NotificationItem(
                icon: "message.fill",
                iconColor: Color.blue,  // Ajouter Color.
                title: "Mike Rodriguez commented",
                subtitle: "\"This looks amazing!\" • 1h ago",
                hasAction: true
            )
        ]
    }
    
    func selectCategory(_ category: String) {
        selectedCategory = category
        // Filtrer les notifications par catégorie
    }
}

struct NotificationItem: Identifiable {
    let id = UUID()
    let icon: String
    let iconColor: Color
    let title: String
    let subtitle: String
    let hasAction: Bool
}
