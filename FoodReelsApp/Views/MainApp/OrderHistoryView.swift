//
//  OrderHistoryView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 7/12/2025.
//

//
//  OrderHistoryView.swift
//  FoodReelsApp
//

import SwiftUI

struct OrderHistoryView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var orderViewModel: OrderViewModel
    @State private var selectedFilter: OrderFilter = .all
    @State private var showingOrderDetails = false
    @State private var selectedOrder: Order?
    
    enum OrderFilter: String, CaseIterable {
        case all = "Toutes"
        case pending = "En attente"
        case accepted = "Acceptées"
        case preparing = "En préparation"
        case ready = "Prêtes"
        case completed = "Terminées"
        case cancelled = "Annulées"
        
        var statuses: [OrderStatus] {
            switch self {
            case .all:
                return OrderStatus.allCases
            case .pending:
                return [.pending, .pending_payment]
            case .accepted:
                return [.accepted]
            case .preparing:
                return [.preparing]
            case .ready:
                return [.ready]
            case .completed:
                return [.completed]
            case .cancelled:
                return [.cancelled]
            }
        }
    }
    
    init(authViewModel: AuthViewModel) {
        _orderViewModel = StateObject(wrappedValue: OrderViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Filter bar
                    filterBar
                    
                    if orderViewModel.isLoading {
                        loadingView
                    } else if filteredOrders.isEmpty {
                        emptyStateView
                    } else {
                        ordersList
                    }
                }
            }
            .navigationTitle("Historique des commandes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    refreshButton
                }
            }
            .onAppear {
                loadOrders()
            }
            .refreshable {
                loadOrders()
            }
            .sheet(item: $selectedOrder) { order in
                OrderDetailSheet(order: order, authViewModel: authViewModel)
            }
            .alert("Erreur", isPresented: .constant(orderViewModel.errorMessage != nil)) {
                Button("OK") {
                    orderViewModel.clearMessages()
                }
            } message: {
                if let error = orderViewModel.errorMessage {
                    Text(error)
                }
            }
        }
    }
    
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(OrderFilter.allCases, id: \.self) { filter in

                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Color(.systemBackground))
    }
    
    private var ordersList: some View {
        List {
            ForEach(filteredOrders) { order in
                OrderHistoryRow(order: order)
                    .onTapGesture {
                        selectedOrder = order
                    }
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
            }
        }
        .listStyle(.plain)
    }
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.2)
            Text("Chargement des commandes...")
                .foregroundColor(.secondary)
        }
        .frame(maxHeight: .infinity)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "tray.fill")
                .font(.system(size: 60))
                .foregroundColor(.gray.opacity(0.5))
            
            VStack(spacing: 8) {
                Text("Aucune commande")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(getEmptyMessage())
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
        }
        .frame(maxHeight: .infinity)
    }
    
    private var refreshButton: some View {
        Button(action: loadOrders) {
            Image(systemName: "arrow.clockwise")
                .foregroundColor(.blue)
        }
        .disabled(orderViewModel.isLoading)
    }
    
    private var filteredOrders: [Order] {
        if selectedFilter == .all {
            return orderViewModel.orders
        }
        
        return orderViewModel.orders.filter { order in
            selectedFilter.statuses.contains(order.status)
        }
    }
    
    private func countForFilter(_ filter: OrderFilter) -> Int {
        if filter == .all {
            return orderViewModel.orders.count
        }
        
        return orderViewModel.orders.filter { order in
            filter.statuses.contains(order.status)
        }.count
    }
    
    private func loadOrders() {
        orderViewModel.fetchUserOrders()
    }
    
    private func getEmptyMessage() -> String {
        switch selectedFilter {
        case .all:
            return "Vous n'avez pas encore passé de commande"
        case .pending:
            return "Aucune commande en attente"
        case .accepted:
            return "Aucune commande acceptée"
        case .preparing:
            return "Aucune commande en préparation"
        case .ready:
            return "Aucune commande prête"
        case .completed:
            return "Aucune commande terminée"
        case .cancelled:
            return "Aucune commande annulée"
        }
    }
}

