import SwiftUI
import StripePaymentSheet
import Combine

struct WalletView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var walletViewModel: WalletViewModel
    @StateObject private var stripeService = StripeService()
    
    @State private var showingDepositSheet = false
    @State private var depositAmount = ""
    @State private var selectedAmount: Double = 0.0
    @Environment(\.dismiss) private var dismiss
    
    let quickAmounts: [Double] = [10, 20, 50, 100, 200]
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
        _walletViewModel = StateObject(wrappedValue: WalletViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    balanceCard
                    quickRechargeSection
                    transactionsSection
                }
                .padding()
            }
            .navigationTitle("Mon Portefeuille")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                walletViewModel.fetchBalance()
                walletViewModel.fetchTransactions()
                stripeService.initialize()
            }
            .sheet(isPresented: $showingDepositSheet) {
                DepositView(
                    authViewModel: authViewModel,
                    walletViewModel: walletViewModel,
                    selectedAmount: selectedAmount,
                    isPresented: $showingDepositSheet
                )
            }
            .alert("Erreur", isPresented: .constant(walletViewModel.errorMessage != nil)) {
                Button("OK") {
                    walletViewModel.errorMessage = nil
                }
            } message: {
                Text(walletViewModel.errorMessage ?? "")
            }
            .alert("Succès", isPresented: .constant(walletViewModel.successMessage != nil)) {
                Button("OK") {
                    walletViewModel.successMessage = nil
                }
            } message: {
                Text(walletViewModel.successMessage ?? "")
            }
        }
    }
    
    private var balanceCard: some View {
        VStack(spacing: 16) {
            Text("Solde Actuel")
                .font(.headline)
                .foregroundColor(.white.opacity(0.9))
            
            if walletViewModel.isLoading {
                ProgressView()
                    .tint(.white)
                    .scaleEffect(1.2)
            } else {
                Text("\(String(format: "%.2f", walletViewModel.balance)) USD")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(.white)
            }
            Spacer()
                
                Button(action: {
                    walletViewModel.fetchBalance()
                    walletViewModel.fetchTransactions()
                }) {
                    Image(systemName: "arrow.clockwise")
                        .foregroundColor(.white.opacity(0.8))
                        .font(.system(size: 20, weight: .bold))
                }
            Text("Portefeuille PlateNet")
                .font(.caption)
                .foregroundColor(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 30)
        .padding(.horizontal, 20)
        .background(
            LinearGradient(
                colors: [Color.blue, Color.purple],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .foregroundColor(.white)
        .cornerRadius(20)
        .shadow(radius: 8)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.white.opacity(0.2), lineWidth: 1)
        )
    }
    
    private var quickRechargeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Recharge Rapide")
                .font(.headline)
                .fontWeight(.semibold)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3), spacing: 12) {
                ForEach(quickAmounts, id: \.self) { amount in
                    Button(action: {
                        selectedAmount = amount
                        showingDepositSheet = true
                    }) {
                        VStack {
                            Text("\(Int(amount))")
                                .font(.headline)
                                .fontWeight(.bold)
                                .foregroundColor(.blue)
                            
                            Text("USD")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(10)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                Text("Montant personnalisé")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                HStack {
                    TextField("Montant en USD", text: $depositAmount)
                        .keyboardType(.decimalPad)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    Button("Recharger") {
                        if let amount = Double(depositAmount), amount > 0 {
                            selectedAmount = amount
                            showingDepositSheet = true
                        }
                    }
                    .disabled(Double(depositAmount) == nil || Double(depositAmount)! <= 0)
                    .buttonStyle(.borderedProminent)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
    
    private var transactionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Historique des Transactions")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                if !walletViewModel.transactions.isEmpty {
                    Text("\(walletViewModel.transactions.count) transactions")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if walletViewModel.transactions.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "creditcard")
                        .font(.system(size: 60))
                        .foregroundColor(.gray.opacity(0.5))
                    
                    VStack(spacing: 8) {
                        Text("Aucune transaction")
                            .font(.headline)
                            .foregroundColor(.gray)
                        
                        Text("Vos transactions apparaîtront ici")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 60)
                .padding(.horizontal, 20)
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(walletViewModel.transactions.prefix(10)) { transaction in
                        TransactionRow(transaction: transaction)
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}

// ✅ VUE DE DÉPÔT CORRIGÉE
struct DepositView: View {
    @ObservedObject var authViewModel: AuthViewModel
    @ObservedObject var walletViewModel: WalletViewModel
    let selectedAmount: Double
    @Binding var isPresented: Bool
    
    @StateObject private var stripeService = StripeService()
    @State private var isProcessing = false
    @State private var showPaymentSheet = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Montant
                VStack(spacing: 12) {
                    Text("Montant à recharger")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    
                    Text("\(String(format: "%.2f", selectedAmount)) USD")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.blue)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color.blue.opacity(0.1))
                .cornerRadius(12)
                
                // Sécurité
                HStack(spacing: 12) {
                    Image(systemName: "lock.shield.fill")
                        .foregroundColor(.green)
                        .font(.title2)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Paiement sécurisé")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        Text("Vos données sont cryptées par Stripe")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }
                .padding()
                .background(Color.green.opacity(0.1))
                .cornerRadius(12)
                
                Spacer()
                
                // Bouton Payer
                Button(action: processPayment) {
                    HStack {
                        if isProcessing {
                            ProgressView().tint(.white)
                            Text("Préparation...")
                        } else {
                            Image(systemName: "lock.fill")
                            Text("Payer \(String(format: "%.2f", selectedAmount)) USD")
                                .fontWeight(.bold)
                        }
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(isProcessing ? Color.gray : Color.blue)
                    .cornerRadius(12)
                }
                .disabled(isProcessing)
                
                Text("Powered by Stripe")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding()
            .navigationTitle("Recharger")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuler") { isPresented = false }
                }
            }
            .sheet(isPresented: $showPaymentSheet) {
                if let paymentSheet = stripeService.paymentSheet {
                    PaymentSheetViewControllerWrapper(
                        paymentSheet: paymentSheet,
                        onComplete: handlePaymentResult
                    )
                }
            }
            .onAppear {
                stripeService.initialize()
            }
        }
    }
    
    private func processPayment() {
        isProcessing = true
        let token = authViewModel.getToken()
        
        Task {
            do {
                try await stripeService.prepareWalletDeposit(amount: selectedAmount, token: token)
                await MainActor.run {
                    isProcessing = false
                    showPaymentSheet = true
                }
            } catch {
                await MainActor.run {
                    isProcessing = false
                    walletViewModel.errorMessage = "Erreur de paiement: \(error.localizedDescription)"
                }
            }
        }
    }
    
    // CLÉ DU SUCCÈS : ON ATTEND LE WEBHOOK
    private func handlePaymentResult(success: Bool, paymentIntentId: String?) {
        showPaymentSheet = false
        
        if success {
            walletViewModel.successMessage = "Paiement réussi ! Mise à jour du solde..."
            
            // Attendre 2 secondes que le webhook arrive et crédite le wallet
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                walletViewModel.fetchBalance()
                walletViewModel.fetchTransactions()
                
                // Fermer la vue
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    isPresented = false
                }
            }
        } else {
            walletViewModel.errorMessage = "Paiement annulé ou échoué"
        }
    }
}

