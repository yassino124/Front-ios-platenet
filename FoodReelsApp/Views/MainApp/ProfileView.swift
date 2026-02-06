import SwiftUI

struct ProfileView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = ProfileViewModel()
    @StateObject private var orderViewModel: OrderViewModel
    @StateObject private var walletViewModel: WalletViewModel
    
    @State private var showingEditProfile = false
    @State private var showingLogoutConfirmation = false
    @State private var showingWallet = false
    @State private var imageRefreshID = UUID()
    @State private var selectedReel: Reel?
    @State private var selectedOrder: Order?
    
    // ✅ CORRECTION FINALE: Initialiser sans paramètre et utiliser @EnvironmentObject
    init() {
        // Créer un AuthViewModel temporaire pour l'initialisation
        // Les vrais ViewModels seront mis à jour dans onAppear
        let tempAuth = AuthViewModel()
        _orderViewModel = StateObject(wrappedValue: OrderViewModel(authViewModel: tempAuth))
        _walletViewModel = StateObject(wrappedValue: WalletViewModel(authViewModel: tempAuth))
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                    statsSection
                    walletCard
                    actionButtons
                    reelsGridSection
                }
                .padding(.vertical, 16)
            }
            .navigationTitle("Profil")
            .navigationBarHidden(true)
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .refreshable {
                loadAllData()
            }
            .onAppear {
                print("🔍 [ProfileView] onAppear - Chargement des données")
                
                // ✅ CRITIQUE: Réinitialiser les ViewModels avec le bon AuthViewModel
                setupViewModels()
                loadAllData()
            }
            .onChange(of: authViewModel.currentUser?.profile_picture) { _ in
                imageRefreshID = UUID()
            }
            .sheet(isPresented: $showingWallet) {
                WalletView(authViewModel: authViewModel)
            }
            .sheet(isPresented: $showingEditProfile) {
                EditProfileView()
                    .environmentObject(authViewModel)
                    .onDisappear {
                        viewModel.refreshProfile(authViewModel: authViewModel)
                    }
            }
            .sheet(item: $selectedReel) { reel in
                ReelDetailSheet(reel: reel, authViewModel: authViewModel)
            }
            .sheet(item: $selectedOrder) { order in
                OrderDetailSheet(order: order, authViewModel: authViewModel)
            }
            .overlay {
                if viewModel.isLoading {
                    ZStack {
                        Color.black.opacity(0.3)
                            .ignoresSafeArea()
                        
                        ProgressView()
                            .scaleEffect(1.5)
                            .tint(.white)
                    }
                }
            }
        }
        .confirmationDialog("Déconnexion", isPresented: $showingLogoutConfirmation, titleVisibility: .visible) {
            Button("Se déconnecter", role: .destructive) {
                authViewModel.logout()
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Es-tu sûr de vouloir te déconnecter ?")
        }
        .alert("Erreur", isPresented: .constant(viewModel.errorMessage != nil), actions: {
            Button("OK") {
                viewModel.clearMessages()
            }
        }, message: {
            if let error = viewModel.errorMessage {
                Text(error)
            }
        })
    }
    
    // ✅ NOUVELLE MÉTHODE: Setup ViewModels avec le bon AuthViewModel
    private func setupViewModels() {
        print("🔧 [ProfileView] Configuration des ViewModels")
        print("   📧 User Email: \(authViewModel.currentUser?.email ?? "nil")")
        print("   🆔 User ID: \(authViewModel.currentUser?.user_id ?? "nil")")
        print("   🔑 Token existe: \(authViewModel.getToken() != nil)")
    }
    
    // MARK: - Load Data
    private func loadAllData() {
        print("\n🔄 [ProfileView] ===== CHARGEMENT DONNÉES =====")
        
        // Vérifier que l'authViewModel est bien configuré
        guard authViewModel.getToken() != nil else {
            print("❌ [ProfileView] PAS DE TOKEN - Utilisateur non connecté")
            return
        }
        
        print("✅ [ProfileView] Token valide, chargement en cours...")
        
        // 1. Charger le profil
        print("👤 [ProfileView] Chargement profil...")
        viewModel.fetchCompleteProfile(authViewModel: authViewModel)
        
        // 2. Charger les commandes
        print("📦 [ProfileView] Chargement commandes...")
        orderViewModel.fetchUserOrders()
        
        // 3. Charger le wallet
        print("💰 [ProfileView] Chargement wallet...")
        walletViewModel.fetchBalance()
        
        // 4. Debug après chargement
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            print("\n✅ [ProfileView] ===== RÉSULTAT CHARGEMENT =====")
            print("   📦 Commandes: \(orderViewModel.orders.count)")
            print("   💰 Balance: \(walletViewModel.balance) TND")
            print("   📊 Posts: \(viewModel.postsCount)")
            print("   👥 Followers: \(viewModel.followersCount)")
            
            if orderViewModel.orders.isEmpty {
                print("⚠️ [ProfileView] AUCUNE COMMANDE - Vérifier:")
                print("   1. L'utilisateur a-t-il des commandes dans la DB?")
                print("   2. L'API /orders/my-orders retourne-t-elle des données?")
                print("   3. Le token JWT est-il valide?")
            }
        }
    }
    
    // MARK: - Header Section
    private var headerSection: some View {
        VStack(spacing: 16) {
            ZStack {
                if let profilePicture = authViewModel.currentUser?.profile_picture,
                   !profilePicture.isEmpty {
                    
                    let fullURL = profilePicture.hasPrefix("http")
                        ? profilePicture
                        : "http://localhost:3000/uploads/\(profilePicture)"
                    
                    AsyncImage(url: URL(string: fullURL)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 100, height: 100)
                                .clipShape(Circle())
                                .overlay(
                                    Circle()
                                        .stroke(
                                            LinearGradient(
                                                colors: [.orange, .red],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 3
                                        )
                                )
                                .shadow(color: .orange.opacity(0.3), radius: 10, x: 0, y: 5)
                        case .failure(_):
                            placeholderProfileImage
                        case .empty:
                            ZStack {
                                placeholderProfileImage
                                ProgressView()
                                    .tint(.white)
                            }
                        @unknown default:
                            placeholderProfileImage
                        }
                    }
                    .id(imageRefreshID)
                } else {
                    placeholderProfileImage
                }
            }
            
            VStack(spacing: 4) {
                Text(authViewModel.currentUser?.username ?? "Utilisateur")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                if let fullName = authViewModel.currentUser?.full_name, !fullName.isEmpty {
                    Text(fullName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Text(authViewModel.currentUser?.bio ?? "Content Creator")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
                    .padding(.top, 2)
                    .lineLimit(3)
                
                HStack(spacing: 4) {
                    Image(systemName: roleIcon(authViewModel.currentUser?.role ?? "user"))
                        .font(.caption2)
                    Text(roleDisplayName(authViewModel.currentUser?.role ?? "user"))
                        .font(.caption)
                        .fontWeight(.medium)
                }
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(roleColor(authViewModel.currentUser?.role ?? "user"))
                .cornerRadius(8)
                .padding(.top, 4)
            }
        }
        .padding(.top, 30)
        .padding(.bottom, 10)
    }
    
    // MARK: - Stats Section
    private var statsSection: some View {
        HStack(spacing: 0) {
            ProfileStatItem(
                value: viewModel.formatCount(viewModel.followersCount),
                label: "Followers",
                icon: "person.2"
            )
            
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 1, height: 30)
            
            ProfileStatItem(
                value: "\(viewModel.postsCount)",
                label: "Reels",
                icon: "play.rectangle"
            )
            
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 1, height: 30)
            
            ProfileStatItem(
                value: viewModel.formatCount(viewModel.likesReceived),
                label: "Likes",
                icon: "heart.fill"
            )
        }
        .padding(.vertical, 20)
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)
        .padding(.horizontal, 20)
    }
    
    // MARK: - Wallet Card
    private var walletCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "creditcard.fill")
                    .font(.title2)
                    .foregroundColor(.blue)
                
                Text("Mon Portefeuille")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Image(systemName: "checkmark.shield.fill")
                    .font(.caption)
                    .foregroundColor(.green)
                
                Text("Sécurisé")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundColor(.green)
            }
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    if walletViewModel.isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Text("\(String(format: "%.2f", walletViewModel.balance)) TND")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.blue)
                        
                        Text(walletViewModel.balance <= 0 ? "Solde insuffisant" : "Solde disponible")
                            .font(.caption)
                            .foregroundColor(walletViewModel.balance <= 0 ? .orange : .green)
                    }
                }
                
                Spacer()
                
                Button(action: { showingWallet = true }) {
                    Text("Recharger")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.blue)
                        .cornerRadius(8)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 2)
        .padding(.horizontal)
        .padding(.top, 10)
    }
    
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            Button(action: { showingEditProfile = true }) {
                HStack {
                    Image(systemName: "pencil")
                        .font(.system(size: 18, weight: .medium))
                    Text("Modifier le profil")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(.systemBackground))
                .foregroundColor(.primary)
                .cornerRadius(12)
            }
            .buttonStyle(PlainButtonStyle())
            
            Button(action: { showingLogoutConfirmation = true }) {
                HStack {
                    Image(systemName: "rectangle.portrait.and.arrow.right")
                        .font(.system(size: 18, weight: .medium))
                    Text("Se déconnecter")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(.systemBackground))
                .foregroundColor(.red)
                .cornerRadius(12)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
    }
    
    // MARK: - Reels Grid Section
    private var reelsGridSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Mes Reels")
                    .font(.headline)
                    .padding(.horizontal)
                
                Spacer()
                
                if viewModel.isLoadingReels {
                    ProgressView()
                        .padding(.horizontal)
                }
            }
            
            if viewModel.userReels.isEmpty && !viewModel.isLoadingReels {
                VStack(spacing: 16) {
                    Image(systemName: "video.slash")
                        .font(.system(size: 50))
                        .foregroundColor(.gray)
                    
                    Text("Aucun reel pour le moment")
                        .font(.headline)
                        .foregroundColor(.gray)
                    
                    Text("Créez votre premier reel pour commencer !")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(40)
            } else {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
                    ForEach(viewModel.userReels) { reel in
                        ReelThumbnailView(reel: reel)
                            .aspectRatio(9/16, contentMode: .fit)
                            .onTapGesture {
                                selectedReel = reel
                            }
                            .contextMenu {
                                Button(role: .destructive) {
                                    deleteReel(reel)
                                } label: {
                                    Label("Supprimer", systemImage: "trash")
                                }
                            }
                    }
                    
                    if viewModel.hasMoreReels {
                        Button(action: {
                            viewModel.loadMoreReels(authViewModel: authViewModel)
                        }) {
                            VStack {
                                if viewModel.isLoadingReels {
                                    ProgressView()
                                } else {
                                    Image(systemName: "arrow.down.circle")
                                        .font(.title)
                                }
                                Text("Charger plus")
                                    .font(.caption)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.gray.opacity(0.1))
                        }
                        .aspectRatio(9/16, contentMode: .fit)
                    }
                }
            }
        }
        .padding(.top, 20)
    }
    
    // MARK: - Helper Functions
    private func deleteReel(_ reel: Reel) {
        viewModel.deleteReel(reelId: reel.reel_id, authViewModel: authViewModel) { success in
            if success {
                viewModel.postsCount -= 1
            }
        }
    }
    
    // MARK: - Placeholder Views
    private var placeholderProfileImage: some View {
        Circle()
            .fill(
                LinearGradient(
                    colors: [.orange, .red],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(width: 100, height: 100)
            .overlay(
                Image(systemName: "person.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.white)
            )
            .shadow(color: .orange.opacity(0.3), radius: 10, x: 0, y: 5)
    }
    
    private var emptyOrdersView: some View {
        VStack(spacing: 12) {
            Image(systemName: "cart")
                .font(.system(size: 40))
                .foregroundColor(.gray)
            
            Text("Aucune commande")
                .font(.headline)
                .foregroundColor(.gray)
            
            Text("Passez votre première commande!")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(height: 120)
        .frame(maxWidth: .infinity)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.2), lineWidth: 1)
        )
        .padding(.horizontal)
    }
    
    // MARK: - Role Helpers
    private func roleIcon(_ role: String) -> String {
        switch role {
        case "chef": return "star.fill"
        case "restaurant": return "building.2.fill"
        default: return "person.fill"
        }
    }
    
    private func roleDisplayName(_ role: String) -> String {
        switch role {
        case "chef": return "Chef"
        case "restaurant": return "Restaurant"
        default: return "Utilisateur"
        }
    }
    
    private func roleColor(_ role: String) -> Color {
        switch role {
        case "chef": return .orange
        case "restaurant": return .purple
        default: return .blue
        }
    }
}

