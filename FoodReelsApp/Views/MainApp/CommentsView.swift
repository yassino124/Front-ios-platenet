// MARK: - CommentsViewModel - VERSION ULTRA-CORRIGÉE

import SwiftUI
import Combine

class CommentsViewModel: ObservableObject {
    @Published var comments: [Comment] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isPosting = false
    
    private let reelId: String
    private let reelViewModel: ReelViewModel
    private var cancellables = Set<AnyCancellable>()
    
    init(reelId: String, reelViewModel: ReelViewModel) {
        self.reelId = reelId
        self.reelViewModel = reelViewModel
        
        print("💬 [CommentsVM] ========== INIT ==========")
        print("💬 [CommentsVM] Reel ID: '\(reelId)'")
        print("💬 [CommentsVM] Reel ID length: \(reelId.count)")
        print("💬 [CommentsVM] Reel ID type: \(type(of: reelId))")
    }
    
    // ✅ MÉTHODE CORRIGÉE: loadComments
    func loadComments() {
        print("💬 [CommentsVM] ========== LOAD COMMENTS ==========")
        print("💬 [CommentsVM] Reel ID: '\(reelId)'")
        
        isLoading = true
        errorMessage = nil
        
        print("💬 [CommentsVM] Calling reelViewModel.getComments...")
        
        // ✅ CORRECTION: getComments retourne maintenant [Comment] directement
        reelViewModel.getComments(reelId, page: 1)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                print("💬 [CommentsVM] ========== COMPLETION ==========")
                
                self?.isLoading = false
                
                switch completion {
                case .finished:
                    print("💬 [CommentsVM] ✅ Load completed successfully")
                    
                case .failure(let error):
                    print("💬 [CommentsVM] ❌ ERREUR:")
                    print("   Type: \(type(of: error))")
                    print("   Description: \(error.localizedDescription)")
                    
                    // ✅ Analyse détaillée de l'erreur
                    if let decodingError = error as? DecodingError {
                        print("   🔍 DecodingError détecté:")
                        self?.handleDecodingError(decodingError)
                    } else if let urlError = error as? URLError {
                        print("   🔍 URLError détecté:")
                        print("      Code: \(urlError.code.rawValue)")
                        print("      Description: \(urlError.localizedDescription)")
                        
                        switch urlError.code {
                        case .notConnectedToInternet:
                            self?.errorMessage = "Pas de connexion Internet"
                        case .timedOut:
                            self?.errorMessage = "Le serveur ne répond pas"
                        case .cannotFindHost:
                            self?.errorMessage = "Serveur introuvable"
                        default:
                            self?.errorMessage = "Erreur réseau : \(urlError.localizedDescription)"
                        }
                    } else {
                        self?.errorMessage = error.localizedDescription
                    }
                }
            } receiveValue: { [weak self] loadedComments in
                print("💬 [CommentsVM] ========== RECEIVE VALUE ==========")
                print("💬 [CommentsVM] Received \(loadedComments.count) comments")
                
                // ✅ DEBUG ULTRA-DÉTAILLÉ
                for (i, comment) in loadedComments.enumerated() {
                    print("   [\(i)] ================================")
                    print("       ID: \(comment.id)")
                    print("       Text: '\(comment.text)' (length: \(comment.text.count))")
                    print("       User ID: \(comment.user_id)")
                    print("       Reel ID: \(comment.reel_id)")
                    print("       Created: \(comment.created_at)")
                    print("       Likes: \(comment.likes_count)")
                    print("       Has liked: \(comment.user_has_liked)")
                    
                    // ✅ VÉRIFICATION CRITIQUE du user object
                    if let user = comment.user {
                        print("       ✅ User object PRÉSENT:")
                        print("          User ID: \(user.user_id)")
                        print("          Username: @\(user.username)")
                        print("          Full name: \(user.full_name ?? "nil")")
                        print("          Profile pic: \(user.profile_picture ?? "nil")")
                        print("          Safe profile pic: \(user.safeProfilePicture ?? "nil")")
                    } else {
                        print("       ❌ USER OBJECT IS NIL!")
                        print("       ⚠️ Backend n'a pas populé le user!")
                    }
                    
                    // ✅ Vérifier les computed properties
                    print("       Display username: @\(comment.displayUsername)")
                    print("       Display full name: \(comment.displayFullName)")
                    print("       Display profile pic: \(comment.displayProfilePicture ?? "nil")")
                    print("       Time ago: \(comment.timeAgo)")
                    
                    // ✅ Vérifier les replies
                    if let replies = comment.replies, !replies.isEmpty {
                        print("       💬 Replies: \(replies.count)")
                        for (j, reply) in replies.enumerated() {
                            print("          [\(j)] Reply ID: \(reply.id)")
                            print("              Text: '\(reply.text)'")
                            print("              User: @\(reply.user?.username ?? "nil")")
                        }
                    } else {
                        print("       💬 No replies")
                    }
                }
                
                // ✅ Assigner les commentaires
                self?.comments = loadedComments
                print("💬 [CommentsVM] ✅ Comments assignés: \(self?.comments.count ?? 0)")
                
                // ✅ Vérifier que l'assignation a fonctionné
                if let commentsCount = self?.comments.count, commentsCount > 0 {
                    print("💬 [CommentsVM] ✅ State updated successfully with \(commentsCount) comments")
                } else {
                    print("💬 [CommentsVM] ⚠️ State is empty after assignment!")
                }
            }
            .store(in: &cancellables)
    }
    
    // ✅ MÉTHODE CORRIGÉE: addComment
    func addComment(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmed.isEmpty else {
            print("💬 [CommentsVM] ⚠️ Text is empty, skipping")
            return
        }
        
        print("💬 [CommentsVM] ========== ADD COMMENT ==========")
        print("💬 [CommentsVM] Reel ID: '\(reelId)'")
        print("💬 [CommentsVM] Text: '\(trimmed)' (length: \(trimmed.count))")
        
        // ✅ Valider le commentaire avant envoi
        switch reelViewModel.validateComment(trimmed) {
        case .success(let validText):
            print("💬 [CommentsVM] ✅ Comment validated")
            isPosting = true
            errorMessage = nil
            
            reelViewModel.addComment(reelId, text: validText)
                .receive(on: DispatchQueue.main)
                .sink { [weak self] completion in
                    print("💬 [CommentsVM] ========== ADD COMPLETION ==========")
                    
                    self?.isPosting = false
                    
                    switch completion {
                    case .finished:
                        print("💬 [CommentsVM] ✅ Add completed successfully")
                        
                    case .failure(let error):
                        print("💬 [CommentsVM] ❌ ADD ERREUR:")
                        print("   Type: \(type(of: error))")
                        print("   Description: \(error.localizedDescription)")
                        
                        self?.errorMessage = "Erreur lors de l'ajout du commentaire: \(error.localizedDescription)"
                    }
                } receiveValue: { [weak self] newComment in
                    print("💬 [CommentsVM] ========== NEW COMMENT RECEIVED ==========")
                    print("   ID: \(newComment.id)")
                    print("   Text: '\(newComment.text)'")
                    print("   User ID: \(newComment.user_id)")
                    
                    // ✅ VÉRIFICATION CRITIQUE du user object
                    if let user = newComment.user {
                        print("   ✅ User object présent:")
                        print("      Username: @\(user.username)")
                        print("      Full name: \(user.full_name ?? "nil")")
                    } else {
                        print("   ❌ USER OBJECT IS NIL dans le nouveau commentaire!")
                    }
                    
                    // ✅ Insérer au début de la liste
                    self?.comments.insert(newComment, at: 0)
                    print("💬 [CommentsVM] ✅ Total comments: \(self?.comments.count ?? 0)")
                    
                    // ✅ Vérifier que l'insertion a fonctionné
                    if let firstComment = self?.comments.first {
                        print("💬 [CommentsVM] ✅ First comment after insert: \(firstComment.id)")
                    } else {
                        print("💬 [CommentsVM] ⚠️ First comment is nil after insert!")
                    }
                }
                .store(in: &cancellables)
            
        case .failure(let error):
            print("💬 [CommentsVM] ❌ Validation error: \(error.localizedDescription)")
            errorMessage = error.localizedDescription
        }
    }
    
    // ✅ MÉTHODE: Refresh manuel
    func refresh() {
        print("💬 [CommentsVM] 🔄 Manual refresh triggered")
        loadComments()
    }
    
    // ✅ MÉTHODE PRIVÉE: Gérer les erreurs de décodage
    private func handleDecodingError(_ error: DecodingError) {
        switch error {
        case .keyNotFound(let key, let context):
            print("      Key not found: \(key.stringValue)")
            print("      Context: \(context.debugDescription)")
            print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: " → "))")
            errorMessage = "Champ manquant: \(key.stringValue)"
            
        case .typeMismatch(let type, let context):
            print("      Type mismatch: Expected \(type)")
            print("      Context: \(context.debugDescription)")
            print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: " → "))")
            errorMessage = "Format de données incorrect"
            
        case .valueNotFound(let type, let context):
            print("      Value not found: \(type)")
            print("      Context: \(context.debugDescription)")
            print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: " → "))")
            errorMessage = "Valeur manquante dans la réponse"
            
        case .dataCorrupted(let context):
            print("      Data corrupted")
            print("      Context: \(context.debugDescription)")
            print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: " → "))")
            errorMessage = "Données corrompues"
            
        @unknown default:
            print("      Unknown decoding error")
            errorMessage = "Erreur de décodage inconnue"
        }
    }
    
    // ✅ MÉTHODE: Obtenir le nombre de commentaires
    var commentCount: Int {
        return comments.count
    }
    
    // ✅ MÉTHODE: Vérifier si les commentaires sont vides
    var hasComments: Bool {
        return !comments.isEmpty
    }
    
    deinit {
        print("💬 [CommentsVM] 🧹 Deinit - Cleaning up")
        cancellables.forEach { $0.cancel() }
    }
}

