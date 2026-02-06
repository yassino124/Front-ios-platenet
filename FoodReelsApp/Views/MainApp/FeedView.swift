import SwiftUI
import Combine
import AVKit

struct FeedView: View {
    @StateObject private var reelViewModel: ReelViewModel
    @State private var currentIndex = 0
    @State private var isRefreshing = false
    @EnvironmentObject var authViewModel: AuthViewModel
    
    // Pour le swipe vertical
    @State private var offset: CGFloat = 0
    
    // ✅ CORRECTION: États pour les commentaires simplifiés
    @State private var showingComments = false
    @State private var selectedReelForComments: Reel?
    @State private var comments: [Comment] = []
    @State private var isLoadingComments = false
    
    
    init(authViewModel: AuthViewModel) {
        _reelViewModel = StateObject(wrappedValue: ReelViewModel(authViewModel: authViewModel))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Filter Bar
            filterBar
            
            // Reels Content avec swipe vertical TikTok
            reelsVerticalContent
        }
        .background(Color.black)
        .onAppear {
            loadInitialData()
        }
        .refreshable {
            await refreshFeed()
        }
        .alert("Error", isPresented: .constant(reelViewModel.errorMessage != nil)) {
            Button("OK") {
                reelViewModel.clearMessages()
            }
            Button("Retry") {
                reelViewModel.loadForYouFeed()
            }
        } message: {
            Text(reelViewModel.errorMessage ?? "Unknown error")
        }
        .sheet(isPresented: $showingComments) {
            if let reel = selectedReelForComments {
                CommentsView(
                    reel: reel,
                    comments: $comments,
                    isLoading: $isLoadingComments,
                    onAddComment: { text in
                        addComment(to: reel.reel_id, text: text)
                    }
                )
                .environmentObject(authViewModel)
                .onAppear {
                    // ✅ RECHARGER les commentaires à chaque ouverture
                    print("💬 [FeedView] CommentsView opened - Reloading comments")
                    loadComments(for: reel.reel_id)
                }
            }
        }
    }
    
    // MARK: - Reels Content avec Swipe Vertical TikTok
    private var reelsVerticalContent: some View {
        GeometryReader { geometry in
            ZStack {
                if reelViewModel.isLoading && reelViewModel.reels.isEmpty {
                    loadingView
                        .frame(height: geometry.size.height)
                } else if reelViewModel.reels.isEmpty {
                    emptyStateView
                        .frame(height: geometry.size.height)
                } else {
                    // Afficher seulement les vidéos nécessaires pour la performance
                    ForEach(Array(reelViewModel.reels.enumerated()), id: \.element.reel_id) { index, reel in
                        // Charger seulement la vidéo actuelle et la suivante
                        if index >= max(0, currentIndex - 1) && index <= min(reelViewModel.reels.count - 1, currentIndex + 1) {
                            ReelCard(
                                reel: reel,
                                reelViewModel: reelViewModel,
                                isActive: index == currentIndex
                            )
                            .frame(
                                width: geometry.size.width,
                                height: geometry.size.height
                            )
                            .offset(y: CGFloat(index - currentIndex) * geometry.size.height)
                            .offset(y: offset)
                        }
                    }
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: currentIndex)
                    .animation(.interactiveSpring(response: 0.3, dampingFraction: 0.8), value: offset)
                    .gesture(
                        DragGesture()
                            .onChanged { value in
                                offset = value.translation.height
                            }
                            .onEnded { value in
                                let screenHeight = geometry.size.height
                                let threshold: CGFloat = screenHeight * 0.15
                                
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    if value.translation.height < -threshold && currentIndex < reelViewModel.reels.count - 1 {
                                        currentIndex += 1
                                        print("⬆️ Swipe up - Next video: \(currentIndex)")
                                    } else if value.translation.height > threshold && currentIndex > 0 {
                                        currentIndex -= 1
                                        print("⬇️ Swipe down - Previous video: \(currentIndex)")
                                    }
                                    offset = 0
                                }
                            }
                    )
                }
            }
        }
        .ignoresSafeArea()
    }
    
    // MARK: - View Components
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
                .tint(.white)
            
            Text("Loading reels...")
                .foregroundColor(.white)
                .font(.headline)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "video.slash")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No Reels Available")
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.white)
            
            Button("Refresh Feed") {
                reelViewModel.loadForYouFeed()
            }
            .buttonStyle(.bordered)
            .foregroundColor(.white)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(reelViewModel.filters, id: \.self) { filter in
                    FilterButton(
                        title: filter,
                        isSelected: reelViewModel.selectedFilter == filter
                    ) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            reelViewModel.selectFilter(filter)
                            currentIndex = 0
                        }
                    }
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 12)
        .background(Color.black)
    }
    
    // MARK: - Comment Methods (CORRIGÉ)
    
    private func showComments(for reel: Reel) {
        print("💬 Affichage des commentaires pour reel: \(reel.reel_id)")
        selectedReelForComments = reel
        isLoadingComments = true
        showingComments = true
        
        // Charger les commentaires
        var commentCancellable: AnyCancellable?
        
        commentCancellable = reelViewModel.getComments(reel.reel_id)
            .sink { completion in
                isLoadingComments = false
                commentCancellable?.cancel()
                if case .failure(let error) = completion {
                    print("❌ Error loading comments: \(error)")
                }
            } receiveValue: { loadedComments in
                print("✅ Commentaires chargés: \(loadedComments.count)")
                comments = loadedComments
            }
    }
    
    private func addComment(to reelId: String, text: String) {
        print("💬 [FeedView] Ajout commentaire: \(text)")
        
        var commentCancellable: AnyCancellable?
        
        commentCancellable = reelViewModel.addComment(reelId, text: text)
            .sink { completion in
                commentCancellable?.cancel()
                
                if case .failure(let error) = completion {
                    print("❌ [FeedView] Erreur ajout: \(error)")
                }
            } receiveValue: { newComment in
                print("✅ [FeedView] Commentaire ajouté")
                print("   User: \(newComment.user?.username ?? "nil")")
                
                // ✅ Insérer au début
                comments.insert(newComment, at: 0)
                print("✅ [FeedView] Total: \(comments.count)")
            }
    }
    private func loadComments(for reelId: String) {
        print("💬 [FeedView] Chargement des commentaires pour: \(reelId)")
        isLoadingComments = true
        comments = []  // ✅ Réinitialiser avant de charger
        
        var commentCancellable: AnyCancellable?
        
        commentCancellable = reelViewModel.getComments(reelId)
            .sink { completion in
                isLoadingComments = false
                commentCancellable?.cancel()
                
                if case .failure(let error) = completion {
                    print("❌ [FeedView] Erreur: \(error)")
                }
            } receiveValue: { loadedComments in
                print("✅ [FeedView] \(loadedComments.count) commentaires chargés")
                
                // ✅ DEBUG
                for (i, comment) in loadedComments.enumerated() {
                    print("   [\(i)] @\(comment.user?.username ?? "nil") - \(comment.text)")
                }
                
                comments = loadedComments
            }
    }
    // MARK: - Methods
    
    private func loadInitialData() {
        if reelViewModel.reels.isEmpty {
            reelViewModel.loadForYouFeed()
        }
    }
    
    private func refreshFeed() async {
        isRefreshing = true
        reelViewModel.refreshFeed()
        currentIndex = 0
        try? await Task.sleep(nanoseconds: 500_000_000)
        isRefreshing = false
    }
}