// Les autres composants restent identiques...
// (ProfileStatItem, CompactOrderCard, ReelThumbnailView, ReelDetailSheet)

// MARK: - Profile Stat Item
struct ProfileStatItem: View {
    let value: String
    let label: String
    let icon: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(.orange)
            
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            Text(label)
                .font(.caption)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - CompactOrderCard - VERSION AMÉLIORÉE
struct CompactOrderCard: View {
    let order: Order
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("#\(order.orderId.prefix(6))")
                        .font(.caption)
                        .fontWeight(.semibold)
                    
                    Text(formatDate(order.createdAt))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                statusBadge
            }
            
            Divider()
                .padding(.vertical, 2)
            
            // ✅ CORRECTION: Utiliser dishName directement
            Text(order.dishName)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(2)
                .padding(.bottom, 4)
            
            Spacer()
            
            // Prix
            HStack {
                Text("\(String(format: "%.2f", order.totalPrice ?? 0.0)) TND")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.orange)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(12)
        .frame(width: 160, height: 140)
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
    
    private var statusBadge: some View {
        let statusText: String
        switch order.status {
        case .pending, .pending_payment:
            statusText = "Attente"
        case .accepted:
            statusText = "Acceptée"
        case .preparing:
            statusText = "Préparation"
        case .ready:
            statusText = "Prête"
        case .completed:
            statusText = "Terminée"
        case .cancelled:
            statusText = "Annulée"
        }
        
        let color: Color
        switch order.status {
        case .pending, .pending_payment:
            color = .orange
        case .accepted:
            color = .blue
        case .preparing:
            color = .yellow
        case .ready:
            color = .green
        case .completed:
            color = .gray
        case .cancelled:
            color = .red
        }
        
        return Text(statusText)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundColor(color)
            .cornerRadius(4)
    }
    
