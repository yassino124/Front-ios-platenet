// AllOrdersView.swift
import SwiftUI

struct AllOrdersView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var orderViewModel: OrderViewModel
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
        _orderViewModel = StateObject(wrappedValue: OrderViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        OrderHistoryView(authViewModel: authViewModel)
    }
    
    private var ordersListView: some View {
        List {
            ForEach(orderViewModel.orders) { order in
                NavigationLink {
                    OrderTrackingView(order: order, authViewModel: authViewModel)
                } label: {
                    OrderRow(order: order)
                }
            }
        }
        .listStyle(.plain)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "cart")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("Aucune commande")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Vous n'avez pas encore passé de commande")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGroupedBackground))
    }
}

// MARK: - OrderRow avec OrderHistory
struct OrderRow: View {
    let order: Order
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header avec numéro de commande et date
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("#\(order.orderId.prefix(8))")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text(formatDate(order.createdAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Badge de statut
                statusBadge(order.status.rawValue)
            }
            
            Divider()
                .padding(.vertical, 4)
            
            // Plat principal (basé sur le nom du plat dans la commande)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "fork.knife")
                        .font(.caption2)
                        .foregroundColor(.orange)
                    
                    // CORRECTION: Utiliser directement la propriété si elle existe, sinon "Commande"
                    Text(getDishName(from: order))
                        .font(.caption)
                        .fontWeight(.medium)
                        .lineLimit(1)
                    
                    Spacer()
                }
            }
            
            Divider()
                .padding(.vertical, 4)
            
            // Footer avec prix et restaurant
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    // CORRECTION: Déballer le prix optionnel
                    Text("\(String(format: "%.2f", order.totalPrice ?? 0.0)) TND")
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                    
                    // CORRECTION: Vérifier si la propriété existe

                }
                
                Spacer()
                
                // Icône de navigation
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
        .listRowBackground(Color.clear)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    // Helper pour récupérer le nom du plat
    private func getDishName(from order: Order) -> String {
        // Vérifier d'abord les propriétés courantes
        // Si order.dishName est un String (pas un Optional), on l'utilise directement
        // ou bien order.name s'il existe
        
        // Si vous n'avez aucune de ces propriétés, retournez un texte par défaut
        return "Commande #\(order.orderId.prefix(4))"
    }
    
    private func formatDate(_ dateString: String) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        if let date = dateFormatter.date(from: dateString) {
            dateFormatter.dateFormat = "dd/MM/yy à HH:mm"
            return dateFormatter.string(from: date)
        }
        return ""
    }
    
    private func statusBadge(_ status: String) -> some View {
        let (text, color) = getStatusInfo(status)
        
        return Text(text)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(color.opacity(0.1))
            .foregroundColor(color)
            .cornerRadius(6)
    }
    
    private func getStatusInfo(_ status: String) -> (String, Color) {
        switch status.lowercased() {
        case "pending", "pending_payment":
            return ("En attente", .orange)
        case "accepted":
            return ("Acceptée", .green)
        case "preparing":
            return ("En préparation", .blue)
        case "ready":
            return ("Prête", .green)
        case "completed":
            return ("Terminée", .gray)
        case "cancelled":
            return ("Annulée", .red)
        case "rejected":
            return ("Rejetée", .red)
        default:
            return (status, .gray)
        }
    }
}

// MARK: - Ajoutez ce code à votre ProfileView.swift
/*
// Dans ProfileView.swift, ajoutez cette fonction pour vérifier la structure de Order:
private func checkOrderStructure() {
    if let sampleOrder = orderViewModel.orders.first {
        print("=== Structure de Order ===")
        print("ID: \(sampleOrder.id)")
        print("Order ID: \(sampleOrder.orderId)")
        print("Status: \(sampleOrder.status)")
        print("Total Price: \(sampleOrder.totalPrice ?? 0.0)")
        print("Created At: \(sampleOrder.createdAt)")
        
        // Essayer de voir toutes les propriétés disponibles
        let mirror = Mirror(reflecting: sampleOrder)
        print("\n=== Toutes les propriétés de Order ===")
        for child in mirror.children {
            print("\(child.label ?? "unknown"): \(child.value)")
        }
    }
}

// Appelez cette fonction dans onAppear ou à un moment approprié
.onAppear {
    loadAllData()
    checkOrderStructure() // Pour déboguer
}
*/

// MARK: - Version simplifiée pour ProfileView
/*
// Ajoutez cette struct dans ProfileView.swift (à l'intérieur de la struct ProfileView)
private struct OrderHistoryCard: View {
    let order: Order
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("#\(order.orderId.prefix(6))")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    Text(formatDate(order.createdAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Mini badge de statut
                Text(getStatusShort(order.status.rawValue))
                    .font(.caption2)
                    .fontWeight(.semibold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(statusColor(order.status.rawValue).opacity(0.1))
                    .foregroundColor(statusColor(order.status.rawValue))
                    .cornerRadius(4)
            }
            
            Divider()
                .padding(.vertical, 2)
            
            // Plat principal
            HStack(spacing: 4) {
                Image(systemName: "fork.knife")
                    .font(.caption2)
                    .foregroundColor(.orange)
                
                Text("Commande")
                    .font(.caption)
                    .fontWeight(.medium)
                    .lineLimit(1)
            }
            
            // Prix
            Text("\(String(format: "%.2f", order.totalPrice ?? 0.0)) TND")
                .font(.subheadline)
                .fontWeight(.bold)
                .foregroundColor(.orange)
                .padding(.top, 2)
        }
        .padding(12)
        .frame(width: 140, height: 120)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
    
    private func formatDate(_ dateString: String) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        if let date = dateFormatter.date(from: dateString) {
            dateFormatter.dateFormat = "dd/MM"
            return dateFormatter.string(from: date)
        }
        return ""
    }
    
    private func getStatusShort(_ status: String) -> String {
        switch status.lowercased() {
        case "pending", "pending_payment":
            return "Attente"
        case "accepted":
            return "Acceptée"
        case "preparing":
            return "Préparation"
        case "ready":
            return "Prête"
        case "completed":
            return "Terminée"
        case "cancelled":
            return "Annulée"
        case "rejected":
            return "Rejetée"
        default:
            return status
        }
    }
    
    private func statusColor(_ status: String) -> Color {
        switch status.lowercased() {
        case "pending", "pending_payment":
            return .orange
        case "accepted":
            return .green
        case "preparing":
            return .blue
        case "ready":
            return .green
        case "completed":
            return .gray
        case "cancelled", "rejected":
            return .red
        default:
            return .gray
        }
    }
}
*/

// MARK: - Preview
struct AllOrdersView_Previews: PreviewProvider {
    static var previews: some View {
        AllOrdersView(authViewModel: AuthViewModel())
    }
}