// FilterButton
struct FilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundColor(isSelected ? .white : .gray)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? Color.white.opacity(0.2) : Color.clear)
                .cornerRadius(20)
        }
    }
}

// MARK: - Comments View (VERSION COMPLÈTE ET CORRIGÉE)
struct CommentsView: View {
    let reel: Reel
    @Binding var comments: [Comment]
    @Binding var isLoading: Bool
    let onAddComment: (String) -> Void
    
    @State private var newCommentText = ""
    @State private var isPosting = false
    @State private var showingError = false
    @State private var errorMessage = ""
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("Commentaires")
                        .font(.headline)
                        .fontWeight(.semibold)
                    
                    Spacer()
                    
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.gray)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(Color(.systemBackground))
                
                if isLoading {
                    loadingView
                } else if comments.isEmpty {
                    emptyStateView
                } else {
                    commentsList
                }
                
                commentInputView
            }
            .background(Color(.systemGroupedBackground))
            .alert("Erreur", isPresented: $showingError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(errorMessage)
            }
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.2)
                .padding(.top, 100)
            
            Text("Chargement des commentaires...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxHeight: .infinity)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            
            Image(systemName: "message")
                .font(.system(size: 70))
                .foregroundColor(.gray.opacity(0.5))
            
            Text("Aucun commentaire")
                .font(.title3)
                .fontWeight(.medium)
                .foregroundColor(.primary)
            
            Text("Soyez le premier à commenter !")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Spacer()
        }
        .frame(maxHeight: .infinity)
    }
    
    private var commentsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(comments) { comment in
                    CommentRow(
                        comment: comment,
                        currentUserId: authViewModel.currentUser?.id ?? ""
                    )
                    .padding(.horizontal)
                    .padding(.vertical, 8)
                    
                    Divider()
                        .padding(.leading, 52)
                }
            }
            .padding(.vertical, 8)
        }
        .refreshable {
            // Refresh des commentaires
        }
    }
    
    private var commentInputView: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(alignment: .bottom, spacing: 12) {
                TextField("Ajouter un commentaire...", text: $newCommentText, axis: .vertical)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(.systemGray6))
                    .cornerRadius(20)
                    .lineLimit(1...3)
                
                Button(action: {
                    postComment()
                }) {
                    if isPosting {
                        ProgressView()
                            .tint(.blue)
                    } else {
                        Text("Envoyer")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(newCommentText.trimmed.isEmpty ? .gray : .blue)
                    }
                }
                .disabled(newCommentText.trimmed.isEmpty || isPosting)
                .padding(.trailing, 4)
            }
            .padding(.horizontal)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }
    
    private func postComment() {
        let trimmedText = newCommentText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedText.isEmpty else { return }
        
        print("📤 Envoi du commentaire: \(trimmedText)")
        isPosting = true
        
        // Appeler la fonction callback
        onAddComment(trimmedText)
        
        // Nettoyer le champ et arrêter le loading après un délai
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            newCommentText = ""
            isPosting = false
        }
    }
}