// MARK: - Vue Principale des Commentaires (INCHANGÉE)
struct UnifiedCommentsView: View {
    let reel: Reel
    @StateObject private var viewModel: CommentsViewModel
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var authViewModel: AuthViewModel
    
    @State private var newCommentText = ""
    @FocusState private var isTextFieldFocused: Bool
    
    init(reel: Reel, reelViewModel: ReelViewModel) {
        print("🎬 [UnifiedCommentsView] Init pour reel: \(reel.reel_id)")
        
        self.reel = reel
        _viewModel = StateObject(wrappedValue: CommentsViewModel(
            reelId: reel.reel_id,
            reelViewModel: reelViewModel
        ))
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                headerView
                contentView
                commentInputView
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarHidden(true)
            .onAppear {
                print("🎬 [UnifiedCommentsView] OnAppear - Loading comments...")
                viewModel.loadComments()
            }
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Commentaires")
                    .font(.headline)
                    .fontWeight(.semibold)
                
                if !viewModel.comments.isEmpty {
                    Text("\(viewModel.comments.count) commentaire\(viewModel.comments.count > 1 ? "s" : "")")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            Button(action: {
                print("🎬 [UnifiedCommentsView] Fermeture")
                dismiss()
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundColor(.gray)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 16)
        .background(Color(.systemBackground))
        .overlay(
            Divider()
                .frame(height: 1)
                .background(Color(.separator)),
            alignment: .bottom
        )
    }
    
    // MARK: - Content
    private var contentView: some View {
        Group {
            if viewModel.isLoading {
                loadingView
            } else if let error = viewModel.errorMessage {
                errorView(error)
            } else if viewModel.comments.isEmpty {
                emptyStateView
            } else {
                commentsList
            }
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.2)
            
            Text("Chargement des commentaires...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxHeight: .infinity)
    }
    
    private func errorView(_ error: String) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 50))
                .foregroundColor(.orange)
            
            Text("Erreur")
                .font(.headline)
            
            Text(error)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Réessayer") {
                print("🎬 [UnifiedCommentsView] Retry button tapped")
                viewModel.loadComments()
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .frame(maxHeight: .infinity)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "message")
                .font(.system(size: 70))
                .foregroundColor(.gray.opacity(0.4))
            
