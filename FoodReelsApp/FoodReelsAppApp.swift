//
//  FoodReelsAppApp.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 5/11/2025.
//
// App.swift
import SwiftUI
import GoogleSignIn

@main
struct FoodReelsApp: App {
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authViewModel)
                .onOpenURL { url in
                    // ✅ Gérer les URLs de callback Google
                    GIDSignIn.sharedInstance.handle(url)
                }
                .onAppear {
                    // ✅ Restaurer la session Google au démarrage
                    authViewModel.restoreGoogleSignIn()
                }
        }
    }
}