// Extension pour vérifier si une chaîne est vide
extension String {
    var trimmed: String {
        return self.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Comment Row
struct CommentRow: View {
    let comment: Comment
    let currentUserId: String
    
    @State private var isLiked = false
    @State private var likeCount: Int
    
    init(comment: Comment, currentUserId: String) {
        self.comment = comment
        self.currentUserId = currentUserId
        _isLiked = State(initialValue: comment.user_has_liked)
        _likeCount = State(initialValue: comment.likes_count)
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Photo de profil
            profileImage
            
            // Contenu du commentaire
            VStack(alignment: .leading, spacing: 4) {
                Text("@\(comment.displayUsername)")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(comment.text)
                    .font(.body)
                    .foregroundColor(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                
                commentMetadata
            }
            
            Spacer()
            
            likeButton
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
    }
    
    private var profileImage: some View {
        Group {
            if let profilePictureURL = comment.displayProfilePicture,
               let url = URL(string: profilePictureURL) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        Circle()
                            .fill(Color.gray.opacity(0.3))
                            .overlay(ProgressView().tint(.white).scaleEffect(0.6))
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        defaultProfileImage
                    @unknown default:
                        defaultProfileImage
                    }
                }
            } else {
                defaultProfileImage
            }
        }
        .frame(width: 40, height: 40)
        .clipShape(Circle())
    }
    
    private var defaultProfileImage: some View {
        Circle()
            .fill(LinearGradient(
                gradient: Gradient(colors: [.blue, .purple]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))
            .overlay(
                Image(systemName: "person.fill")
                    .foregroundColor(.white)
                    .font(.system(size: 16))
            )
    }
    
    private var commentMetadata: some View {
        HStack(spacing: 12) {
            Text(comment.timeAgo)
                .font(.caption)
                .foregroundColor(.secondary)
            
            if likeCount > 0 {
                Text("\(likeCount) j'aime")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Button("Répondre") { }
                .font(.caption)
                .foregroundColor(.blue)
        }
    }
    
    private var likeButton: some View {
        Button(action: { toggleLike() }) {
            Image(systemName: isLiked ? "heart.fill" : "heart")
                .foregroundColor(isLiked ? .red : .gray)
                .font(.system(size: 14))
        }
    }
    
    private func toggleLike() {
        withAnimation(.spring(response: 0.2)) {
            if isLiked {
                likeCount -= 1
            } else {
                likeCount += 1
            }
            isLiked.toggle()
        }
    }
}