            VStack(spacing: 8) {
                Text("Aucun commentaire")
                    .font(.title3)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Text("Soyez le premier à commenter !")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxHeight: .infinity)
    }
    
    private var commentsList: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                ForEach(viewModel.comments) { comment in
                    CommentRowView(
                        comment: comment,
                        currentUserId: authViewModel.currentUser?.id ?? ""
                    )
                    .padding(.horizontal)
                    .padding(.vertical, 12)
                    
                    if comment.id != viewModel.comments.last?.id {
                        Divider()
                            .padding(.leading, 64)
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .refreshable {
            print("🎬 [UnifiedCommentsView] Pull to refresh")
            viewModel.refresh()
        }
    }
    
    // MARK: - Input
    private var commentInputView: some View {
        VStack(spacing: 0) {
            Divider()
            
            HStack(alignment: .bottom, spacing: 12) {
                if let user = authViewModel.currentUser {
                    UserAvatar(user: user, size: 36)
                }
                
                TextField("Ajouter un commentaire...", text: $newCommentText, axis: .vertical)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color(.systemGray6))
                    .cornerRadius(20)
                    .lineLimit(1...4)
                    .focused($isTextFieldFocused)
                
                Button(action: sendComment) {
                    if viewModel.isPosting {
                        ProgressView()
                            .tint(.blue)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 32))
                            .foregroundColor(canSend ? .blue : .gray)
                    }
                }
                .disabled(!canSend || viewModel.isPosting)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color(.systemBackground))
        }
    }
    
    private var canSend: Bool {
        !newCommentText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    private func sendComment() {
        let text = newCommentText
        
        print("🎬 [UnifiedCommentsView] Send comment: '\(text)'")
        
        newCommentText = ""
        isTextFieldFocused = false
        
        viewModel.addComment(text)
    }
}

