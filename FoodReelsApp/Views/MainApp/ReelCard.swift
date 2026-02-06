import SwiftUI
import AVKit
import Combine

// MARK: - ReelCard CORRIGÉ avec UnifiedCommentsView
struct ReelCard: View {
    let reel: Reel
    @ObservedObject var reelViewModel: ReelViewModel
    let isActive: Bool
    
    @State private var isLiked = false
    @State private var isBookmarked = false
    @State private var player: AVPlayer?
    @State private var isPlaying = false
    @State private var showVideoError = false
    @State private var videoError: String = ""
    @State private var playerStatusCancellable: AnyCancellable?
    
    // ✅ SIMPLIFIÉ: Un seul état pour chaque fonctionnalité
    @State private var showComments = false
    @State private var showBoostView = false
    @State private var showOrderSheet = false
    @State private var showUserProfile = false
    @State private var selectedUser: User?
    
    var body: some View {
        ZStack {
            // Video Player
            if let player = player, !showVideoError {
                CustomVideoPlayer(player: player, isPlaying: $isPlaying)
                    .ignoresSafeArea()
                    .onAppear {
                        if isActive && !isPlaying {
                            player.play()
                            isPlaying = true
                        }
                    }
                    .onDisappear {
                        player.pause()
                        isPlaying = false
                    }
            } else if showVideoError {
                videoErrorView
            } else {
                thumbnailView
            }
            
            overlayContentView
        }
        .ignoresSafeArea()
        .onAppear {
            setupPlayer()
            isLiked = reel.isLikedByUser
            isBookmarked = reel.isSavedByUser
        }
        .onDisappear {
            cleanupPlayer()
        }
        .onChange(of: isActive) { active in
            handleActiveStateChange(active: active)
        }
        .onTapGesture(count: 2) {
            if !isLiked {
                toggleLike()
            }
        }
        .onTapGesture(count: 1) {
            togglePlayback()
        }
        // ✅ UTILISER UnifiedCommentsView
        .sheet(isPresented: $showComments) {
            UnifiedCommentsView(reel: reel, reelViewModel: reelViewModel)
                .environmentObject(reelViewModel.authViewModel)
        }
        .sheet(isPresented: $showOrderSheet) {
            OrderSheetView(reel: reel, authViewModel: reelViewModel.authViewModel)
        }
        .sheet(isPresented: $showUserProfile) {
            if let user = selectedUser {
                UserProfileView(user: user)
            }
        }
        .sheet(isPresented: $showBoostView) {
            BoostReelView(reel: reel, authViewModel: reelViewModel.authViewModel)
        }
    }
    
    // MARK: - Gestion de l'état actif
    private func handleActiveStateChange(active: Bool) {
        guard let player = player else { return }
        
        if active && !isPlaying {
            player.play()
            isPlaying = true
        } else if !active && isPlaying {
            player.pause()
            isPlaying = false
        }
    }
    
    // MARK: - Custom Video Player
    struct CustomVideoPlayer: UIViewControllerRepresentable {
        let player: AVPlayer
        @Binding var isPlaying: Bool
        
        func makeUIViewController(context: Context) -> AVPlayerViewController {
            let controller = AVPlayerViewController()
            controller.player = player
            controller.showsPlaybackControls = false
            controller.videoGravity = .resizeAspectFill
            return controller
        }
        
        func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {}
    }
    
    // MARK: - Thumbnail View
    private var thumbnailView: some View {
        ZStack {
            AsyncImage(url: URL(string: reel.thumbnail_url ?? "")) { phase in
                switch phase {
                case .empty:
                    Color.gray.opacity(0.3)
                        .overlay(ProgressView().tint(.white))
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                case .failure:
                    Color.blue.opacity(0.3)
                        .overlay(
                            VStack {
                                Image(systemName: "photo")
                                    .font(.largeTitle)
                                    .foregroundColor(.white)
                                Text("No Thumbnail")
                                    .font(.caption)
                                    .foregroundColor(.white)
                            }
                        )
                @unknown default:
                    EmptyView()
                }
            }
            
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.white.opacity(0.9))
                        .shadow(radius: 10)
                    Spacer()
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onTapGesture {
            setupPlayer()
        }
    }
    
