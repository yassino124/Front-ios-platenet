import Foundation
import Combine
import UIKit
import PhotosUI

class ProfileViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var userProfile: User?
    @Published var userReels: [Reel] = []
    @Published var isLoading = false
    @Published var isRefreshing = false
    @Published var isLoadingReels = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    
    // Pagination
    @Published var currentPage = 1
    @Published var hasMoreReels = true
    @Published var totalReels = 0
    
    // Stats
    @Published var followersCount: Int = 0
    @Published var followingCount: Int = 0
    @Published var postsCount: Int = 0
    @Published var likesReceived: Int = 0
    
    //private let baseURL = "http://localhost:3000"
    private let baseURL = "https://platenet-api-rsqj.onrender.com"
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Initialisation
    init() {
        print("✅ [ProfileViewModel] Initialized")
    }
    
    // MARK: - Créer la requête avec authentification
    private func createAuthenticatedRequest(url: URL, method: String = "GET", authViewModel: AuthViewModel) -> URLRequest? {
        // Récupérer le token depuis AuthViewModel
        guard let token = authViewModel.getToken() else {
            self.errorMessage = "Non authentifié"
            return nil
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        return request
    }
    
    // MARK: - Charger le profil complet
    func loadUserProfile(userId: String, authViewModel: AuthViewModel) {
        isLoading = true
        errorMessage = nil
        
        print("📥 [ProfileViewModel] Chargement du profil pour userId: \(userId)")
        
        guard let url = URL(string: "\(baseURL)/users/\(userId)/name") else {
            self.errorMessage = "URL invalide"
            self.isLoading = false
            return
        }
        
        guard let request = createAuthenticatedRequest(url: url, authViewModel: authViewModel) else {
            self.isLoading = false
            return
        }
        
        URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { output in
                guard let httpResponse = output.response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                print("📊 [ProfileViewModel] Status code: \(httpResponse.statusCode)")
                
                guard httpResponse.statusCode == 200 else {
                    throw URLError(.badServerResponse)
                }
                
                return output.data
            }
            .decode(type: UserNameResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                self?.isLoading = false
                
                switch completion {
                case .finished:
                    print("✅ [ProfileViewModel] Profil chargé avec succès")
                case .failure(let error):
                    print("❌ [ProfileViewModel] Erreur: \(error.localizedDescription)")
                    self?.errorMessage = "Erreur de chargement du profil"
                }
            }, receiveValue: { [weak self] response in
                guard let self = self else { return }
                
                if let userData = response.data {
                    // Mettre à jour les infos de base
                    if var currentUser = authViewModel.currentUser {
                        currentUser = currentUser.copyWith(
                            username: userData.username,
                            full_name: userData.full_name
                        )
                        self.userProfile = currentUser
                    }
                    
                    print("✅ [ProfileViewModel] Profil mis à jour: \(userData.username)")
                }
            })
            .store(in: &cancellables)
    }
    
    // MARK: - Charger les reels de l'utilisateur
    func loadUserReels(userId: String, authViewModel: AuthViewModel, page: Int = 1) {
        if page == 1 {
            isLoadingReels = true
            userReels.removeAll()
            currentPage = 1
            hasMoreReels = true
        }
        
        errorMessage = nil
        
        print("📥 [ProfileViewModel] Chargement des reels page \(page)")
        
        guard let url = URL(string: "\(baseURL)/users/\(userId)/reels") else {
            self.errorMessage = "URL invalide"
            self.isLoadingReels = false
            return
        }
        
        guard let request = createAuthenticatedRequest(url: url, authViewModel: authViewModel) else {
            self.isLoadingReels = false
            return
        }
        
        URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { output in
                guard let httpResponse = output.response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                print("📊 [ProfileViewModel] Reels Status: \(httpResponse.statusCode)")
                
                guard httpResponse.statusCode == 200 else {
                    throw URLError(.badServerResponse)
                }
                
                return output.data
            }
            .decode(type: UserReelsAPIResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                self?.isLoadingReels = false
                
                switch completion {
                case .finished:
                    print("✅ [ProfileViewModel] Reels chargés")
                case .failure(let error):
                    print("❌ [ProfileViewModel] Erreur reels: \(error)")
                    self?.errorMessage = "Erreur de chargement des reels"
                }
            }, receiveValue: { [weak self] response in
                guard let self = self else { return }
                
                if let data = response.data {
                    // Filtrer seulement les reels valides
                    let validReels = data.reels.filter { $0.isValidVideo }
                    
                    if page == 1 {
                        self.userReels = validReels
                    } else {
                        self.userReels.append(contentsOf: validReels)
                    }
                    
                    self.totalReels = data.total
                    self.postsCount = data.total
                    self.currentPage = page
                    
                    // Mettre à jour hasMoreReels
                    self.hasMoreReels = validReels.count >= 10
                    
                    print("✅ [ProfileViewModel] \(validReels.count) reels valides chargés, Total: \(self.totalReels)")
                }
            })
            .store(in: &cancellables)
    }
    
    // MARK: - Charger le profil complet (avec stats)
    func fetchCompleteProfile(authViewModel: AuthViewModel) {
        guard let userId = authViewModel.currentUser?.id else {
            self.errorMessage = "Non authentifié"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        print("📥 [ProfileViewModel] Chargement profil complet")
        
        guard let url = URL(string: "\(baseURL)/users/profile") else {
            self.errorMessage = "URL invalide"
            self.isLoading = false
            return
        }
        
        guard let request = createAuthenticatedRequest(url: url, authViewModel: authViewModel) else {
            self.isLoading = false
            return
        }
        
        URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { output in
                guard let httpResponse = output.response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                print("📊 [ProfileViewModel] Profile Status: \(httpResponse.statusCode)")
                
                guard httpResponse.statusCode == 200 else {
                    throw URLError(.badServerResponse)
                }
                
                return output.data
            }
            .decode(type: ProfileResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                self?.isLoading = false
                
                switch completion {
                case .finished:
                    print("✅ [ProfileViewModel] Profil complet chargé")
                case .failure(let error):
                    print("❌ [ProfileViewModel] Erreur: \(error)")
                    self?.errorMessage = "Erreur de chargement"
                }
            }, receiveValue: { [weak self] response in
                guard let self = self else { return }
                
                if let user = response.data {
                    self.userProfile = user
                    authViewModel.currentUser = user
                    
                    // Mettre à jour les stats
                    self.followersCount = user.followers_count ?? 0
                    self.followingCount = user.following_count ?? 0
                    self.postsCount = user.posts_count ?? 0
                    self.likesReceived = user.likes_received ?? 0
                    
                    print("✅ [ProfileViewModel] Stats: Followers=\(self.followersCount), Posts=\(self.postsCount)")
                    
                    // Charger les reels après avoir chargé le profil
                    self.loadUserReels(userId: userId, authViewModel: authViewModel)
                }
            })
            .store(in: &cancellables)
    }
    
    // MARK: - Rafraîchir le profil
    func refreshProfile(authViewModel: AuthViewModel) {
        guard let userId = authViewModel.currentUser?.id else { return }
        
        isRefreshing = true
        
        print("🔄 [ProfileViewModel] Rafraîchissement du profil")
        
        // Charger le profil complet
        fetchCompleteProfile(authViewModel: authViewModel)
        
        // Attendre un peu avant de désactiver le spinner
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.isRefreshing = false
        }
    }
    
    // MARK: - Charger plus de reels (pagination)
    func loadMoreReels(authViewModel: AuthViewModel) {
        guard hasMoreReels,
              !isLoadingReels,
              let userId = authViewModel.currentUser?.id else {
            return
        }
        
        let nextPage = currentPage + 1
        loadUserReels(userId: userId, authViewModel: authViewModel, page: nextPage)
    }
    
    // MARK: - Mettre à jour les stats après une action
    func updateStatsAfterLike(reelId: String, isLiked: Bool) {
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            if isLiked {
                userReels[index].likes_count += 1
            } else {
                userReels[index].likes_count = max(0, userReels[index].likes_count - 1)
            }
            
            print("✅ [ProfileViewModel] Stats reel mis à jour: \(userReels[index].likes_count) likes")
        }
    }
    
    func updateStatsAfterComment(reelId: String) {
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            userReels[index].comments_count += 1
            print("✅ [ProfileViewModel] Commentaire ajouté: \(userReels[index].comments_count) comments")
        }
    }
    
    func updateStatsAfterShare(reelId: String) {
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            userReels[index].shares_count += 1
            print("✅ [ProfileViewModel] Partage ajouté: \(userReels[index].shares_count) shares")
        }
    }
    
    // MARK: - Supprimer un reel
    func deleteReel(reelId: String, authViewModel: AuthViewModel, completion: @escaping (Bool) -> Void) {
        print("🗑️ [ProfileViewModel] Suppression du reel: \(reelId)")
        
        guard let url = URL(string: "\(baseURL)/reels/\(reelId)") else {
            self.errorMessage = "URL invalide"
            completion(false)
            return
        }
        
        guard let request = createAuthenticatedRequest(url: url, method: "DELETE", authViewModel: authViewModel) else {
            completion(false)
            return
        }
        
        URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { output in
                guard let httpResponse = output.response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                print("📊 [ProfileViewModel] Delete Status: \(httpResponse.statusCode)")
                
                return httpResponse.statusCode == 200
            }
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completionResult in
                switch completionResult {
                case .finished:
                    print("✅ [ProfileViewModel] Reel supprimé")
                case .failure(let error):
                    print("❌ [ProfileViewModel] Erreur suppression: \(error)")
                    self?.errorMessage = "Erreur de suppression"
                    completion(false)
                }
            }, receiveValue: { [weak self] success in
                if success {
                    // Retirer le reel de la liste
                    self?.userReels.removeAll { $0.reel_id == reelId }
                    self?.totalReels -= 1
                    self?.postsCount -= 1
                    self?.successMessage = "Reel supprimé avec succès"
                    completion(true)
                } else {
                    completion(false)
                }
            })
            .store(in: &cancellables)
    }
    
    // MARK: - Helper Methods
    func formatCount(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000.0)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000.0)
        } else {
            return "\(count)"
        }
    }
    
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
}

// MARK: - Response Models

struct UserNameResponse: Codable {
    let statusCode: Int
    let message: String
    let data: UserNameData?
}

struct UserNameData: Codable {
    let user_id: String
    let username: String
    let full_name: String?
}

struct UserReelsAPIResponse: Codable {
    let statusCode: Int
    let message: String
    let data: UserReelsData?
}

struct UserReelsData: Codable {
    let user: UserBasicInfo
    let total: Int
    let reels: [Reel]
}

struct UserBasicInfo: Codable {
    let user_id: String
    let username: String
    let full_name: String?
}

struct ProfileResponse: Codable {
    let statusCode: Int
    let message: String
    let data: User?
}
