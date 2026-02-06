//
//  MessageDetailView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 7/12/2025.
//

//
//  MessageDetailView.swift
//  FoodReelsApp
//
//  Vue détaillée des messages avec boutons d'action - VERSION FINALE
//
import SwiftUI
import Combine

// MARK: - Message Detail View
struct MessageDetailView: View {
    let message: Message
    @StateObject private var viewModel: MessageDetailViewModel
    @EnvironmentObject var authViewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var showOrderTracking = false
    @State private var trackedOrder: Order?
    
    init(message: Message, authViewModel: AuthViewModel) {
        self.message = message
        _viewModel = StateObject(wrappedValue: MessageDetailViewModel(
            message: message,
            authViewModel: authViewModel
        ))
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                // Header avec icône selon le type
                messageHeader
                
                Divider()
                
                // Contenu principal
                VStack(alignment: .leading, spacing: 20) {
                    // Informations de la commande si disponible
                    if let orderId = message.metadata?.orderId {
                        orderInfoSection(orderId: orderId)
                    }
                    
                    // Contenu du message
                    messageContent
                    
                    // Métadonnées additionnelles
                    if message.metadata != nil {
                        metadataSection
                    }
                    
                    // Boutons d'action (Restaurant uniquement)
                    if shouldShowActionButtons {
                        actionButtonsSection
                    }
                    
                    // Informations temporelles
                    timeInfoSection
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        viewModel.deleteMessage()
                    } label: {
                        Label("Supprimer", systemImage: "trash")
                    }
                    
                    Button {
                        viewModel.shareMessage()
                    } label: {
                        Label("Partager", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .alert("Action requise", isPresented: $viewModel.showingActionAlert) {
            Button("Confirmer", role: viewModel.actionAlertRole) {
                viewModel.confirmAction()
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text(viewModel.actionAlertMessage)
        }
        .sheet(isPresented: $showOrderTracking) {
            if let order = trackedOrder {
                OrderTrackingView(order: order, authViewModel: authViewModel)
            }
        }
        .overlay {
            if viewModel.isLoading {
                LoadingOverlay()
            }
        }
        .onChange(of: viewModel.shouldNavigateToOrder) { shouldNavigate in
            if shouldNavigate, let order = viewModel.currentOrder {
                trackedOrder = order
                showOrderTracking = true
                viewModel.shouldNavigateToOrder = false
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("MessageDeleted"))) { notification in
            if let deletedId = notification.object as? String, deletedId == message.id {
                dismiss()
            }
        }
    }
    
    // MARK: - Header
    private var messageHeader: some View {
        HStack(spacing: 16) {
            // Icône selon le type de message
            ZStack {
                Circle()
                    .fill(headerColor.opacity(0.15))
                    .frame(width: 70, height: 70)
                
                Circle()
                    .fill(headerColor.opacity(0.1))
                    .frame(width: 60, height: 60)
                
                Image(systemName: headerIcon)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundColor(headerColor)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(message.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(2)
                
                if let senderName = getSenderName() {
                    HStack(spacing: 4) {
                        Image(systemName: "person.fill")
                            .font(.caption2)
                        Text(senderName)
                            .font(.subheadline)
                    }
                    .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // Badge de statut
            if let status = message.metadata?.orderStatus {
                StatusBadge(status: status)
            }
        }
        .padding()
        .background(
            LinearGradient(
                gradient: Gradient(colors: [
                    headerColor.opacity(0.05),
                    Color(.systemBackground)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
        )
    }
    
    // MARK: - Order Info Section
    private func orderInfoSection(orderId: String) -> some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Commande")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .textCase(.uppercase)
                    
                    Text("#\(orderId.prefix(8))")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.primary)
                }
                
                Spacer()
                
                Button {
                    viewModel.navigateToOrder(orderId)
                } label: {
                    HStack(spacing: 6) {
                        Text("Voir détails")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Image(systemName: "arrow.right.circle.fill")
                            .font(.subheadline)
                    }
                    .foregroundColor(.orange)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(10)
                }
            }
            
            Divider()
            
            // Informations du plat
            if let dishName = message.metadata?.dishName {
                HStack(spacing: 12) {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.title2)
                        .foregroundColor(.orange)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(dishName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        if let quantity = message.metadata?.quantity {
                            Text("Quantité: \(quantity)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    // Prix si disponible
                    if let price = message.metadata?.totalPrice {
                        Text("\(String(format: "%.2f", price)) TND")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Message Content
    private var messageContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Message")
                .font(.caption)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
            
            Text(message.content)
                .font(.body)
                .foregroundColor(.primary)
                .fixedSize(horizontal: false, vertical: true)
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.tertiarySystemBackground))
                .cornerRadius(12)
        }
    }
    
    // MARK: - Metadata Section
    private var metadataSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Temps de préparation estimé
            if let prepTime = message.metadata?.estimatedPreparationTime {
                MetadataRow(
                    icon: "clock.fill",
                    iconColor: .orange,
                    title: "Temps estimé",
                    value: "\(prepTime) minutes"
                )
            }
            
            // Instructions de récupération
            if let instructions = message.metadata?.pickupInstructions {
                MetadataRow(
                    icon: "info.circle.fill",
                    iconColor: .blue,
                    title: "Instructions",
                    value: instructions
                )
            }
            
            // Raison d'annulation
            if let reason = message.metadata?.cancellationReason {
                MetadataRow(
                    icon: "exclamationmark.triangle.fill",
                    iconColor: .red,
                    title: "Raison",
                    value: reason
                )
            }
            
            // Raison de rejet
            if let reason = message.metadata?.rejectionReason {
                MetadataRow(
                    icon: "exclamationmark.triangle.fill",
                    iconColor: .red,
                    title: "Raison du rejet",
                    value: reason
                )
            }
            
            // Info remboursement
            if let refundExpected = message.metadata?.refundExpected, refundExpected {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.shield.fill")
                        .foregroundColor(.green)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Remboursement en cours")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text("Votre paiement sera remboursé dans les 24 heures")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(12)
            }
        }
    }
    
    // MARK: - Action Buttons Section - ✅ CORRIGÉ
    private var actionButtonsSection: some View {
        VStack(spacing: 16) {
            HStack {
                Image(systemName: "hand.tap.fill")
                    .foregroundColor(.orange)
                Text("Actions requises")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                Spacer()
            }
            
            VStack(spacing: 12) {
                // ✅ LOGIQUE DYNAMIQUE SELON LE STATUT
                if let orderStatus = message.metadata?.orderStatus {
                    switch orderStatus {
                    case "pending_payment", "pending":
                        // 📦 Commande en attente → Approuver/Rejeter
                        ActionButton(
                            label: "✅ Approuver la commande",
                            icon: "checkmark.circle.fill",
                            color: .green,
                            isLoading: viewModel.isLoading,
                            onTap: { viewModel.handleAcceptAction() }
                        )
                        
                        ActionButton(
                            label: "❌ Rejeter la commande",
                            icon: "xmark.circle.fill",
                            color: .red,
                            isLoading: viewModel.isLoading,
                            onTap: { viewModel.handleRejectAction() }
                        )
                        
                    case "accepted", "preparing":
                        // 👨‍🍳 Commande en préparation → Marquer comme Prêt
                        ActionButton(
                            label: "🎉 Marquer comme Prêt",
                            icon: "checkmark.seal.fill",
                            color: .blue,
                            isLoading: viewModel.isLoading,
                            onTap: { viewModel.handleMarkReadyAction() }
                        )
                        
                        // ✅ Champ optionnel pour instructions
                        if viewModel.showPickupInstructionsField {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Instructions de récupération (optionnel)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                TextField("Ex: Récupérer au comptoir", text: $viewModel.pickupInstructions)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .padding(.horizontal, 4)
                            }
                        }
                        
                        // Bouton pour afficher/masquer le champ
                        Button {
                            withAnimation {
                                viewModel.showPickupInstructionsField.toggle()
                            }
                        } label: {
                            HStack {
                                Image(systemName: viewModel.showPickupInstructionsField ? "chevron.up" : "chevron.down")
                                Text(viewModel.showPickupInstructionsField ? "Masquer instructions" : "Ajouter instructions")
                                    .font(.caption)
                            }
                            .foregroundColor(.blue)
                        }
                        
                    case "ready":
                        // 🎒 Commande prête → Marquer comme Récupérée
                        ActionButton(
                            label: "✅ Confirmer Récupération",
                            icon: "bag.fill.badge.checkmark",
                            color: .purple,
                            isLoading: viewModel.isLoading,
                            onTap: { viewModel.handleMarkCompletedAction() }
                        )
                        
                    default:
                        // ✅ Fallback pour autres statuts
                        EmptyView()
                    }
                } else {
                    // ✅ Si pas de statut, afficher les boutons par défaut
                    ActionButton(
                        label: "✅ Approuver la commande",
                        icon: "checkmark.circle.fill",
                        color: .green,
                        isLoading: viewModel.isLoading,
                        onTap: { viewModel.handleAcceptAction() }
                    )
                    
                    ActionButton(
                        label: "❌ Rejeter la commande",
                        icon: "xmark.circle.fill",
                        color: .red,
                        isLoading: viewModel.isLoading,
                        onTap: { viewModel.handleRejectAction() }
                    )
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.orange.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.orange.opacity(0.2), lineWidth: 1)
                )
        )
    }
    
    // MARK: - Time Info Section
    private var timeInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
                .padding(.vertical, 8)
            
            HStack(spacing: 12) {
                Image(systemName: "clock")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Reçu \(message.timeAgo)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if message.isRead, let readAt = message.readAt {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.caption2)
                                .foregroundColor(.green)
                            Text("Lu")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Computed Properties
    private var shouldShowActionButtons: Bool {
        // Afficher les boutons uniquement pour les nouvelles commandes
        // et si l'utilisateur est un restaurant/chef
        guard message.messageType == .orderCreated else { return false }
        guard let userRole = authViewModel.currentUser?.role else { return false }
        return userRole == "restaurant" || userRole == "chef"
    }
    
    private var headerIcon: String {
        message.messageType.icon
    }
    
    private var headerColor: Color {
        Color(hex: message.messageType.iconColor)
    }
    
    private func getSenderName() -> String? {
        if let restaurantName = message.metadata?.restaurantName {
            return restaurantName
        }
        if let customerName = message.metadata?.customerName {
            return customerName
        }
        if let sender = message.sender {
            return sender.displayName
        }
        return nil
    }
}

// MARK: - Action Button Component
struct ActionButton: View {
    let label: String
    let icon: String
    let color: Color
    let isLoading: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                        .scaleEffect(0.9)
                } else {
                    Image(systemName: icon)
                        .font(.system(size: 16, weight: .semibold))
                    
                    Text(label)
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [color, color.opacity(0.8)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .foregroundColor(.white)
            .shadow(color: color.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .disabled(isLoading)
        .opacity(isLoading ? 0.7 : 1.0)
    }
}

// MARK: - Metadata Row Component
struct MetadataRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.15))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .foregroundColor(iconColor)
                    .font(.system(size: 16, weight: .semibold))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
            }
            
            Spacer()
        }
    }
}

