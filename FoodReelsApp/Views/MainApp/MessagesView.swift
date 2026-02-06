//
//  MessagesView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 22/11/2025.
//

import SwiftUI

struct MessagesView: View {
    @StateObject private var viewModel: MessageViewModel
    @State private var showRestaurantDashboard = false
    @State private var selectedMessage: Message? // ✅ AJOUT: État pour la navigation
    let authViewModel: AuthViewModel

    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
        _viewModel = StateObject(wrappedValue: MessageViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationView {
            ZStack { // ✅ CHANGEMENT: Remplace VStack par ZStack
                VStack(spacing: 0) {
                    // Category filter
                    categoryFilter
                    
                    // Messages list
                    messagesList
                }
                .navigationTitle("Messages")
                .navigationBarTitleDisplayMode(.large)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                    }
                    ToolbarItem(placement: .navigationBarTrailing) {
                        menuButton
                    }
                }
                .onAppear {
                    viewModel.fetchMessages()
                }
                .alert("Erreur", isPresented: .constant(viewModel.errorMessage != nil)) {
                    Button("OK") {
                        viewModel.clearError()
                    }
                } message: {
                    if let error = viewModel.errorMessage {
                        Text(error)
                    }
                }
                
                // ✅ AJOUT: NavigationLink caché pour MessageDetailView
                NavigationLink(
                    destination: Group {
                        if let message = selectedMessage {
                            MessageDetailView(
                                message: message,
                                authViewModel: authViewModel
                            )
                            .environmentObject(authViewModel)
                        }
                    },
                    isActive: Binding(
                        get: { selectedMessage != nil },
                        set: { if !$0 { selectedMessage = nil } }
                    ),
                    label: { EmptyView() }
                )
                .hidden()
            }
        }
    }
    
    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(viewModel.categories, id: \.self) { category in
                    CategoryButton1(
                        title: category,
                        isSelected: viewModel.selectedCategory == category,
                        badge: category == "Non lus" && viewModel.unreadCount > 0 ? "\(viewModel.unreadCount)" : nil
                    ) {
                        viewModel.selectCategory(category)
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(Color(.systemBackground))
    }
    
    private var messagesList: some View {
        Group {
            if viewModel.isLoading && viewModel.messages.isEmpty {
                ProgressView("Chargement des messages...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.filteredMessages.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.filteredMessages) { message in
                            MessageItemView(
                                message: message,
                                onTap: {
                                    if !message.isRead {
                                        viewModel.markAsRead(messageId: message.id)
                                    }
                                    // ✅ AJOUT: Sélectionner le message pour la navigation
                                    selectedMessage = message
                                },
                                onDelete: {
                                    viewModel.deleteMessage(messageId: message.id)
                                }
                            )
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "envelope.open")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("Aucun message")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.primary)
            
            Text(viewModel.selectedCategory == "Tous" ?
                 "Vous n'avez aucun message pour le moment." :
                 "Aucun message dans cette catégorie."
            )
            .font(.body)
            .foregroundColor(.secondary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var menuButton: some View {
        Menu {
            if viewModel.unreadCount > 0 {
                Button {
                    viewModel.markAllAsRead()
                } label: {
                    Label("Tout marquer comme lu", systemImage: "checkmark.circle")
                }
            }
            
            Button {
                viewModel.fetchMessages()
            } label: {
                Label("Actualiser", systemImage: "arrow.clockwise")
            }
        } label: {
            Image(systemName: "ellipsis.circle")
                .font(.title3)
        }
    }
}

struct MessageItemView: View {
    let message: Message
    let onTap: () -> Void
    let onDelete: () -> Void
    
    @State private var showDeleteAlert = false
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                // Icon
                Image(systemName: message.messageType.icon)
                    .foregroundColor(.white)
                    .frame(width: 44, height: 44)
                    .background(Color(hex: message.messageType.iconColor))
                    .cornerRadius(22)
                
                // Content
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(message.title)
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Text(message.timeAgo)
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(message.content)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    
                    if let metadata = message.metadata {
                        metadataView(metadata: metadata)
                    }
                }
                
                // Unread indicator
                if !message.isRead {
                    Circle()
                        .fill(Color.blue)
                        .frame(width: 8, height: 8)
                }
                
                // ✅ AJOUT: Flèche de navigation
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.leading, 4)
            }
            .padding(.vertical, 8)
        }
        .buttonStyle(PlainButtonStyle())
        .contextMenu {
            if !message.isRead {
                Button {
                    onTap()
                } label: {
                    Label("Marquer comme lu", systemImage: "checkmark.circle")
                }
            }
            
            // ✅ AJOUT: Option pour voir les détails
            Button {
                onTap()
            } label: {
                Label("Voir détails", systemImage: "doc.text.magnifyingglass")
            }
            
            Button(role: .destructive) {
                showDeleteAlert = true
            } label: {
                Label("Supprimer", systemImage: "trash")
            }
        }
        .alert("Supprimer le message", isPresented: $showDeleteAlert) {
            Button("Annuler", role: .cancel) { }
            Button("Supprimer", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("Êtes-vous sûr de vouloir supprimer ce message ?")
        }
    }
    
    @ViewBuilder
    private func metadataView(metadata: MessageMetadata) -> some View {
        HStack(spacing: 8) {
            if let dishName = metadata.dishName {
                HStack(spacing: 4) {
                    Image(systemName: "fork.knife")
                        .font(.caption2)
                    Text(dishName)
                        .font(.caption2)
                        .lineLimit(1)
                }
                .foregroundColor(.orange)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(4)
            }
            
            if let orderStatus = metadata.orderStatus {
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color(hex: OrderStatus(rawValue: orderStatus)?.color ?? "808080"))
                        .frame(width: 6, height: 6)
                    Text(OrderStatus(rawValue: orderStatus)?.displayName ?? orderStatus)
                        .font(.caption2)
                }
                .foregroundColor(.secondary)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(4)
            }
        }
    }
}

struct CategoryButton1: View {
    let title: String
    let isSelected: Bool
    let badge: String?
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                if let badge = badge, !badge.isEmpty {
                    Text(badge)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.red)
                        .clipShape(Capsule())
                }
            }
            .foregroundColor(isSelected ? .white : .primary)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isSelected ? Color.orange : Color.gray.opacity(0.2))
            .cornerRadius(16)
        }
    }
}

// Extension pour Color depuis hex
extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }
        
        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

// Preview
struct MessagesView_Previews: PreviewProvider {
    static var previews: some View {
        MessagesView(authViewModel: AuthViewModel())
    }
}