// MARK: - Comment Row View (INCHANGÉE mais avec logs)
struct CommentRowView: View {
    let comment: Comment
    let currentUserId: String
    
    @State private var isLiked = false
    @State private var likeCount: Int
    @State private var showReplies = false
    
    init(comment: Comment, currentUserId: String) {
        self.comment = comment
        self.currentUserId = currentUserId
        _isLiked = State(initialValue: comment.user_has_liked)
        _likeCount = State(initialValue: comment.likes_count)
        
        // ✅ LOG à la création
        print("💬 [CommentRow] Init pour comment: \(comment.id)")
        print("   Username: @\(comment.displayUsername)")
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 12) {
                UserAvatar(
                    username: comment.displayUsername,
                    profilePicture: comment.displayProfilePicture,
                    size: 40
                )
                
                VStack(alignment: .leading, spacing: 6) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("@\(comment.displayUsername)")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        
                        Text(comment.text)
                            .font(.body)
                            .foregroundColor(.primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    HStack(spacing: 16) {
                        Text(comment.timeAgo)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        if likeCount > 0 {
                            Text("\(likeCount) j'aime")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        
                        Button("Répondre") {
                            print("💬 [CommentRow] Reply tapped")
                        }
                        .font(.caption)
                        .foregroundColor(.blue)
                    }
                }
                
                Spacer(minLength: 8)
                
                Button(action: toggleLike) {
                    Image(systemName: isLiked ? "heart.fill" : "heart")
                        .foregroundColor(isLiked ? .red : .gray)
                        .font(.system(size: 16))
                }
                .buttonStyle(PlainButtonStyle())
            }
            
            if let replies = comment.replies, !replies.isEmpty {
                Button(action: { showReplies.toggle() }) {
                    HStack(spacing: 4) {
                        Image(systemName: showReplies ? "chevron.up" : "chevron.down")
                            .font(.caption)
                        Text("\(replies.count) réponse\(replies.count > 1 ? "s" : "")")
                            .font(.caption)
                            .fontWeight(.medium)
                    }
                    .foregroundColor(.blue)
                }
                .padding(.leading, 52)
                
                if showReplies {
                    ForEach(replies) { reply in
                        ReplyRowView(reply: reply, currentUserId: currentUserId)
                            .padding(.leading, 52)
                    }
                }
            }
        }
    }
    
    private func toggleLike() {
        withAnimation(.spring(response: 0.2)) {
            isLiked.toggle()
            likeCount += isLiked ? 1 : -1
        }
    }
}