    // MARK: - Error View
    private var videoErrorView: some View {
        ZStack {
            AsyncImage(url: URL(string: reel.thumbnail_url ?? "")) { phase in
                if case .success(let image) = phase {
                    image
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .blur(radius: 4)
                } else {
                    Color.black
                }
            }
            
            VStack(spacing: 20) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 50))
                    .foregroundColor(.yellow)
                
                Text("Video Error")
                    .font(.title2)
                    .foregroundColor(.white)
                
                Text(videoError)
                    .font(.body)
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Button("Retry") {
                    showVideoError = false
                    setupPlayer()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color.black.opacity(0.7))
            .cornerRadius(12)
            .padding(.horizontal, 40)
        }
    }
    
    // MARK: - Overlay Content
    private var overlayContentView: some View {
        VStack {
            HStack {
                Text("For You")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.5))
                    .cornerRadius(12)
                
                Spacer()
                
                if reel.ai_enhanced {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .font(.caption2)
                        Text("AI Enhanced")
                            .font(.caption2)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.purple.opacity(0.7))
                    .cornerRadius(8)
                }
                
                if reel.boost_status == "active" {
                    HStack(spacing: 4) {
                        Image(systemName: "bolt.fill")
                            .font(.caption2)
                        Text("Boosted")
                            .font(.caption2)
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.7))
                    .cornerRadius(8)
                }
            }
            .padding(.horizontal)
            .padding(.top, 60)
            
            Spacer()
            
            HStack(alignment: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        userProfileSection
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(reel.user?.displayName ?? "@utilisateur")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.white)
                        }
                    }
                    
                    Text(reel.displayCaption)
                        .font(.body)
                        .foregroundColor(.white)
                        .lineLimit(2)
                    
                    if !reel.displayHashtags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(reel.displayHashtags, id: \.self) { tag in
                                    Text("#\(tag)")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(.white.opacity(0.9))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.white.opacity(0.2))
                                        .cornerRadius(6)
                                }
                            }
                        }
                    }
                    
                    if let location = reel.location, !location.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "mappin.circle.fill")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                            Text(location)
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.7))
                        }
                    }
                }
                .padding(.leading, 16)
                .padding(.bottom, 50)
                
                Spacer()
                
                VStack(spacing: 25) {
                    actionButton(
                        icon: isLiked ? "heart.fill" : "heart",
                        count: reel.likes_count,
                        color: isLiked ? .red : .white,
                        action: toggleLike
                    )
                    
                    // ✅ BOUTON COMMENTAIRES SIMPLIFIÉ
                    actionButton(
                        icon: "message",
                        count: reel.comments_count,
                        color: .white,
                        action: {
                            print("💬 [ReelCard] Ouverture commentaires")
                            showComments = true
                        }
                    )
                    
                    actionButton(
                        icon: "cart.fill",
                        count: 0,
                        color: Color(red: 1.0, green: 0.84, blue: 0.0),
                        action: {
                            showOrderSheet = true
                        }
                    )
                    
                    actionButton(
                        icon: "arrow.rectanglepath",
                        count: reel.shares_count,
                        color: .white,
                        action: shareReel
                    )
                    
                    actionButton(
                        icon: "bolt.fill",
                        count: 0,
                        color: reel.boost_status == "active" ? .orange : .white,
                        action: {
                            showBoostView = true
                        }
                    )
                    
                    actionButton(
                        icon: isBookmarked ? "bookmark.fill" : "bookmark",
                        count: reel.save_count,
                        color: .white,
                        action: toggleBookmark
                    )
                }
                .padding(.trailing, 20)
                .padding(.bottom, 50)
            }
            .background(
                LinearGradient(
                    gradient: Gradient(colors: [.black.opacity(0.8), .clear]),
                    startPoint: .bottom,
                    endPoint: .top
                )
                .frame(height: 200),
                alignment: .bottom
            )
        }
    }
    
    private var userProfileSection: some View {
        AsyncImage(url: URL(string: reel.user?.safeProfilePicture ?? "")) { phase in
            switch phase {
            case .empty:
                Circle()
                    .fill(Color.gray.opacity(0.6))
                    .overlay(
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.5)
                    )
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                Circle()
                    .fill(LinearGradient(
                        gradient: Gradient(colors: [.blue, .purple]),
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ))
                    .overlay(
                        Image(systemName: "person.fill")
                            .foregroundColor(.white)
                            .font(.system(size: 18))
                    )
            @unknown default:
                Circle()
                    .fill(Color.gray.opacity(0.6))
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(Color.white.opacity(0.3), lineWidth: 1)
        )
        .onTapGesture {
            navigateToUserProfile()
        }
    }
    
    // MARK: - Action Button
    private func actionButton(icon: String, count: Int, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)
                
                Text(formatCount(count))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
            }
        }
    }
    
    // MARK: - Player Setup
    private func setupPlayer() {
        cleanupPlayer()
        
        let videoURLString = reel.video_url
        
        guard !videoURLString.isEmpty else {
            videoError = "Video URL is empty"
            showVideoError = true
            return
        }
        
        guard let url = URL(string: videoURLString) else {
            videoError = "Invalid video URL"
            showVideoError = true
            return
        }
        
        let playerItem = AVPlayerItem(url: url)
        let newPlayer = AVPlayer(playerItem: playerItem)
        
        newPlayer.automaticallyWaitsToMinimizeStalling = false
        playerItem.preferredForwardBufferDuration = 1.0
        
        player = newPlayer
        
        playerStatusCancellable = playerItem.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { status in
                switch status {
                case .readyToPlay:
                    self.showVideoError = false
                    if self.isActive && !self.isPlaying {
                        newPlayer.play()
                        self.isPlaying = true
                    }
                case .failed:
                    if let error = playerItem.error {
                        self.videoError = "Playback failed: \(error.localizedDescription)"
                    } else {
                        self.videoError = "Unknown playback error"
                    }
                    self.showVideoError = true
                default:
                    break
                }
            }
        
        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { _ in
            guard let player = self.player else { return }
            player.seek(to: .zero)
            if self.isActive {
                player.play()
            }
        }
    }
    
    private func cleanupPlayer() {
        player?.pause()
        player = nil
        playerStatusCancellable?.cancel()
        NotificationCenter.default.removeObserver(self)
        isPlaying = false
    }
    
    // MARK: - Actions
    private func toggleLike() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            reelViewModel.likeReelWithState(reel.reel_id)
            isLiked.toggle()
        }
    }
    
    private func toggleBookmark() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
            if isBookmarked {
                reelViewModel.unsaveReel(reel.reel_id)
            } else {
                reelViewModel.saveReel(reel.reel_id)
            }
            isBookmarked.toggle()
        }
    }
    
    private func togglePlayback() {
        guard let player = player else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            if isPlaying {
                player.pause()
                isPlaying = false
            } else {
                player.play()
                isPlaying = true
            }
        }
    }
    
    private func shareReel() {
        guard let url = URL(string: reel.video_url) else { return }
        
        let activityVC = UIActivityViewController(
            activityItems: [url, reel.caption],
            applicationActivities: nil
        )
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let rootViewController = windowScene.windows.first?.rootViewController {
            rootViewController.present(activityVC, animated: true)
        }
    }
    
    private func navigateToUserProfile() {
        guard let user = reel.user else {
            print("❌ Impossible de naviguer: utilisateur manquant")
            return
        }
        
        selectedUser = user
        showUserProfile = true
        
        print("👤 Navigation vers le profil de: \(user.username)")
    }
    
    private func formatCount(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000.0)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000.0)
        } else {
            return "\(count)"
        }
    }
}