// MARK: - OrderHistoryRow
struct OrderHistoryRow: View {
    let order: Order
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("#\(order.orderId)")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Text(order.formattedCreatedAt)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                statusBadge
            }
            
            Divider()
            
            // Dish info
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: "fork.knife")
                        .font(.caption)
                        .foregroundColor(.orange)
                    
                    Text(order.dishName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text("×\(order.quantity)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                if let restaurantName = order.restaurant?.username ?? order.restaurant?.fullName {
                    HStack {
                        Image(systemName: "storefront")
                            .font(.caption2)
                            .foregroundColor(.blue)
                        
                        Text(restaurantName)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                }
            }
            
            Divider()
            
            // Footer with total price
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let totalPrice = order.totalPrice {
                        Text("\(String(format: "%.2f", totalPrice)) TND")
                            .font(.headline)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                    }
                }
                
                Spacer()
                
                // Show tracking button for active orders
                if isActiveOrder {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.caption)
                        Text("Suivre")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.orange)
                    .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    private var statusBadge: some View {
        Text(order.status.displayName)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(statusColor)
            .foregroundColor(.white)
            .cornerRadius(6)
    }
    
    private var statusColor: Color {
        switch order.status {
        case .pending, .pending_payment:
            return .orange
        case .accepted:
            return .blue
        case .preparing:
            return .yellow
        case .ready:
            return .green
        case .completed:
            return .gray
        case .cancelled:
            return .red
        }
    }
    
    private var isActiveOrder: Bool {
        switch order.status {
        case .pending, .pending_payment, .accepted, .preparing, .ready:
            return true
        case .completed, .cancelled:
            return false
        }
    }
}

// MARK: - FilterChip

// MARK: - OrderDetailSheet
struct OrderDetailSheet: View {
    let order: Order
    let authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    @State private var showingCancelAlert = false
    @State private var showingCompleteAlert = false
    @StateObject private var orderViewModel: OrderViewModel
    
