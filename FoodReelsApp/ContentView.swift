import SwiftUI
import AVKit

struct ContentView: View {
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some View {
        Group {
            if authViewModel.isOnboardingComplete {
                mainAppView
                    .environmentObject(authViewModel)
            } else {
                OnboardingView()
                    .environmentObject(authViewModel)
            }
        }
        .accentColor(AppColors.primary)
    }
    
    private var mainAppView: some View {
        TabView {
            FeedView(authViewModel: authViewModel)
                .tabItem {
                    VStack {
                        Image(systemName: "house.fill")
                        Text("For You")
                    }
                }
                .tag(0)
            
            SearchScreen()
                .tabItem {
                    VStack {
                        Image(systemName: "magnifyingglass.circle.fill")
                        Text("Discover")
                    }
                }
                .tag(1)
            
            // ✅ CORRIGÉ: CreateReelView sans paramètre
            CreateReelView(authViewModel: authViewModel)
                .tabItem {
                    VStack {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                            .foregroundColor(.blue)
                            .offset(x: 6, y: -6)
                        Text("Create")
                    }
                }
                .tag(2)
            
            MessagesView(authViewModel: authViewModel)
                .tabItem {
                    VStack {
                        Image(systemName: "bell.fill")
                        Text("Notifications")
                    }
                }
                .tag(3)
            
            ProfileView()
                .environmentObject(authViewModel)
                .tabItem {
                    VStack {
                        Image(systemName: "person.fill")
                        Text("Profile")
                    }
                }
                .tag(4)
        }
        .accentColor(AppColors.primary)
    }
}