// ✅ SUPPRIMÉES: Les anciennes méthodes loadAndShowComments() et addComment()
// Elles ne sont plus nécessaires car UnifiedCommentsView gère tout!

// MARK: - Les autres vues restent inchangées (UserProfileView, OrderSheetView, etc.)
// Je les ai omises ici pour la clarté, mais elles sont identiques à votre code original

// MARK: - User Profile View pour afficher le profil de l'utilisateur du reel
struct UserProfileView: View {
    let user: User
    @Environment(\.dismiss) private var dismiss
    @StateObject private var userReelsViewModel: UserReelsViewModel
    @State private var selectedTab = 0
    
    init(user: User) {
        self.user = user
        _userReelsViewModel = StateObject(wrappedValue: UserReelsViewModel(userId: user.id))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header fixe
                HStack {
                    Button(action: {
                        dismiss()
                    }) {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.primary)
                    }
                    
                    Spacer()
                    
                    Text(user.username)
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Spacer()
                    
                    Button(action: {
                        // Options menu
                    }) {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 20, weight: .medium))
                            .foregroundColor(.primary)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                
                // Contenu scrollable
                ScrollView {
                    VStack(spacing: 0) {
                        // Section info utilisateur
                        HStack(alignment: .top, spacing: 20) {
                            // Photo de profil
                            AsyncImage(url: URL(string: user.safeProfilePicture ?? "")) { phase in
                                switch phase {
                                case .empty:
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                        .overlay(ProgressView())
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                case .failure:
                                    Circle()
                                        .fill(LinearGradient(
                                            gradient: Gradient(colors: [.orange, .red]),
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ))
                                        .overlay(
                                            Image(systemName: "person.fill")
                                                .foregroundColor(.white)
                                                .font(.system(size: 30))
                                        )
                                @unknown default:
                                    Circle()
                                        .fill(Color.gray.opacity(0.3))
                                }
                            }
                            .frame(width: 80, height: 80)
                            .clipShape(Circle())
                            
                            // Stats
                            HStack(spacing: 20) {
                                VStack {
                                    Text("\(user.posts_count ?? 0)")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                    Text("Posts")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                
                                VStack {
                                    Text("\(user.followers_count ?? 0)")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                    Text("Followers")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                
                                VStack {
                                    Text("\(user.following_count ?? 0)")
                                        .font(.headline)
                                        .fontWeight(.bold)
                                    Text("Following")
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 16)
                        
                        // Bio et infos
                        VStack(alignment: .leading, spacing: 8) {
                            Text(user.safeFullName)
                                .font(.headline)
                                .fontWeight(.semibold)
                            
                            if let bio = user.bio, !bio.isEmpty {
                                Text(bio)
                                    .font(.subheadline)
                                    .foregroundColor(.primary)
                            }
                            
                            // Boutons d'action
                            HStack(spacing: 8) {
                                Button(action: {
                                    // Suivre
                                }) {
                                    Text("Suivre")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.blue)
                                        .cornerRadius(8)
                                }
                                
                                Button(action: {
                                    // Message
                                }) {
                                    Text("Message")
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.gray.opacity(0.2))
                                        .cornerRadius(8)
                                }
                                
                                Button(action: {
                                    // Plus d'options
                                }) {
                                    Image(systemName: "chevron.down")
                                        .font(.subheadline)
                                        .foregroundColor(.primary)
                                        .padding(8)
                                        .background(Color.gray.opacity(0.2))
                                        .clipShape(Circle())
                                }
                            }
                        }
                        .padding(.horizontal)
                        .padding(.top, 16)
                        
                        // Tabs (Reels/Likes)
                        HStack {
                            Button(action: { selectedTab = 0 }) {
                                VStack {
                                    Text("REELS")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(selectedTab == 0 ? .primary : .gray)
                                    
                                    Rectangle()
                                        .fill(selectedTab == 0 ? Color.primary : Color.clear)
                                        .frame(height: 2)
                                        .padding(.horizontal, 8)
                                }
                            }
                            
                            Button(action: { selectedTab = 1 }) {
                                VStack {
                                    Text("LIKES")
                                        .font(.caption)
                                        .fontWeight(.medium)
                                        .foregroundColor(selectedTab == 1 ? .primary : .gray)
                                    
                                    Rectangle()
                                        .fill(selectedTab == 1 ? Color.primary : Color.clear)
                                        .frame(height: 2)
                                        .padding(.horizontal, 8)
                                }
                            }
                        }
                        .padding(.top, 20)
                        
                        // Grille de reels
                        if userReelsViewModel.isLoading {
                            ProgressView()
                                .padding(.top, 50)
                        } else if userReelsViewModel.reels.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "play.square")
                                    .font(.system(size: 50))
                                    .foregroundColor(.gray)
                                Text("Aucun reel publié")
                                    .font(.headline)
                                    .foregroundColor(.gray)
                            }
                            .padding(.top, 50)
                        } else {
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
                                ForEach(userReelsViewModel.reels) { reel in
                                    AsyncImage(url: URL(string: reel.thumbnail_url ?? "")) { image in
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .aspectRatio(1, contentMode: .fit)
                                            .clipped()
                                    } placeholder: {
                                        Rectangle()
                                            .fill(Color.gray.opacity(0.3))
                                            .aspectRatio(1, contentMode: .fit)
                                            .overlay(
                                                Image(systemName: "play.fill")
                                                    .foregroundColor(.white)
                                            )
                                    }
                                    .overlay(
                                        LinearGradient(
                                            gradient: Gradient(colors: [.clear, .black.opacity(0.3)]),
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .overlay(
                                        VStack {
                                            Spacer()
                                            HStack {
                                                Image(systemName: "play.fill")
                                                    .foregroundColor(.white)
                                                    .font(.system(size: 12))
                                                Text("\(reel.views_count)")
                                                    .font(.system(size: 12, weight: .medium))
                                                    .foregroundColor(.white)
                                                Spacer()
                                            }
                                            .padding(8)
                                        }
                                    )
                                }
                            }
                            .padding(.top, 8)
                        }
                    }
                }
            }
            .background(Color(.systemBackground))
            .onAppear {
                userReelsViewModel.fetchUserReels()
            }
        }
    }
}