// MARK: - Status Badge Component
struct StatusBadge: View {
    let status: String
    
    var body: some View {
        Text(displayStatus)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(statusColor.opacity(0.15))
            )
            .overlay(
                Capsule()
                    .stroke(statusColor, lineWidth: 1)
            )
            .foregroundColor(statusColor)
    }
    
    private var displayStatus: String {
        OrderStatus(rawValue: status)?.displayName ?? status
    }
    
    private var statusColor: Color {
        guard let orderStatus = OrderStatus(rawValue: status) else { return .gray }
        return Color(hex: orderStatus.color)
    }
}

// MARK: - Loading Overlay
struct LoadingOverlay: View {
    var body: some View {
        ZStack {
            Color.black.opacity(0.4)
                .ignoresSafeArea()
            
            VStack(spacing: 20) {
                ProgressView()
                    .scaleEffect(1.5)
                    .tint(.white)
                
                Text("Traitement en cours...")
                    .foregroundColor(.white)
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            .padding(40)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color(.systemGray6))
                    .shadow(radius: 20)
            )
        }
    }
}

// MARK: - View Model
class MessageDetailViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var showingActionAlert = false
    @Published var actionAlertMessage = ""
    @Published var actionAlertRole: ButtonRole?
    @Published var shouldNavigateToOrder = false
    @Published var currentOrder: Order?
    
    private var pendingActionType: String?
    private let message: Message
    private let authViewModel: AuthViewModel
    private let orderService = OrderService.shared
    private let messageService = MessageService.shared
    private var cancellables = Set<AnyCancellable>()
    @Published var showPickupInstructionsField = false
    @Published var pickupInstructions = ""
    @Published var estimatedReadyTime: Int = 5 // minutes par défaut
    
    init(message: Message, authViewModel: AuthViewModel) {
        self.message = message
        self.authViewModel = authViewModel
    }
    
    func handleAcceptAction() {
        pendingActionType = "accept"
        actionAlertMessage = "Voulez-vous approuver cette commande? Le client sera notifié immédiatement."
        actionAlertRole = nil
        showingActionAlert = true
    }
    
    func handleRejectAction() {
        pendingActionType = "reject"
        actionAlertMessage = "Voulez-vous rejeter cette commande? Le client sera remboursé automatiquement."
        actionAlertRole = .destructive
        showingActionAlert = true
    }
    // ✅ NOUVELLE MÉTHODE - Handle Mark Ready
    func handleMarkReadyAction() {
        pendingActionType = "mark_ready"
        actionAlertMessage = "Marquer cette commande comme prête?\n\n" +
                            "Le client sera notifié immédiatement qu'il peut venir récupérer sa commande."
        actionAlertRole = nil
        showingActionAlert = true
    }
    
    // ✅ NOUVELLE MÉTHODE - Handle Mark Completed
    func handleMarkCompletedAction() {
        pendingActionType = "mark_completed"
        actionAlertMessage = "Confirmer que le client a récupéré sa commande?\n\n" +
                            "Cette action terminera définitivement la commande."
        actionAlertRole = nil
        showingActionAlert = true
    }
    func confirmAction() {
        guard let actionType = pendingActionType,
              let orderId = message.metadata?.orderId,
              let token = authViewModel.getToken() else { return }
        
        isLoading = true
        
        switch actionType {
        case "accept":
            acceptOrder(orderId: orderId, token: token)
            
        case "reject":
            rejectOrder(orderId: orderId, token: token)
            
        case "mark_ready": // ✅ NOUVEAU
            markOrderAsReady(orderId: orderId, token: token)
            
        case "mark_completed": // ✅ NOUVEAU
            markOrderAsCompleted(orderId: orderId, token: token)
            
        default:
            isLoading = false
        }
    }
    // ✅ NOUVELLE MÉTHODE - Mark Order as Ready
    private func markOrderAsReady(orderId: String, token: String) {
        let instructions = pickupInstructions.isEmpty ? nil : pickupInstructions
        
        orderService.markOrderAsReady(
            orderId: orderId,
            pickupInstructions: instructions,
            estimatedReadyTime: estimatedReadyTime,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            if case .failure(let error) = completion {
                print("❌ Erreur marquage prêt: \(error)")
                self?.actionAlertMessage = "Erreur lors du marquage"
                self?.showingActionAlert = true
            }
        } receiveValue: { [weak self] order in
            print("🎉 Commande marquée comme prête: \(order.orderId)")
            
            // Notification de succès
            NotificationCenter.default.post(
                name: NSNotification.Name("OrderMarkedReady"),
                object: order.orderId
            )
            
            self?.markMessageAsHandled()
            
            // Afficher un message de confirmation
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self?.actionAlertMessage = "✅ Commande prête!\n\nLe client a été notifié."
                self?.actionAlertRole = nil
                self?.showingActionAlert = true
            }
        }
        .store(in: &cancellables)
    }
    
    // ✅ NOUVELLE MÉTHODE - Mark Order as Completed
    private func markOrderAsCompleted(orderId: String, token: String) {
        orderService.markOrderAsCompleted(orderId: orderId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    print("❌ Erreur marquage complété: \(error)")
                }
            } receiveValue: { [weak self] order in
                print("✅ Commande complétée: \(order.orderId)")
                
                NotificationCenter.default.post(
                    name: NSNotification.Name("OrderCompleted"),
                    object: order.orderId
                )
                
                self?.markMessageAsHandled()
            }
            .store(in: &cancellables)
    }

    
    private func acceptOrder(orderId: String, token: String) {
        orderService.acceptOrder(
            orderId: orderId,
            estimatedPreparationTime: 20,
            acceptanceNotes: nil,
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            if case .failure(let error) = completion {
                print("❌ Erreur acceptation: \(error)")
            }
        } receiveValue: { [weak self] order in
            print("✅ Commande acceptée: \(order.orderId)")
            
            // Notifier le succès
            NotificationCenter.default.post(
                name: NSNotification.Name("OrderActionCompleted"),
                object: order.orderId
            )
            
            // Marquer le message comme traité
            self?.markMessageAsHandled()
        }
        .store(in: &cancellables)
    }
    
    private func rejectOrder(orderId: String, token: String) {
        orderService.rejectOrder(
            orderId: orderId,
            reason: "Rejeté via notification",
            token: token
        )
        .receive(on: DispatchQueue.main)
        .sink { [weak self] completion in
            self?.isLoading = false
            
            if case .failure(let error) = completion {
                print("❌ Erreur rejet: \(error)")
            }
        } receiveValue: { [weak self] order in
            print("❌ Commande rejetée: \(order.orderId)")
            
            NotificationCenter.default.post(
                name: NSNotification.Name("OrderActionCompleted"),
                object: order.orderId
            )
            
            self?.markMessageAsHandled()
        }
        .store(in: &cancellables)
    }
    
    private func markMessageAsHandled() {
        guard let token = authViewModel.getToken() else { return }
        
        messageService.markAsRead(messageId: message.id, token: token)
            .sink { _ in } receiveValue: { _ in }
            .store(in: &cancellables)
    }
    
    func deleteMessage() {
        guard let token = authViewModel.getToken() else { return }
        
        messageService.deleteMessage(messageId: message.id, token: token)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("❌ Erreur suppression: \(error)")
                }
            } receiveValue: { success in
                if success {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("MessageDeleted"),
                        object: self.message.id
                    )
                }
            }
            .store(in: &cancellables)
    }
    
    func shareMessage() {
        let activityVC = UIActivityViewController(
            activityItems: [message.content],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootVC = window.rootViewController {
            rootVC.present(activityVC, animated: true)
        }
    }
    
    func navigateToOrder(_ orderId: String) {
        guard let token = authViewModel.getToken() else { return }
        
        isLoading = true
        
        orderService.getOrderById(orderId: orderId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    print("❌ Erreur chargement commande: \(error)")
                }
            } receiveValue: { [weak self] order in
                self?.currentOrder = order
                self?.shouldNavigateToOrder = true
            }
            .store(in: &cancellables)
    }
}
