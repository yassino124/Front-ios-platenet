//
//  StripeBoostPaymentView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 13/12/2025.
//

import SwiftUI
import StripePaymentSheet

// MARK: - Container View principal (REMPLACE l'ancien)
struct StripeBoostPaymentContainerView: View {
    @ObservedObject var boostViewModel: BoostViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var isPaymentCompleted = false
    @State private var hasPresentedPaymentSheet = false
    @State private var paymentError: String?
    @State private var retryCount = 0
    private let maxRetries = 2
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if isPaymentCompleted {
                    paymentSuccessView
                } else if boostViewModel.boostInitialized {
                    paymentReadyView
                } else {
                    paymentInitializingView
                }
            }
            .navigationTitle("Paiement Boost")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuler") {
                        dismiss()
                        boostViewModel.resetForm1()
                    }
                }
            }
            .onAppear {
                print("💳 [BoostContainer] onAppear")
                print("   boostInitialized: \(boostViewModel.boostInitialized)")
                print("   hasPresentedPaymentSheet: \(hasPresentedPaymentSheet)")
                
                // ✅ Présenter UNIQUEMENT si initialisé ET pas encore présenté
                if boostViewModel.boostInitialized && !hasPresentedPaymentSheet {
                    hasPresentedPaymentSheet = true
                    
                    // ✅ Délai AUGMENTÉ à 1.5s pour plus de stabilité
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        print("💳 [BoostContainer] Attempting to present payment sheet")
                        presentStripePayment()
                    }
                }
            }
            .onChange(of: boostViewModel.boostInitialized) { initialized in
                // ✅ NOUVEAU: Si boost s'initialise APRÈS l'apparition de la vue
                if initialized && !hasPresentedPaymentSheet {
                    hasPresentedPaymentSheet = true
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        print("💳 [BoostContainer] Presenting after initialization")
                        presentStripePayment()
                    }
                }
            }
            .onChange(of: boostViewModel.successMessage) { message in
                if message != nil {
                    print("✅ [BoostContainer] Payment success detected")
                    isPaymentCompleted = true
                    
                    // Fermer automatiquement après succès
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Views
    
    private var paymentInitializingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .padding()
            
            Text("Initialisation du boost...")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("Préparation du paiement sécurisé")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .padding(.vertical, 40)
    }
    
    private var paymentReadyView: some View {
        VStack(spacing: 20) {
            if let error = paymentError {
                // Afficher l'erreur
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.orange)
                
                Text("Erreur de paiement")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text(error)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Button("Réessayer") {
                    paymentError = nil
                    retryCount = 0 // Reset le compteur
                    hasPresentedPaymentSheet = false
                    
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        presentStripePayment()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                
            } else {
                // En attente de présentation
                ProgressView()
                    .scaleEffect(1.5)
                    .padding()
                
                Text("Ouverture du paiement...")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text("La fenêtre Stripe va s'ouvrir automatiquement")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding(.vertical, 40)
    }
    
    private var paymentSuccessView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.green)
            
            Text("Paiement Réussi!")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text("Votre reel est maintenant boosté 🚀")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
            
            if let message = boostViewModel.successMessage {
                Text(message)
                    .font(.subheadline)
                    .foregroundColor(.green)
                    .padding(.horizontal)
            }
        }
        .padding(.vertical, 40)
    }
    
    // MARK: - Stripe Payment Presentation
    
    private func presentStripePayment() {
        guard let clientSecret = boostViewModel.clientSecret else {
            print("❌ [BoostContainer] No client secret")
            handlePresentationError("Client secret manquant")
            return
        }
        
        guard let viewController = getRootViewController() else {
            print("❌ [BoostContainer] No view controller found")
            handlePresentationError("Impossible d'afficher le paiement")
            return
        }
        
        print("💳 [BoostContainer] Preparing payment sheet (attempt \(retryCount + 1))")
        print("   Client Secret: \(clientSecret.prefix(20))...")
        print("   View Controller: \(type(of: viewController))")
        
        // ✅ Configuration Stripe
        var configuration = PaymentSheet.Configuration()
        configuration.merchantDisplayName = "FoodReels - Boost"
        configuration.allowsDelayedPaymentMethods = false
        configuration.returnURL = "foodreelsapp://stripe-redirect"
        
        // ✅ Créer le PaymentSheet
        let paymentSheet = PaymentSheet(
            paymentIntentClientSecret: clientSecret,
            configuration: configuration
        )
        
        print("💳 [BoostContainer] Presenting payment sheet NOW")
        
        // ✅ Présenter avec gestion du résultat (UTILISE LE TYPE STRIPE)
        paymentSheet.present(from: viewController) { stripeResult in
            DispatchQueue.main.async {
                print("💳 [BoostContainer] Payment result: \(stripeResult)")
                handlePaymentResult(stripeResult)
            }
        }
    }
    
    // MARK: - Error Handling avec Retry
    
    private func handlePresentationError(_ message: String) {
        if retryCount < maxRetries {
            retryCount += 1
            print("🔄 [BoostContainer] Auto-retry \(retryCount)/\(maxRetries)")
            
            // Retry automatique avec délai croissant
            let delay = Double(retryCount) * 0.5
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                presentStripePayment()
            }
        } else {
            print("❌ [BoostContainer] Max retries reached")
            paymentError = message
        }
    }
    
    // MARK: - Payment Result Handling
    
    private func handlePaymentResult(_ result: StripePaymentSheet.PaymentSheetResult) {
        switch result {
        case .completed:
            print("✅ [BoostContainer] Payment completed")
            
            // ✅ Confirmer le boost côté serveur
            guard let paymentIntentId = boostViewModel.paymentIntentId else {
                print("⚠️ [BoostContainer] No payment intent ID")
                paymentError = "Erreur: Payment Intent manquant"
                return
            }
            
            print("📤 [BoostContainer] Confirming boost: \(paymentIntentId)")
            boostViewModel.confirmBoostPayment(paymentIntentId: paymentIntentId)
            
        case .failed(let error):
            print("❌ [BoostContainer] Payment failed: \(error.localizedDescription)")
            paymentError = error.localizedDescription
            boostViewModel.errorMessage = "Paiement échoué: \(error.localizedDescription)"
            
        case .canceled:
            print("⚠️ [BoostContainer] Payment cancelled")
            paymentError = "Paiement annulé"
            
            // Fermer après annulation
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                dismiss()
            }
        }
    }
    
    // MARK: - Helper: Get Root View Controller
    
    private func getRootViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene else {
            print("❌ [BoostContainer] No window scene")
            return nil
        }
        
        // ✅ Chercher la fenêtre key
        guard let window = windowScene.windows.first(where: { $0.isKeyWindow }) ?? windowScene.windows.first else {
            print("❌ [BoostContainer] No window")
            return nil
        }
        
        var rootViewController = window.rootViewController
        
        // ✅ Remonter la hiérarchie pour trouver le VC le plus haut
        while let presentedViewController = rootViewController?.presentedViewController {
            rootViewController = presentedViewController
        }
        
        // ✅ Si NavigationController, prendre le topViewController
        if let navController = rootViewController as? UINavigationController {
            rootViewController = navController.topViewController
        }
        
        // ✅ Si TabBarController, prendre le selectedViewController
        if let tabBarController = rootViewController as? UITabBarController {
            rootViewController = tabBarController.selectedViewController
            
            // Re-checker si c'est un NavController
            if let navController = rootViewController as? UINavigationController {
                rootViewController = navController.topViewController
            }
        }
        
        print("✅ [BoostContainer] Found VC: \(type(of: rootViewController ?? UIViewController()))")
        return rootViewController
    }
}

// MARK: - Extension BoostViewModel (si resetForm n'existe pas)
extension BoostViewModel {
    func resetForm1() {
        selectedPackage = nil
        targetAudience = []
        customAmount = 0
        customDuration = 3
        boostInitialized = false
        paymentIntentId = nil
        clientSecret = nil
        errorMessage = nil
        successMessage = nil
        isLoading = false
        
        print("🔄 [BoostVM] Form reset complete")
    }
}

// MARK: - Preview
#if DEBUG
struct StripeBoostPaymentContainerView_Previews: PreviewProvider {
    static var previews: some View {
        StripeBoostPaymentContainerView(
            boostViewModel: BoostViewModel(authViewModel: AuthViewModel())
        )
    }
}
#endif