// MARK: - ViewModel pour les reels de l'utilisateur
class UserReelsViewModel: ObservableObject {
    @Published var reels: [Reel] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let userId: String
    private let reelService = ReelService.shared
    
    init(userId: String) {
        self.userId = userId
    }
    
    func fetchUserReels() {
        isLoading = true
        
        // Simulation - À remplacer par votre vraie API
        DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: DispatchWorkItem {
            self.isLoading = false
            
        })
    }
}

// Vue pour les statistiques
struct StatView: View {
    let count: Int
    let label: String
    
    var body: some View {
        VStack(spacing: 4) {
            Text("\(count)")
                .font(.headline)
                .fontWeight(.bold)
            
            Text(label)
                .font(.caption)
                .foregroundColor(.gray)
        }
    }
}

// MARK: - Extensions pour le modèle User
extension User {
    var safeFullName1: String {
        return full_name ?? "Utilisateur"
    }
    
    var safeProfilePicture: String? {
        guard let picture = profile_picture,
              !picture.isEmpty,
              picture != "null",
              picture != "undefined" else {
            return nil
        }
        return picture
    }
}

struct OrderSheetView: View {
    let reel: Reel
    @ObservedObject var authViewModel: AuthViewModel
    @StateObject private var orderViewModel: OrderViewModel
    @StateObject private var walletViewModel: WalletViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var quantity = 1
    @State private var customerNotes = ""
    @State private var showConfirmation = false
    @State private var isLoading = false
    @State private var showTrackingView = false
    @State private var selectedOrder: Order?
    @State private var selectedPaymentMethod = "cash"
    