// MARK: - Reply Row View (INCHANGÉE)
struct ReplyRowView: View {
    let reply: Reply
    let currentUserId: String
    
    @State private var isLiked = false
    @State private var likeCount: Int
    
    init(reply: Reply, currentUserId: String) {
        self.reply = reply
        self.currentUserId = currentUserId
        _isLiked = State(initialValue: false)
        _likeCount = State(initialValue: reply.likes_count)
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            UserAvatar(
                username: reply.user?.username ?? "user",
                profilePicture: reply.user?.safeProfilePicture,
                size: 32
            )
            
            VStack(alignment: .leading, spacing: 4) {
                Text("@\(reply.user?.username ?? "user")")
                    .font(.caption)
                    .fontWeight(.semibold)
                
                Text(reply.text)
                    .font(.subheadline)
                    .foregroundColor(.primary)
                
                HStack(spacing: 12) {
                    Text(timeAgo(from: reply.created_at))
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    if likeCount > 0 {
                        Text("\(likeCount) j'aime")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            Button(action: toggleLike) {
                Image(systemName: isLiked ? "heart.fill" : "heart")
                    .foregroundColor(isLiked ? .red : .gray)
                    .font(.system(size: 14))
            }
        }
        .padding(.vertical, 4)
    }
    
    private func toggleLike() {
        withAnimation(.spring(response: 0.2)) {
            isLiked.toggle()
            likeCount += isLiked ? 1 : -1
        }
    }
    
    private func timeAgo(from date: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - User Avatar Component (INCHANGÉE)
struct UserAvatar: View {
    let username: String?
    let profilePicture: String?
    let size: CGFloat
    
    init(username: String? = nil, profilePicture: String? = nil, size: CGFloat) {
        self.username = username
        self.profilePicture = profilePicture
        self.size = size
    }
    
    init(user: User, size: CGFloat) {
        self.username = user.username
        self.profilePicture = user.safeProfilePicture
        self.size = size
    }
    
    var body: some View {
        Group {
            if let profilePicture = profilePicture,
               let url = URL(string: profilePicture) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        loadingPlaceholder
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        defaultAvatar
                    @unknown default:
                        defaultAvatar
                    }
                }
            } else {
                defaultAvatar
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay(
            Circle()
                .stroke(Color(.separator), lineWidth: 0.5)
        )
    }
    
    private var loadingPlaceholder: some View {
        Circle()
            .fill(Color.gray.opacity(0.2))
            .overlay(
                ProgressView()
                    .tint(.gray)
                    .scaleEffect(0.6)
            )
    }
    
    private var defaultAvatar: some View {
        Circle()
            .fill(
                LinearGradient(
                    gradient: Gradient(colors: [.blue, .purple]),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .overlay(
                Group {
                    if let username = username, let firstLetter = username.first {
                        Text(String(firstLetter).uppercased())
                            .font(.system(size: size * 0.4, weight: .semibold))
                            .foregroundColor(.white)
                    } else {
                        Image(systemName: "person.fill")
                            .font(.system(size: size * 0.4))
                            .foregroundColor(.white)
                    }
                }
            )
    }
}