// ✅ WRAPPER POUR PAYMENT SHEET CORRIGÉ
struct PaymentSheetViewControllerWrapper: UIViewControllerRepresentable {
    let paymentSheet: PaymentSheet
    let onComplete: (Bool, String?) -> Void
    
    func makeUIViewController(context: Context) -> UIViewController {
        let controller = UIViewController()
        
        // Présenter le payment sheet immédiatement
        DispatchQueue.main.async {
            paymentSheet.present(from: controller) { result in
                switch result {
                case .completed:
                    // Récupérer l'ID du payment intent depuis le client secret
                    let paymentIntentId = extractPaymentIntentId(from: paymentSheet)
                    onComplete(true, paymentIntentId)
                case .canceled:
                    onComplete(false, "Paiement annulé")
                case .failed(let error):
                    onComplete(false, error.localizedDescription)
                }
            }
        }
        
        return controller
    }
    
    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {}
    
    private func extractPaymentIntentId(from paymentSheet: PaymentSheet) -> String? {
        // Extraire l'ID du payment intent depuis le client secret
        // Format: pi_xxx_secret_yyy
        let mirror = Mirror(reflecting: paymentSheet)
        for child in mirror.children {
            if let value = child.value as? String, value.contains("pi_") {
                let components = value.split(separator: "_")
                if components.count >= 2 {
                    return "pi_\(components[1])"
                }
            }
        }
        return nil
    }
}