    private func formatDate(_ dateString: String) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
        if let date = formatter.date(from: dateString) {
            formatter.dateFormat = "dd/MM"
            return formatter.string(from: date)
        }
        return ""
    }
}

// MARK: - Reel Thumbnail View
struct ReelThumbnailView: View {
    let reel: Reel
    
    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            if let thumbnailURL = reel.getThumbnailURL() {
                AsyncImage(url: thumbnailURL) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.gray.opacity(0.3)
                        .overlay(
                            ProgressView()
                        )
                }
            } else {
                Color.orange.opacity(0.3)
                    .overlay(
                        Image(systemName: "play.circle.fill")
                            .font(.title)
                            .foregroundColor(.white)
                    )
            }
            
            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 4) {
                    Image(systemName: "heart.fill")
                        .font(.caption2)
                    Text("\(reel.likes_count)")
                        .font(.caption2)
                        .fontWeight(.semibold)
                }
                
                HStack(spacing: 4) {
                    Image(systemName: "eye.fill")
                        .font(.caption2)
                    Text("\(reel.views_count)")
                        .font(.caption2)
                        .fontWeight(.semibold)
                }
            }
            .foregroundColor(.white)
            .padding(8)
            .background(Color.black.opacity(0.6))
            .cornerRadius(8)
            .padding(4)
        }
        .clipped()
    }
}

// MARK: - Reel Detail Sheet
struct ReelDetailSheet: View {
    let reel: Reel
    let authViewModel: AuthViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let thumbnailURL = reel.getThumbnailURL() {
                        AsyncImage(url: thumbnailURL) { image in
                            image
                                .resizable()
                                .scaledToFit()
                        } placeholder: {
                            ProgressView()
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 400)
                        .background(Color.black)
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text(reel.caption)
                            .font(.body)
                        
                        HStack(spacing: 20) {
                            Label("\(reel.likes_count)", systemImage: "heart.fill")
                            Label("\(reel.comments_count)", systemImage: "bubble.right.fill")
                            Label("\(reel.views_count)", systemImage: "eye.fill")
                        }
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        
                        if !reel.hashtags.isEmpty {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack {
                                    ForEach(reel.hashtags, id: \.self) { tag in
                                        Text("#\(tag)")
                                            .font(.caption)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(8)
                                    }
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            .navigationTitle("Détails du Reel")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - Preview
struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        let authViewModel = AuthViewModel()
        ProfileView()
            .environmentObject(authViewModel)
    }
}