    init(order: Order, authViewModel: AuthViewModel) {
        self.order = order
        self.authViewModel = authViewModel
        _orderViewModel = StateObject(wrappedValue: OrderViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Header
                    orderHeader
                    
                    // Timeline
                    orderTimeline
                    
                    // Order details
                    orderDetails
                    
                    // Payment info
                    paymentSection
                    
                    // Actions if applicable
                    if canPerformActions {
                        actionButtons
                            .padding(.top)
                    }
                }
                .padding()
            }
            .navigationTitle("Détails de la commande")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
            .alert("Annuler la commande", isPresented: $showingCancelAlert) {
                Button("Annuler", role: .cancel) {}
                Button("Confirmer", role: .destructive) {
                    cancelOrder()
                }
            } message: {
                Text("Êtes-vous sûr de vouloir annuler cette commande ?")
            }
            .alert("Marquer comme récupérée", isPresented: $showingCompleteAlert) {
                Button("Annuler", role: .cancel) {}
                Button("Confirmer") {
                    completeOrder()
                }
            } message: {
                Text("Confirmez-vous avoir récupéré votre commande ?")
            }
        }
    }
    
    private var orderHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Commande #\(order.orderId)")
                        .font(.title3)
                        .fontWeight(.bold)
                    
                    Text("Passée le \(order.formattedCreatedAt)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                statusBadge
            }
            
            Divider()
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Plat commandé")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text(order.dishName)
                        .font(.headline)
                }
                
                Spacer()
                
                Text("×\(order.quantity)")
                    .font(.headline)
                    .foregroundColor(.orange)
            }
            
            if let restaurantName = order.restaurant?.username ?? order.restaurant?.fullName {
                HStack {
                    Image(systemName: "storefront")
                        .font(.caption)
                        .foregroundColor(.blue)
                    
                    Text(restaurantName)
                        .font(.subheadline)
                        .foregroundColor(.primary)
                }
                .padding(.top, 4)
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
    
    private var statusBadge: some View {
        Text(order.status.displayName)
            .font(.caption)
            .fontWeight(.semibold)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(statusColor.opacity(0.15))
            .foregroundColor(statusColor)
            .cornerRadius(8)
    }
    
    private var statusColor: Color {
        switch order.status {
        case .pending, .pending_payment: return .orange
        case .accepted: return .blue
        case .preparing: return .yellow
        case .ready: return .green
        case .completed: return .gray
        case .cancelled: return .red
        }
    }
    
    private var orderTimeline: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Suivi de la commande")
                .font(.headline)
            
            VStack(spacing: 0) {
                TimelineStep(
                    icon: "cart.fill",
                    title: "Commande créée",
                    date: order.createdAt,
                    isActive: true,
                    isCompleted: true
                )
                
                TimelineStep(
                    icon: "checkmark.circle.fill",
                    title: "Commande acceptée",
                    date: order.acceptedAt,
                    isActive: order.status != .pending && order.status != .pending_payment,
                    isCompleted: order.acceptedAt != nil
                )
                
                TimelineStep(
                    icon: "clock.fill",
                    title: "En préparation",
                    date: order.preparingAt,
                    isActive: order.status == .preparing || order.status == .ready || order.status == .completed,
                    isCompleted: order.preparingAt != nil
                )
                
                TimelineStep(
                    icon: "checkmark.circle.fill",
                    title: "Prête à être récupérée",
                    date: order.readyAt,
                    isActive: order.status == .ready || order.status == .completed,
                    isCompleted: order.readyAt != nil
                )
                
                TimelineStep(
                    icon: "person.fill",
                    title: "Récupérée par le client",
                    date: order.completedAt,
                    isActive: order.status == .completed,
                    isCompleted: order.completedAt != nil
                )
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
    
    private var orderDetails: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Détails de la commande")
                .font(.headline)
            
            VStack(spacing: 8) {
                HStack {
                    Text("Plat")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(order.dishName)
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                HStack {
                    Text("Quantité")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text("\(order.quantity)")
                        .font(.subheadline)
                        .fontWeight(.medium)
                }
                
                if let unitPrice = order.unitPrice {
                    HStack {
                        Text("Prix unitaire")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text("\(String(format: "%.2f", unitPrice)) TND")
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }
                
                Divider()
                    .padding(.vertical, 4)
                
                HStack {
                    Text("Total")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if let totalPrice = order.totalPrice {
                        Text("\(String(format: "%.2f", totalPrice)) TND")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
    
    private var paymentSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Informations de paiement")
                .font(.headline)
            
            VStack(spacing: 8) {
                if let paymentMethod = order.paymentMethod {
                    HStack {
                        Text("Méthode")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(paymentMethod.displayName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                    }
                }
                
                if let paymentStatus = order.paymentStatus {
                    HStack {
                        Text("Statut")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text(paymentStatus.displayName)
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundColor(paymentStatusColor)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
    }
    
    private var paymentStatusColor: Color {
        guard let status = order.paymentStatus else { return .gray }
        
        switch status {
        case .pending, .cash_on_delivery:
            return .orange
        case .paid:
            return .green
        case .failed, .cancelled:
            return .red
        case .refunded:
            return .blue
        }
    }
    
    private var actionButtons: some View {
        VStack(spacing: 12) {
            if order.status == .ready {
                Button(action: { showingCompleteAlert = true }) {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Marquer comme récupérée")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
            
            if canCancelOrder {
                Button(action: { showingCancelAlert = true }) {
                    HStack {
                        Image(systemName: "xmark.circle.fill")
                        Text("Annuler la commande")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
            
            if order.status == .accepted || order.status == .preparing || order.status == .ready {
                NavigationLink {
                    OrderTrackingView(order: order, authViewModel: authViewModel)
                } label: {
                    HStack {
                        Image(systemName: "location.fill")
                        Text("Suivre en temps réel")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.orange)
                    .foregroundColor(.white)
                    .cornerRadius(12)
                }
            }
        }
    }
    
    private var canPerformActions: Bool {
        canCancelOrder || order.status == .ready
    }
    
    private var canCancelOrder: Bool {
        order.status == .pending || order.status == .pending_payment || order.status == .accepted
    }
    
    private func cancelOrder() {
        orderViewModel.cancelOrder(orderId: order.orderId, reason: "Annulation par le client")
        dismiss()
    }
    
    private func completeOrder() {
        // Call the service to mark order as completed
        orderViewModel.markOrderAsCompleted(orderId: order.orderId)
        dismiss()
    }
    
    // MARK: - Helper method for markOrderAsCompleted
    private func markOrderAsCompleted(orderId: String) {
        // This is a simplified version - you need to add this method to OrderViewModel
        // See the extension below
    }
}

// MARK: - TimelineStep
struct TimelineStep: View {
    let icon: String
    let title: String
    let date: String?
    let isActive: Bool
    let isCompleted: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Timeline connector
            VStack(spacing: 0) {
                Circle()
                    .frame(width: 8, height: 8)
                    .foregroundColor(stepColor)
                    .padding(4)
                
                if !isCompleted {
                    Rectangle()
                        .frame(width: 2, height: 40)
                        .foregroundColor(.gray.opacity(0.3))
                }
            }
            
            // Step content
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.caption)
                        .foregroundColor(stepColor)
                    
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(isActive ? .semibold : .regular)
                        .foregroundColor(isActive ? .primary : .secondary)
                }
                
                if let dateString = date, let formattedDate = formatTimelineDate(dateString) {
                    Text(formattedDate)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            if isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            }
        }
    }
    
    private var stepColor: Color {
        if isCompleted {
            return .green
        } else if isActive {
            return .orange
        } else {
            return .gray
        }
    }
    
    private func formatTimelineDate(_ dateString: String) -> String? {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        
        if let date = dateFormatter.date(from: dateString) {
            let displayFormatter = DateFormatter()
            displayFormatter.dateFormat = "dd/MM HH:mm"
            return displayFormatter.string(from: date)
        }
        return nil
    }
}

// MARK: - OrderTrackingView (simplifié)


// MARK: - Preview
struct OrderHistoryView_Previews: PreviewProvider {
    static var previews: some View {
        OrderHistoryView(authViewModel: AuthViewModel())
            .environmentObject(AuthViewModel())
    }
}
