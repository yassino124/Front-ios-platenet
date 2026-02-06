//
//  OrderTrackingView.swift
//  FoodReelsApp
//
//  Vue de tracking en temps réel comme Glovo/Uber Eats
//

import SwiftUI

struct OrderTrackingView: View {
    let order: Order
    @StateObject private var trackingViewModel: OrderTrackingViewModel
    @Environment(\.dismiss) private var dismiss
    
    // États pour l'UI
    @State private var selectedSegment = 0
    @State private var showCancelAlert = false
    @State private var showContactSheet = false
    
    init(order: Order, authViewModel: AuthViewModel) {
        self.order = order
        _trackingViewModel = StateObject(
            wrappedValue: OrderTrackingViewModel(
                order: order,
                authViewModel: authViewModel
            )
        )
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Fond dégradé
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(.systemBackground),
                        statusColor.opacity(0.1)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // En-tête animé avec statut
                        statusHeaderCard
                        
                        // Carte de progression
                        progressCard
                        
                        // Détails de la commande
                        orderDetailsCard
                        
                        // Informations restaurant
                        restaurantCard
                        
                        // Historique et Timeline
                        Picker("", selection: $selectedSegment) {
                            Text("Timeline").tag(0)
                            Text("Détails").tag(1)
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal)
                        
                        if selectedSegment == 0 {
                            timelineCard
                        } else {
                            orderHistoryCard
                        }
                        
                        // Actions disponibles
                        actionButtons
                    }
                    .padding()
                }
            }
            .navigationTitle("Commande #\(order.orderId.prefix(8))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Retour")
                        }
                        .foregroundColor(.orange)
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    connectionIndicator
                }
            }
            .alert("Annuler la commande", isPresented: $showCancelAlert) {
                Button("Non", role: .cancel) { }
                Button("Oui, annuler", role: .destructive) {
                    trackingViewModel.cancelOrder()
                }
            } message: {
                Text("Êtes-vous sûr de vouloir annuler cette commande ? Cette action est irréversible.")
            }
            .sheet(isPresented: $showContactSheet) {
                contactRestaurantSheet
            }
            .onAppear {
                trackingViewModel.startTracking()
            }
            .onDisappear {
                trackingViewModel.stopTracking()
            }
        }
    }
    
    // MARK: - Status Header Card
    private var statusHeaderCard: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(
                    LinearGradient(
                        gradient: Gradient(colors: [
                            statusColor.opacity(0.8),
                            statusColor
                        ]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: statusColor.opacity(0.5), radius: 10, x: 0, y: 5)
            
            VStack(spacing: 16) {
                // Icône animée
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: 80, height: 80)
                    
                    if trackingViewModel.isConnected {
                        Circle()
                            .stroke(Color.white, lineWidth: 3)
                            .frame(width: 90, height: 90)
                            .scaleEffect(trackingViewModel.pulseAnimation ? 1.15 : 1.0)
                            .opacity(trackingViewModel.pulseAnimation ? 0 : 1)
                            .animation(
                                .easeOut(duration: 1.5).repeatForever(autoreverses: false),
                                value: trackingViewModel.pulseAnimation
                            )
                    }
                    
                    Image(systemName: statusIcon)
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.white)
                }
                
                // Statut principal
                Text(trackingViewModel.currentOrder.status.displayName)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                // Message descriptif
                Text(statusMessage)
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                // Badge temps estimé
                if let estimatedTime = trackingViewModel.estimatedTime {
                    HStack(spacing: 8) {
                        Image(systemName: "clock.fill")
                        Text("Prêt dans ~\(estimatedTime) min")
                            .fontWeight(.semibold)
                    }
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(20)
                }
            }
            .padding(.vertical, 24)
        }
        .frame(height: 220)
    }
    
    // MARK: - Progress Card
    private var progressCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Progression")
                .font(.headline)
                .foregroundColor(.primary)
            
            // Barre de progression
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                        .frame(height: 8)
                    
                    // Progress
                    RoundedRectangle(cornerRadius: 8)
                        .fill(statusColor)
                        .frame(width: geometry.size.width * progressPercentage, height: 8)
                        .animation(.spring(response: 0.5), value: progressPercentage)
                }
            }
            .frame(height: 8)
            
            // Étapes
            HStack {
                ForEach(progressSteps, id: \.0) { step, icon in
                    VStack(spacing: 4) {
                        Image(systemName: icon)
                            .font(.caption)
                            .foregroundColor(isStepCompleted(step) ? statusColor : .gray)
                        Text(step)
                            .font(.caption2)
                            .foregroundColor(isStepCompleted(step) ? .primary : .secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Order Details Card
    private var orderDetailsCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "cart.fill")
                    .foregroundColor(.orange)
                Text("Détails de la commande")
                    .font(.headline)
                Spacer()
                Text("#\(order.orderId.prefix(8))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Divider()
            
            // Plat commandé
            HStack(spacing: 12) {
                if let thumbnailUrl = order.reel?.thumbnailUrl,
                   let url = URL(string: thumbnailUrl) {
                    AsyncImage(url: url) { image in
                        image
                            .resizable()
                            .scaledToFill()
                    } placeholder: {
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                    }
                    .frame(width: 70, height: 70)
                    .cornerRadius(12)
                } else {
                    Rectangle()
                        .fill(LinearGradient(
                            gradient: Gradient(colors: [.orange, .red]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 70, height: 70)
                        .cornerRadius(12)
                        .overlay(
                            Image(systemName: "fork.knife")
                                .foregroundColor(.white)
                        )
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(order.dishName)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    
                    HStack {
                        Text("Quantité:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text("\(order.quantity)")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    
                    if let totalPrice = order.totalPrice {
                        Text("\(String(format: "%.2f", totalPrice)) DT")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                    }
                }
                
                Spacer()
            }
            
            // Instructions spéciales
            if let notes = order.customerNotes, !notes.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "note.text")
                            .foregroundColor(.blue)
                            .font(.caption)
                        Text("Instructions spéciales")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(notes)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                        .padding(10)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Restaurant Card
    private var restaurantCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "building.2.fill")
                    .foregroundColor(.purple)
                Text("Restaurant")
                    .font(.headline)
            }
            
            Divider()
            
            if let restaurant = order.restaurant {
                HStack(spacing: 12) {
                    // Photo du restaurant
                    if let profilePic = restaurant.profilePicture,
                       let url = URL(string: profilePic) {
                        AsyncImage(url: url) { image in
                            image
                                .resizable()
                                .scaledToFill()
                        } placeholder: {
                            Circle()
                                .fill(Color.purple.opacity(0.3))
                        }
                        .frame(width: 50, height: 50)
                        .clipShape(Circle())
                    } else {
                        Circle()
                            .fill(LinearGradient(
                                gradient: Gradient(colors: [.purple, .pink]),
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ))
                            .frame(width: 50, height: 50)
                            .overlay(
                                Image(systemName: "fork.knife")
                                    .foregroundColor(.white)
                            )
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(restaurant.fullName ?? restaurant.username ?? "Restaurant")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                                .font(.caption)
                            Text("4.8")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text("• Tunisian")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    // Bouton contact
                    Button(action: { showContactSheet = true }) {
                        Image(systemName: "phone.fill")
                            .foregroundColor(.white)
                            .padding(12)
                            .background(Color.green)
                            .clipShape(Circle())
                    }
                }
            }
            
            // Instructions de récupération
            if let instructions = trackingViewModel.currentOrder.pickupInstructions ?? order.pickupInstructions,
               !instructions.isEmpty {
                Divider()
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundColor(.orange)
                            .font(.caption)
                        Text("Instructions de récupération")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.secondary)
                    }
                    
                    Text(instructions)
                        .font(.subheadline)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Timeline Card
    private var timelineCard: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(OrderStatus.allCases.filter { $0 != .cancelled }.enumerated()), id: \.element) { index, status in
                TimelineStepView(
                    status: status,
                    currentStatus: trackingViewModel.currentOrder.status,
                    isLast: index == OrderStatus.allCases.filter { $0 != .cancelled }.count - 1,
                    timestamp: getTimestamp(for: status)
                )
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Order History Card
    private var orderHistoryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            if trackingViewModel.statusHistory.isEmpty {
                HStack {
                    Spacer()
                    VStack(spacing: 8) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text("Aucun historique")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 30)
                    Spacer()
                }
            } else {
                ForEach(trackingViewModel.statusHistory.reversed()) { event in
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title3)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(event.description)
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            Text(event.timestamp, style: .relative)
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Spacer()
                    }
                    .padding()
                    .background(Color(.tertiarySystemBackground))
                    .cornerRadius(12)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Bouton principal selon le statut
            if trackingViewModel.currentOrder.status == .ready {
                Button(action: {
                    trackingViewModel.markAsCompleted()
                }) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("J'ai récupéré ma commande")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(
                        LinearGradient(
                            gradient: Gradient(colors: [.green, Color.green.opacity(0.8)]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(12)
                    .shadow(color: .green.opacity(0.3), radius: 8, x: 0, y: 4)
                }
            }
            
            // Bouton annuler
            if trackingViewModel.currentOrder.status == .pending ||
               trackingViewModel.currentOrder.status == .pending_payment ||
               trackingViewModel.currentOrder.status == .accepted {
                Button(action: {
                    showCancelAlert = true
                }) {
                    HStack {
                        Image(systemName: "xmark.circle.fill")
                        Text("Annuler la commande")
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.red.opacity(0.3), lineWidth: 1)
                    )
                }
            }
            
            // Bouton aide
            Button(action: {
                // Ouvrir l'aide/support
            }) {
                HStack {
                    Image(systemName: "questionmark.circle")
                    Text("Besoin d'aide ?")
                }
                .font(.subheadline)
                .foregroundColor(.blue)
            }
            .padding(.top, 8)
        }
    }
    
    // MARK: - Connection Indicator
    private var connectionIndicator: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(trackingViewModel.isConnected ? Color.green : Color.red)
                .frame(width: 8, height: 8)
            
            Text(trackingViewModel.isConnected ? "En ligne" : "Hors ligne")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(.tertiarySystemBackground))
        .cornerRadius(12)
    }
    
    // MARK: - Contact Sheet
    private var contactRestaurantSheet: some View {
        NavigationStack {
            VStack(spacing: 24) {
                if let restaurant = order.restaurant {
                    // Photo
                    Circle()
                        .fill(LinearGradient(
                            gradient: Gradient(colors: [.purple, .pink]),
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "fork.knife")
                                .foregroundColor(.white)
                                .font(.title)
                        )
                    
                    Text(restaurant.fullName ?? restaurant.username ?? "Restaurant")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    if let phone = restaurant.phoneNumber {
                        Button(action: {
                            if let url = URL(string: "tel://\(phone)") {
                                UIApplication.shared.open(url)
                            }
                        }) {
                            HStack {
                                Image(systemName: "phone.fill")
                                Text(phone)
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.green)
                            .cornerRadius(12)
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .padding()
            .navigationTitle("Contacter le restaurant")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") {
                        showContactSheet = false
                    }
                }
            }
        }
        .presentationDetents([.height(300)])
    }
    
    // MARK: - Helpers
    private var statusColor: Color {
        switch trackingViewModel.currentOrder.status {
        case .pending: return .orange
        case .pending_payment: return .yellow
        case .accepted: return .blue
        case .preparing: return .purple
        case .ready: return .green
        case .completed: return .gray
        case .cancelled: return .red
        }
    }
    
    private var statusIcon: String {
        switch trackingViewModel.currentOrder.status {
        case .pending: return "clock.fill"
        case .pending_payment: return "creditcard.fill"
        case .accepted: return "checkmark.seal.fill"
        case .preparing: return "flame.fill"
        case .ready: return "bell.badge.fill"
        case .completed: return "checkmark.circle.fill"
        case .cancelled: return "xmark.circle.fill"
        }
    }
    
    private var statusMessage: String {
        switch trackingViewModel.currentOrder.status {
        case .pending: return "Nous attendons la confirmation du restaurant"
        case .pending_payment: return "En attente de confirmation du paiement"
        case .accepted: return "Le restaurant prépare votre commande"
        case .preparing: return "Votre plat est en cours de préparation"
        case .ready: return "🎉 Votre commande est prête ! Allez la récupérer"
        case .completed: return "Merci ! Bon appétit 🍽️"
        case .cancelled: return "Cette commande a été annulée"
        }
    }
    
    private var progressPercentage: CGFloat {
        switch trackingViewModel.currentOrder.status {
        case .pending: return 0.1
        case .pending_payment: return 0.2
        case .accepted: return 0.4
        case .preparing: return 0.7
        case .ready: return 0.9
        case .completed: return 1.0
        case .cancelled: return 0.0
        }
    }
    
    private var progressSteps: [(String, String)] {
        [
            ("Commande", "cart"),
            ("Paiement", "creditcard"),
            ("Confirmé", "checkmark"),
            ("Préparation", "flame"),
            ("Prêt", "bell.fill")
        ]
    }
    
    private func isStepCompleted(_ step: String) -> Bool {
        let currentIndex = progressSteps.firstIndex { $0.0 == step } ?? 0
        let orderIndex: Int
        
        switch trackingViewModel.currentOrder.status {
        case .pending: orderIndex = 0
        case .pending_payment: orderIndex = 1
        case .accepted: orderIndex = 2
        case .preparing: orderIndex = 3
        case .ready, .completed: orderIndex = 4
        case .cancelled: orderIndex = -1
        }
        
        return currentIndex <= orderIndex
    }
    
    private func getTimestamp(for status: OrderStatus) -> Date? {
        // Implémenter selon votre modèle Order
        return nil
    }
}

// MARK: - Timeline Step View
struct TimelineStepView: View {
    let status: OrderStatus
    let currentStatus: OrderStatus
    let isLast: Bool
    let timestamp: Date?
    
    private var isPast: Bool {
        let statuses: [OrderStatus] = [.pending, .pending_payment, .accepted, .preparing, .ready, .completed]
        guard let currentIndex = statuses.firstIndex(of: currentStatus),
              let stepIndex = statuses.firstIndex(of: status) else {
            return false
        }
        return stepIndex <= currentIndex
    }
    
    private var isCurrent: Bool {
        status == currentStatus
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Indicator avec ligne de connexion
            VStack(spacing: 0) {
                ZStack {
                    Circle()
                        .fill(isPast ? statusColor : Color.gray.opacity(0.3))
                        .frame(width: 32, height: 32)
                    
                    if isCurrent {
                        Circle()
                            .stroke(statusColor, lineWidth: 3)
                            .frame(width: 42, height: 42)
                    }
                    
                    if isPast {
                        Image(systemName: "checkmark")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                    }
                }
                
                if !isLast {
                    Rectangle()
                        .fill(isPast ? statusColor.opacity(0.5) : Color.gray.opacity(0.2))
                        .frame(width: 2, height: 40)
                }
            }
            
            // Content
            VStack(alignment: .leading, spacing: 4) {
                Text(status.displayName)
                    .font(.subheadline)
                    .fontWeight(isCurrent ? .bold : .regular)
                    .foregroundColor(isPast ? .primary : .secondary)
                
                if let timestamp = timestamp {
                    Text(timestamp, style: .time)
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if isCurrent {
                    Text("En cours...")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .italic()
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
    
    private var statusColor: Color {
        switch status {
        case .pending: return .orange
        case .pending_payment: return .yellow
        case .accepted: return .blue
        case .preparing: return .purple
        case .ready: return .green
        case .completed: return .gray
        case .cancelled: return .red
        }
    }
}
