//
//  StripePaymentContainerView.swift
//  FoodReelsApp
//

import SwiftUI
import UIKit

struct StripePaymentContainerView: View {
    @ObservedObject var orderViewModel: OrderViewModel
    
    @Environment(\.dismiss) private var dismiss
    @State private var isPaymentCompleted = false
    @State private var hasPresentedPaymentSheet = false
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if isPaymentCompleted {
                    paymentSuccessView
                } else {
                    paymentProcessingView
                }
            }
            .navigationTitle("Paiement Stripe")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuler") {
                        dismiss()
                        orderViewModel.shouldShowStripePayment = false
                    }
                }
            }
            .onAppear {
                // Présenter Stripe après un délai pour laisser l'interface se charger
                if !hasPresentedPaymentSheet {
                    hasPresentedPaymentSheet = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if let viewController = getRootViewController() {
                            orderViewModel.presentStripePayment(from: viewController)
                        }
                    }
                }
            }
            .onChange(of: orderViewModel.createOrderSuccess) { success in
                if success {
                    isPaymentCompleted = true
                    // Fermer automatiquement après succès
                    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                        dismiss()
                        orderViewModel.shouldShowStripePayment = false
                    }
                }
            }
        }
    }
    
    private var paymentProcessingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .padding()
            
            Text("Préparation du paiement sécurisé...")
                .font(.headline)
                .foregroundColor(.primary)
            
            Text("La fenêtre de paiement Stripe va s'ouvrir automatiquement")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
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
            
            Text("Votre commande a été confirmée et payée.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
    }
    
    private func getRootViewController() -> UIViewController? {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let window = windowScene.windows.first(where: { $0.isKeyWindow }) else {
            return nil
        }
        
        var rootViewController = window.rootViewController
        
        // Trouver le viewController le plus haut dans la hiérarchie
        while let presentedViewController = rootViewController?.presentedViewController {
            rootViewController = presentedViewController
        }
        
        return rootViewController
    }
}