    init(reel: Reel, authViewModel: AuthViewModel) {
        self.reel = reel
        self.authViewModel = authViewModel
        _orderViewModel = StateObject(wrappedValue: OrderViewModel(authViewModel: authViewModel))
        _walletViewModel = StateObject(wrappedValue: WalletViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    orderHeader
                    quantitySection
                    paymentMethodSection
                    notesSection
                    
                    if let error = orderViewModel.errorMessage {
                        errorMessageView(error)
                    }
                    
                    if orderViewModel.createOrderSuccess {
                        successMessageView
                    }
                    
                    orderButton
                }
                .padding()
            }
            .navigationTitle("Commander")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Annuler") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                walletViewModel.fetchBalance()
            }
            .alert("Confirmer la commande", isPresented: $showConfirmation) {
                Button("Annuler", role: .cancel) { }
                Button("Confirmer") {
                    confirmOrder()
                }
            } message: {
                Text("Voulez-vous confirmer cette commande ? Le restaurant sera notifié.")
            }
            .onChange(of: orderViewModel.createOrderSuccess) { success in
                if success {
                    // ✅ OUVERTURE AUTOMATIQUE DU TRACKING QUAND LA COMMANDE EST CRÉÉE
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        if let createdOrder = orderViewModel.currentOrder ?? orderViewModel.orders.first {
                            selectedOrder = createdOrder
                            showTrackingView = true
                        }
                    }
                }
            }
            .sheet(isPresented: $showTrackingView) {
                if let order = selectedOrder {
                    OrderTrackingView(order: order, authViewModel: authViewModel)
                }
            }
            .sheet(isPresented: $orderViewModel.shouldShowStripePayment) {
                StripePaymentContainerView(orderViewModel: orderViewModel)
            }
        }
    }
    
    // MARK: - UI Components
    
    private var orderHeader: some View {
        Card {
            HStack(spacing: 16) {
                AsyncImage(url: URL(string: reel.thumbnail_url ?? "")) { phase in
                    switch phase {
                    case .empty:
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .overlay(
                                ProgressView()
                                    .tint(.white)
                            )
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                            .overlay(
                                Image(systemName: "photo")
                                    .foregroundColor(.white)
                            )
                    @unknown default:
                        EmptyView()
                    }
                }
                .frame(width: 80, height: 80)
                .cornerRadius(12)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(reel.displayCaption)
                        .font(.headline)
                        .lineLimit(2)
                    
                    if let username = reel.user?.username {
                        Text("Par @\(username)")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    
                    Text("À récupérer sur place")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .fontWeight(.medium)
                }
                
                Spacer()
            }
            .padding(16)
        }
    }
    
    private var quantitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Quantité")
                .font(.headline)
                .fontWeight(.semibold)
            
            HStack {
                Button(action: {
                    if quantity > 1 { quantity -= 1 }
                }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title2)
                        .foregroundColor(quantity > 1 ? .orange : .gray)
                }
                .disabled(quantity <= 1)
                
                Text("\(quantity)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .frame(width: 40)
                
                Button(action: {
                    quantity += 1
                }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title2)
                        .foregroundColor(.orange)
                }
                
                Spacer()
                
                Text("Plat\(quantity > 1 ? "s" : "")")
                    .foregroundColor(.gray)
            }
        }
    }
    
    private var paymentMethodSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Méthode de paiement")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 8) {
                // Option Cash
                Button(action: {
                    selectedPaymentMethod = "cash"
                }) {
                    HStack {
                        Image(systemName: selectedPaymentMethod == "cash" ? "largecircle.fill.circle" : "circle")
                            .foregroundColor(.orange)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Paiement à la livraison")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Payez lorsque vous récupérez votre commande")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        Text("Cash")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.orange)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(6)
                    }
                }
                
                Divider()
                
                // Option Stripe
                Button(action: {
                    selectedPaymentMethod = "card"
                }) {
                    HStack {
                        Image(systemName: selectedPaymentMethod == "card" ? "largecircle.fill.circle" : "circle")
                            .foregroundColor(.purple)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Paiement en ligne sécurisé")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Payez maintenant par carte bancaire")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Image(systemName: "creditcard.fill")
                                .font(.caption2)
                            Text("Carte")
                                .font(.caption)
                                .fontWeight(.medium)
                                .foregroundColor(.purple)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(6)
                    }
                }
                
                Divider()
                
                // Option Wallet
                Button(action: {
                    selectedPaymentMethod = "wallet"
                }) {
                    HStack {
                        Image(systemName: selectedPaymentMethod == "wallet" ? "largecircle.fill.circle" : "circle")
                            .foregroundColor(.blue)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Paiement par portefeuille")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            Text("Solde disponible: \(String(format: "%.2f", walletViewModel.balance)) TND")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        Text("Wallet")
                            .font(.caption)
                            .fontWeight(.medium)
                            .foregroundColor(.blue)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(6)
                    }
                }
                .disabled(walletViewModel.balance <= 0)
            }
            .padding()
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
            
            // Messages d'information
            if selectedPaymentMethod == "wallet" && walletViewModel.balance <= 0 {
                Text("Solde insuffisant. Veuillez recharger votre portefeuille.")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            
            if selectedPaymentMethod == "card" {
                Text("Paiement 100% sécurisé par Stripe")
                    .font(.caption)
                    .foregroundColor(.purple)
            }
        }
    }
    
    private var notesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Instructions spéciales")
                .font(.headline)
                .fontWeight(.semibold)
            
            TextField("Allergies, préférences... (optionnel)", text: $customerNotes, axis: .vertical)
                .textFieldStyle(RoundedBorderTextFieldStyle())
                .lineLimit(1...3)
        }
    }
    
    private var orderButton: some View {
        Button(action: {
            showConfirmation = true
        }) {
            HStack {
                if isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Image(systemName: "cart.fill")
                    Text("Commander")
                        .fontWeight(.bold)
                }
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding()
            .background(isLoading ? Color.gray : Color.orange)
            .cornerRadius(12)
        }
        .disabled(isLoading || (selectedPaymentMethod == "wallet" && walletViewModel.balance <= 0))
    }
    
    private var successMessageView: some View {
        HStack {
            Image(systemName: "checkmark.circle.fill")
                .foregroundColor(.green)
            Text("Commande créée avec succès!")
                .font(.caption)
                .foregroundColor(.green)
            Spacer()
        }
        .padding()
        .background(Color.green.opacity(0.1))
        .cornerRadius(8)
    }
    
    private func errorMessageView(_ error: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.red)
            Text(error)
                .font(.caption)
                .foregroundColor(.red)
            Spacer()
            
            Button("Réessayer") {
                orderViewModel.clearMessages()
            }
            .font(.caption)
            .foregroundColor(.orange)
        }
        .padding()
        .background(Color.red.opacity(0.1))
        .cornerRadius(8)
    }
    
    // MARK: - Helper Methods
    
    private func confirmOrder() {
        print("🎯 Méthode de paiement sélectionnée: \(selectedPaymentMethod)")
        
        // Vérification solde si wallet
        if selectedPaymentMethod == "wallet" && walletViewModel.balance <= 0 {
            orderViewModel.errorMessage = "Solde insuffisant. Veuillez recharger votre portefeuille."
            return
        }
        
        // Validation de l'ID du reel
        var reelIdToSend: String = ""
        
        if !reel.reel_id.isEmpty &&
           reel.reel_id != "null" &&
           reel.reel_id != "undefined" {
            reelIdToSend = reel.reel_id
            print("✅ Utilisation de reel_id (UUID): \(reelIdToSend)")
        }
        else if !reel.id.isEmpty &&
                reel.id != "null" &&
                reel.id != "undefined" {
            reelIdToSend = reel.id
            print("⚠️ Fallback sur id (ObjectId): \(reelIdToSend)")
        }
        else {
            orderViewModel.errorMessage = "Erreur: Impossible d'identifier ce plat"
            return
        }
        
        print("🎯 ID FINAL À ENVOYER: \"\(reelIdToSend)\"")
        print("📏 Longueur: \(reelIdToSend.count) caractères")
        print("🔢 Quantité: \(quantity)")
        
        isLoading = true
        
        orderViewModel.createOrder(
            reelId: reelIdToSend,
            quantity: quantity,
            customerNotes: customerNotes.isEmpty ? nil : customerNotes,
            paymentMethod: selectedPaymentMethod
        )
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.isLoading = false
        }
    }
}

// MARK: - Helper Views

struct Card<Content: View>: View {
    let content: Content
    
    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }
    
    var body: some View {
        content
            .background(Color(.systemBackground))
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
    }
}

// MARK: - Stripe Payment Container View


    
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
              let rootViewController = windowScene.windows.first?.rootViewController else {
            return nil
        }
        return rootViewController
    }

// MARK: - Extensions pour le modèle Reel
extension Reel {
    var displayCaption1: String {
        if caption.isEmpty {
            return "Delicious food creation 🍳"
        }
        // Nettoyer la caption des doublons
        let lines = caption.components(separatedBy: "\n")
        var uniqueLines: [String] = []
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedLine.isEmpty && !uniqueLines.contains(trimmedLine) {
                uniqueLines.append(trimmedLine)
            }
        }
        return uniqueLines.joined(separator: "\n")
    }
    
    var displayHashtags1: [String] {
        return Array(hashtags.prefix(8)) // Limiter à 8 hashtags max
    }
}