// ✅ VUE POUR UNE LIGNE DE TRANSACTION
struct TransactionRow: View {
    let transaction: Transaction
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: transactionIcon)
                .font(.title2)
                .foregroundColor(transactionColor)
                .frame(width: 40, height: 40)
                .background(transactionColor.opacity(0.1))
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(transactionTypeText)
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                Text(formattedDate(transaction.createdAt))
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let description = transaction.description {
                    Text(description)
                        .font(.caption2)
                        .foregroundColor(.gray)
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text("\(transaction.amount > 0 ? "+" : "")\(String(format: "%.2f", transaction.amount)) USD")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(transaction.amount > 0 ? .green : .red)
                
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(statusColor.opacity(0.1))
                    .cornerRadius(4)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(10)
    }
    
    private var transactionIcon: String {
        switch transaction.type {
        case .deposit:
            return "arrow.down.circle.fill"
        case .payment:
            return "arrow.up.circle.fill"
        case .refund:
            return "gobackward"
        case .withdrawal:
            return "arrow.up.circle.fill"
        case .transfer:
            return "arrow.left.arrow.right.circle.fill"
        case .fee:
            return "banknote"
        }
    }
    
    private var transactionColor: Color {
        switch transaction.type {
        case .deposit, .refund:
            return .green
        case .payment, .withdrawal, .fee:
            return .red
        case .transfer:
            return .orange
        }
    }
    
    private var transactionTypeText: String {
        switch transaction.type {
        case .deposit:
            return "Dépôt"
        case .payment:
            return "Paiement"
        case .refund:
            return "Remboursement"
        case .withdrawal:
            return "Retrait"
        case .transfer:
            return "Transfert"
        case .fee:
            return "Frais"
        }
    }
    
    private var statusText: String {
        switch transaction.status {
        case .completed:
            return "Complété"
        case .pending:
            return "En attente"
        case .failed:
            return "Échoué"
        case .cancelled:
            return "Annulé"
        }
    }
    
    private var statusColor: Color {
        switch transaction.status {
        case .completed:
            return .green
        case .pending:
            return .orange
        case .failed, .cancelled:
            return .red
        }
    }
    
    private func formattedDate(_ dateString: String) -> String {
        let isoFormatter = ISO8601DateFormatter()
        guard let date = isoFormatter.date(from: dateString) else {
            return dateString
        }
        
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "fr_FR")
        return formatter.string(from: date)
    }
}

// ✅ EXTENSION POUR STRIPE SERVICE
extension StripeService {
    func prepareWalletDeposit(amount: Double, token: String?) async throws {
        await MainActor.run {
            isLoading = true
            errorMessage = nil
        }
        
        guard let token = token else {
            throw NSError(domain: "StripeService", code: 5, userInfo: [NSLocalizedDescriptionKey: "Token d'authentification manquant"])
        }
        
        let walletService = WalletService.shared
        
        do {
            let paymentIntentResponse = try await walletService.createPaymentIntent(amount: amount, token: token)
                .eraseToAnyPublisher()
                .async()
            
            await MainActor.run {
                self.currentPaymentIntentId = paymentIntentResponse.paymentIntentId
                
                var configuration = PaymentSheet.Configuration()
                configuration.merchantDisplayName = "PlateNet"
                configuration.returnURL = "foodreelsapp://stripe-redirect"
                
                self.paymentSheet = PaymentSheet(
                    paymentIntentClientSecret: paymentIntentResponse.clientSecret,
                    configuration: configuration
                )
                self.isLoading = false
                
                print("✅ Payment Sheet préparé avec succès")
                print("🔑 Payment Intent ID: \(paymentIntentResponse.paymentIntentId)")
                print("💰 Montant: \(paymentIntentResponse.amount)")
            }
        } catch {
            await MainActor.run {
                self.isLoading = false
                self.errorMessage = "Erreur lors de la création du Payment Intent: \(error.localizedDescription)"
                print("❌ Erreur création Payment Intent: \(error)")
            }
            throw error
        }
    }
    
    func presentPaymentSheet1(from presentingViewController: UIViewController, completion: @escaping (Bool, String?) -> Void) {
        guard let paymentSheet = paymentSheet else {
            errorMessage = "Payment Sheet non initialisé"
            completion(false, "Payment Sheet non initialisé")
            return
        }
        
        paymentSheet.present(from: presentingViewController) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .completed:
                    self?.paymentResult = .completed
                    self?.errorMessage = nil
                    print("✅ Paiement Stripe réussi!")
                    
                    // Récupérer l'ID du payment intent
                    let paymentIntentId = self?.currentPaymentIntentId
                    completion(true, paymentIntentId)
                    
                case .canceled:
                    self?.paymentResult = .canceled
                    self?.errorMessage = nil
                    print("❌ Paiement annulé")
                    completion(false, "Paiement annulé")
                    
                case .failed(let error):
                    self?.paymentResult = .failed(error: error)
                    self?.errorMessage = error.localizedDescription
                    print("❌ Erreur paiement: \(error.localizedDescription)")
                    completion(false, error.localizedDescription)
                }
            }
        }
    }
}
