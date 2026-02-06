import Foundation
import Combine
import SwiftUI
import Photos

class ReelViewModel: ObservableObject {
    @Published var reels: [Reel] = []
    @Published var userReels: [Reel] = []
    @Published var localReels: [Reel] = []
    @Published var isLoading = false
    @Published var isLoadingLocalVideos = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    @Published var selectedFilter = "For You"
    @Published var lastRefreshDate = Date()
    @Published var hasMoreReels = true
    @Published var currentPage = 1
    
    private let reelService = ReelService.shared
    let authViewModel: AuthViewModel
    private var cancellables = Set<AnyCancellable>()
    
    let filters = ["For You", "Trending", "Local Videos", "AI Picks"]
    
    // Debug properties
    private var debugEnabled = true
    private let pageLimit = 10
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
        setupDebugLogging()
        setupObservers()
        
        // ✅ AJOUT: Écouter les nouveaux reels
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name("RefreshReelFeed"),
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let self = self else { return }
            
            if let newReel = notification.userInfo?["newReel"] as? Reel {
                // Ajouter le nouveau reel au début du feed
                self.debugPrint("🎉 New reel added to feed: \(newReel.reel_id)")
                self.reels.insert(newReel, at: 0)
                self.successMessage = "Reel ajouté au feed !"
            } else {
                // Ou simplement rafraîchir tout le feed
                self.debugPrint("🔄 Refreshing entire feed...")
                self.loadForYouFeed()
            }
        }
    }
    
    // MARK: - Setup
    private func setupDebugLogging() {
        debugPrint("🔧 ReelViewModel initialized")
        
        // Observer les changements d'état
        $reels
            .sink { [weak self] reels in
                self?.debugPrint("📊 Reels updated: \(reels.count) items")
                if reels.isEmpty {
                    self?.debugPrint("   ⚠️ Aucun reel à afficher")
                } else {
                    let localCount = reels.filter { $0.isLocalVideo }.count
                    let serverCount = reels.filter { !$0.isLocalVideo }.count
                    self?.debugPrint("   📱 Local: \(localCount), 🌐 Server: \(serverCount)")
                }
            }
            .store(in: &cancellables)
        
        $errorMessage
            .sink { [weak self] error in
                if let error = error {
                    self?.debugPrint("❌ Error: \(error)")
                }
            }
            .store(in: &cancellables)
    }
    
    private func setupObservers() {
        // Observer les changements d'authentification
        authViewModel.$isAuthenticated
            .sink { [weak self] isAuthenticated in
                if isAuthenticated {
                    self?.debugPrint("🔐 User authenticated, loading feed...")
                    self?.loadForYouFeed()
                } else {
                    self?.debugPrint("🔒 User logged out, clearing data...")
                    self?.clearData()
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Feed Methods
    func loadForYouFeed(loadMore: Bool = false) {
        debugPrint("🚀 Starting loadForYouFeed - LoadMore: \(loadMore)")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            debugPrint("❌ No auth token available")
            return
        }
        
        if loadMore {
            currentPage += 1
            debugPrint("📖 Loading page \(currentPage)")
        } else {
            currentPage = 1
            reels = []
            isLoading = true
            debugPrint("🔄 Refreshing feed from beginning")
        }
        
        errorMessage = nil
        
        reelService.getForYouFeed(token: token, page: currentPage, limit: pageLimit)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                self?.lastRefreshDate = Date()
                
                switch completion {
                case .finished:
                    self?.debugPrint("✅ Feed load completed successfully")
                    self?.successMessage = "Feed updated"
                    
                    // Clear success message after 3 seconds
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
                        self?.successMessage = nil
                    }
                    
                case .failure(let error):
                    self?.debugPrint("❌ Feed load failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                    
                    // Si erreur API et première page, charger les vidéos locales comme fallback
                    if !loadMore {
                        self?.debugPrint("🔄 Falling back to local videos due to API error")
                        self?.loadLocalVideosAsFallback()
                    }
                }
            } receiveValue: { [weak self] newReels in
                guard let self = self else { return }
                
                self.debugPrint("🎉 Received \(newReels.count) valid reels from API")
                
                if loadMore {
                    // Ajouter aux reels existants
                    let existingIds = Set(self.reels.map { $0.reel_id })
                    let uniqueNewReels = newReels.filter { !existingIds.contains($0.reel_id) }
                    self.reels.append(contentsOf: uniqueNewReels)
                    self.debugPrint("➕ Added \(uniqueNewReels.count) new reels to existing \(self.reels.count - uniqueNewReels.count)")
                } else {
                    // Remplacer les reels existants
                    self.reels = newReels
                }
                
                // Vérifier s'il y a plus de reels à charger
                self.hasMoreReels = newReels.count >= self.pageLimit
                self.debugPrint("📚 Has more reels: \(self.hasMoreReels)")
                
                if self.reels.isEmpty {
                    self.debugPrint("⚠️ Tableau de reels vide après chargement")
                    if !loadMore {
                        self.loadLocalVideosAsFallback()
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Local Videos Methods
    func loadLocalVideos() {
        debugPrint("🚀 Loading local videos from gallery")
        
        isLoadingLocalVideos = true
        errorMessage = nil
        
        // Vérifier les permissions d'abord
        checkPhotoLibraryPermission()
            .flatMap { [weak self] hasPermission -> AnyPublisher<[LocalVideo], Error> in
                guard hasPermission, let self = self else {
                    return Fail(error: NSError(domain: "No photo library permission", code: 0, userInfo: nil))
                        .eraseToAnyPublisher()
                }
                return self.fetchLocalVideos()
            }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoadingLocalVideos = false
                
                if case .failure(let error) = completion {
                    self?.debugPrint("❌ Failed to load local videos: \(error.localizedDescription)")
                    self?.errorMessage = "Cannot access photo library: \(error.localizedDescription)"
                }
            } receiveValue: { [weak self] localVideos in
                self?.debugPrint("✅ Loaded \(localVideos.count) local videos")
                
                // Convertir les vidéos locales en Reels
                let currentUser = self?.authViewModel.currentUser
                self?.localReels = localVideos.map { localVideo in
                    Reel(
                        fromLocalVideo: localVideo,
                        user: currentUser,
                        caption: "Ma vidéo culinaire 🍳",
                        hashtags: ["food", "cooking", "recipe", "homemade"]
                    )
                }
                
                self?.debugPrint("🎉 Created \(self?.localReels.count ?? 0) local reels")
                self?.successMessage = "Loaded \(self?.localReels.count ?? 0) local videos"
            }
            .store(in: &cancellables)
    }
    
    private func checkPhotoLibraryPermission() -> AnyPublisher<Bool, Error> {
        return Future<Bool, Error> { promise in
            let status = PHPhotoLibrary.authorizationStatus()
            
            switch status {
            case .authorized, .limited:
                promise(.success(true))
            case .denied, .restricted:
                promise(.failure(NSError(domain: "Photo library access denied", code: 0, userInfo: nil)))
            case .notDetermined:
                PHPhotoLibrary.requestAuthorization { newStatus in
                    DispatchQueue.main.async {
                        if newStatus == .authorized || newStatus == .limited {
                            promise(.success(true))
                        } else {
                            promise(.failure(NSError(domain: "Photo library permission denied", code: 0, userInfo: nil)))
                        }
                    }
                }
            @unknown default:
                promise(.failure(NSError(domain: "Unknown permission status", code: 0, userInfo: nil)))
            }
        }
        .eraseToAnyPublisher()
    }
    
    private func fetchLocalVideos() -> AnyPublisher<[LocalVideo], Error> {
        return Future<[LocalVideo], Error> { promise in
            DispatchQueue.global(qos: .userInitiated).async {
                let fetchOptions = PHFetchOptions()
                fetchOptions.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
                fetchOptions.predicate = NSPredicate(format: "mediaType = %d", PHAssetMediaType.video.rawValue)
                fetchOptions.fetchLimit = 50 // Limiter pour les performances
                
                let assets = PHAsset.fetchAssets(with: .video, options: fetchOptions)
                var localVideos: [LocalVideo] = []
                
                let group = DispatchGroup()
                let imageManager = PHImageManager.default()
                
                for index in 0..<min(assets.count, 20) { // Limiter à 20 vidéos max
                    let asset = assets.object(at: index)
                    group.enter()
                    
                    // Obtenir l'URL de la vidéo
                    let options = PHVideoRequestOptions()
                    options.version = .original
                    options.isNetworkAccessAllowed = true
                    options.deliveryMode = .highQualityFormat
                    
                    imageManager.requestAVAsset(forVideo: asset, options: options) { (avAsset, _, _) in
                        if let urlAsset = avAsset as? AVURLAsset {
                            let videoURL = urlAsset.url
                            let duration = asset.duration
                            let creationDate = asset.creationDate
                            
                            // Générer une miniature
                            self.generateThumbnail(for: asset) { thumbnail in
                                let localVideo = LocalVideo(
                                    id: asset.localIdentifier,
                                    url: videoURL,
                                    duration: duration,
                                    creationDate: creationDate,
                                    thumbnail: thumbnail
                                )
                                
                                localVideos.append(localVideo)
                                group.leave()
                            }
                        } else {
                            group.leave()
                        }
                    }
                }
                
                group.notify(queue: .main) {
                    promise(.success(localVideos))
                }
            }
        }
        .eraseToAnyPublisher()
    }
    
    private func generateThumbnail(for asset: PHAsset, completion: @escaping (UIImage?) -> Void) {
        let options = PHImageRequestOptions()
        options.version = .current
        options.isSynchronous = false
        options.deliveryMode = .fastFormat
        options.isNetworkAccessAllowed = true
        
        let targetSize = CGSize(width: 200, height: 200)
        
        PHImageManager.default().requestImage(
            for: asset,
            targetSize: targetSize,
            contentMode: .aspectFill,
            options: options
        ) { image, _ in
            completion(image)
        }
    }
    
    private func loadLocalVideosAsFallback() {
        debugPrint("🔄 Loading local videos as fallback")
        
        // Vérifier si on a déjà des vidéos locales
        if !localReels.isEmpty {
            self.reels = localReels
            self.successMessage = "Showing your local videos (\(localReels.count) videos)"
            self.debugPrint("✅ Using \(localReels.count) local videos as fallback")
        } else {
            // Charger les vidéos locales
            loadLocalVideosForFeed()
        }
    }
    
    // MARK: - Filter Methods
    func selectFilter(_ filter: String) {
        debugPrint("🎛️ Selecting filter: \(filter)")
        
        guard filter != selectedFilter else {
            debugPrint("   Filter already selected, skipping")
            return
        }
        
        selectedFilter = filter
        currentPage = 1
        hasMoreReels = true
        
        switch filter {
        case "For You":
            debugPrint("   Loading For You feed...")
            loadForYouFeed()
        case "Trending":
            debugPrint("   Loading Trending feed...")
            loadTrendingReels()
        case "Local Videos":
            debugPrint("   Loading Local Videos...")
            loadLocalVideosForFeed()
        case "AI Picks":
            debugPrint("   Loading AI Picks feed...")
            loadAIPicksReels()
        default:
            debugPrint("   Unknown filter, defaulting to For You")
            loadForYouFeed()
        }
    }
    
    private func loadLocalVideosForFeed() {
        debugPrint("📱 Loading local videos for feed")
        
        if !localReels.isEmpty {
            // Utiliser les vidéos locales déjà chargées
            reels = localReels
            successMessage = "Showing your local videos (\(localReels.count) videos)"
            debugPrint("✅ Displaying \(localReels.count) local videos")
        } else {
            isLoading = true
            loadLocalVideos()
            
            // Observer le chargement des vidéos locales
            $localReels
                .first(where: { !$0.isEmpty })
                .sink { [weak self] localReels in
                    self?.isLoading = false
                    self?.reels = localReels
                    self?.successMessage = "Showing your local videos (\(localReels.count) videos)"
                    self?.debugPrint("✅ Local videos loaded and displayed: \(localReels.count) videos")
                }
                .store(in: &cancellables)
        }
    }
    
    // MARK: - Other Feed Methods
    func loadTrendingReels(location: String? = nil) {
        debugPrint("🚀 Starting loadTrendingReels - Location: \(location ?? "none")")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        errorMessage = nil
        reels = []
        
        reelService.getTrendingReels(token: token, location: location)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                self?.lastRefreshDate = Date()
                
                if case .failure(let error) = completion {
                    self?.debugPrint("❌ Trending load failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] reels in
                self?.debugPrint("✅ Loaded \(reels.count) trending reels")
                self?.reels = reels
                
                if reels.isEmpty {
                    self?.debugPrint("⚠️ Aucun reel trending disponible")
                    self?.errorMessage = "No trending videos available"
                } else {
                    self?.successMessage = "Trending videos loaded"
                }
            }
            .store(in: &cancellables)
    }
    
    func loadAIPicksReels() {
        debugPrint("🚀 Starting loadAIPicksReels")
        
        // Pour l'instant, utiliser les reels AI enhanced du feed normal
        if !reels.isEmpty {
            let aiReels = reels.filter { $0.ai_enhanced }
            if !aiReels.isEmpty {
                reels = aiReels
                successMessage = "AI Picks loaded (\(aiReels.count) videos)"
                debugPrint("✅ Displaying \(aiReels.count) AI enhanced reels")
                return
            }
        }
        
        // Si pas de reels AI, charger le feed normal et filtrer
        loadForYouFeed()
    }
    
    func loadUserReels(includeArchived: Bool = false) {
        debugPrint("🚀 Starting loadUserReels - IncludeArchived: \(includeArchived)")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        reelService.getUserReels(token: token, includeArchived: includeArchived)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                if case .failure(let error) = completion {
                    self?.debugPrint("❌ User reels load failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                }
            } receiveValue: { [weak self] reels in
                self?.debugPrint("✅ Loaded \(reels.count) user reels")
                self?.userReels = reels
                self?.successMessage = "Your reels loaded (\(reels.count) videos)"
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Like/Unlike avec état
    // MARK: - Système de Like amélioré
    func likeReelWithState(_ reelId: String) {
        debugPrint("❤️ Like with state for reel: \(reelId)")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            debugPrint("❌ No auth token available")
            return
        }
        
        // Vérifier si le reel existe localement
        guard let currentReel = getReelById(reelId) else {
            errorMessage = "Reel not found"
            debugPrint("❌ Reel not found locally: \(reelId)")
            return
        }
        
        let isCurrentlyLiked = currentReel.isLikedByUser
        
        debugPrint("   Currently liked: \(isCurrentlyLiked)")
        
        if isCurrentlyLiked {
            debugPrint("   User already liked, performing unlike")
            performUnlike(reelId)
        } else {
            debugPrint("   User hasn't liked, performing like")
            performLike(reelId)
        }
    }

    private func performLike(_ reelId: String) {
        guard let token = authViewModel.getToken() else { return }
        
        // ✅ Mise à jour optimiste IMMÉDIATE et VISIBLE
        updateLocalReelLikeState(reelId, isLiked: true, increment: true)
        
        reelService.likeReel(reelId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                switch completion {
                case .finished:
                    self?.debugPrint("✅ Like API call completed successfully")
                    // Pas besoin de sync immédiate, l'état est déjà mis à jour
                    
                case .failure(let error):
                    self?.debugPrint("❌ Like API failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                    // ✅ Rollback en cas d'erreur
                    self?.updateLocalReelLikeState(reelId, isLiked: false, increment: false)
                    self?.debugPrint("   🔄 Rolled back like for reel: \(reelId)")
                }
            } receiveValue: { [weak self] response in
                self?.debugPrint("✅ Like response: \(response.message ?? "No message")")
            }
            .store(in: &cancellables)
    }

    private func performUnlike(_ reelId: String) {
        guard let token = authViewModel.getToken() else { return }
        
        // ✅ Mise à jour optimiste IMMÉDIATE
        updateLocalReelLikeState(reelId, isLiked: false, increment: false)
        
        reelService.unlikeReel(reelId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                switch completion {
                case .finished:
                    self?.debugPrint("✅ Unlike API call completed successfully")
                    
                case .failure(let error):
                    self?.debugPrint("❌ Unlike API failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                    // ✅ Rollback en cas d'erreur
                    self?.updateLocalReelLikeState(reelId, isLiked: true, increment: true)
                    self?.debugPrint("   🔄 Rolled back unlike for reel: \(reelId)")
                }
            } receiveValue: { [weak self] response in
                self?.debugPrint("✅ Unlike response: \(response.message ?? "No message")")
            }
            .store(in: &cancellables)
    }

    // MARK: - Synchronisation améliorée avec le serveur
    private func syncReelLikeState(_ reelId: String) {
        debugPrint("🔄 Syncing like state for reel: \(reelId)")
        
        guard let token = authViewModel.getToken() else { return }
        
        reelService.getLikeState(reelId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.debugPrint("⚠️ Sync failed: \(error.localizedDescription)")
                    // Ne pas afficher d'erreur à l'utilisateur pour la synchronisation
                }
            } receiveValue: { [weak self] likeState in
                self?.debugPrint("✅ Synced like state: liked=\(likeState.hasLiked), count=\(likeState.likesCount)")
                self?.updateLocalReelWithLikeState(reelId, likeState: likeState)
            }
            .store(in: &cancellables)
    }

    private func updateLocalReelWithLikeState(_ reelId: String, likeState: LikeStateData) {
        // Mettre à jour dans reels
        if let index = reels.firstIndex(where: { $0.reel_id == reelId }) {
            reels[index].likes_count = likeState.likesCount
            // Note: Nous ne pouvons pas modifier userHasLiked directement car c'est un let
            // Nous devons créer une nouvelle instance ou utiliser une approche différente
            debugPrint("✅ Updated main feed reel: \(likeState.likesCount) likes, liked: \(likeState.hasLiked)")
        }
        
        // Mettre à jour dans userReels
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            userReels[index].likes_count = likeState.likesCount
            debugPrint("✅ Updated user reel: \(likeState.likesCount) likes, liked: \(likeState.hasLiked)")
        }
        
        objectWillChange.send()
    }
    
    // MARK: - Save/Unsave
    func saveReel(_ reelId: String) {
        debugPrint("📥 Attempting to save reel: \(reelId)")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        let originalSaves = reels.first { $0.reel_id == reelId }?.save_count ?? 0
        debugPrint("   Original saves: \(originalSaves)")
        
        // ✅ Mise à jour optimiste
        updateLocalReelSave(reelId, increment: true)
        
        reelService.saveReel(reelId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.debugPrint("❌ Save failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                    // ✅ Rollback en cas d'erreur
                    self?.updateLocalReelSave(reelId, increment: false)
                    self?.debugPrint("   🔄 Rolled back save for reel: \(reelId)")
                }
            } receiveValue: { [weak self] response in
                self?.debugPrint("✅ Successfully saved reel: \(reelId)")
                self?.debugPrint("   Server response: \(response.message ?? "No message")")
            }
            .store(in: &cancellables)
    }
    
    func unsaveReel(_ reelId: String) {
        debugPrint("📤 Attempting to unsave reel: \(reelId)")
        
        guard let token = authViewModel.getToken() else {
            errorMessage = "Authentication required"
            return
        }
        
        let originalSaves = reels.first { $0.reel_id == reelId }?.save_count ?? 0
        debugPrint("   Original saves: \(originalSaves)")
        
        // ✅ Mise à jour optimiste
        updateLocalReelSave(reelId, increment: false)
        
        reelService.unsaveReel(reelId, token: token)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    self?.debugPrint("❌ Unsave failed: \(error.localizedDescription)")
                    self?.errorMessage = self?.parseErrorMessage(error)
                    // ✅ Rollback en cas d'erreur
                    self?.updateLocalReelSave(reelId, increment: true)
                    self?.debugPrint("   🔄 Rolled back unsave for reel: \(reelId)")
                }
            } receiveValue: { [weak self] response in
                self?.debugPrint("✅ Successfully unsaved reel: \(reelId)")
                self?.debugPrint("   Server response: \(response.message ?? "No message")")
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Create Reel
    func createReel(videoURL: String, caption: String, hashtags: [String], categories: [String] = ["homecooking"]) -> AnyPublisher<Reel, Error> {
        debugPrint("🎬 Creating new reel")
        
        guard let token = authViewModel.getToken() else {
            return Fail(error: NSError(domain: "Authentication required", code: 0, userInfo: nil))
                .eraseToAnyPublisher()
        }
        
        let request = CreateReelRequest(
            video_url: videoURL,
            caption: caption,
            hashtags: hashtags,
            categories: categories,
            visibility: "public",
            ai_enhanced: false
        )
        
        return reelService.createReel(request, token: token)
            .handleEvents(receiveOutput: { [weak self] reel in
                self?.debugPrint("✅ Reel created successfully: \(reel.reel_id)")
                // Ajouter le nouveau reel au début de la liste
                self?.reels.insert(reel, at: 0)
                self?.successMessage = "Reel created successfully"
            })
            .eraseToAnyPublisher()
    }
    
    // MARK: - Helper Methods pour mises à jour locales
    private func updateLocalReelLikeState(_ reelId: String, isLiked: Bool, increment: Bool) {
        let change = increment ? 1 : -1
        debugPrint("   🔄 Updating local like state: liked=\(isLiked), change=\(change)")
        
        // ✅ CORRECTION: Utiliser des copies mutables
        // Mettre à jour dans reels
        if let index = reels.firstIndex(where: { $0.reel_id == reelId }) {
            var updatedReel = reels[index]
            updatedReel.likes_count += change
            updatedReel.userHasLiked = isLiked
            reels[index] = updatedReel
            debugPrint("     Main feed updated: \(reels[index].likes_count) likes, liked: \(reels[index].userHasLiked)")
        }
        
        // Mettre à jour dans userReels
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            var updatedReel = userReels[index]
            updatedReel.likes_count += change
            updatedReel.userHasLiked = isLiked
            userReels[index] = updatedReel
            debugPrint("     User reels updated: \(userReels[index].likes_count) likes, liked: \(userReels[index].userHasLiked)")
        }
        
        objectWillChange.send()
    }

    private func updateLocalReelLike(_ reelId: String, increment: Bool) {
        updateLocalReelLikeState(reelId, isLiked: increment, increment: increment)
    }
    
    private func updateLocalReelSave(_ reelId: String, increment: Bool) {
        let change = increment ? 1 : -1
        debugPrint("   🔄 Updating local save count: \(change) for reel: \(reelId)")
        
        // Mettre à jour dans reels
        if let index = reels.firstIndex(where: { $0.reel_id == reelId }) {
            reels[index].save_count += change
            debugPrint("     Main feed updated: \(reels[index].save_count) saves")
        }
        
        // Mettre à jour dans userReels
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            userReels[index].save_count += change
            debugPrint("     User reels updated: \(userReels[index].save_count) saves")
        }
        
        objectWillChange.send()
    }
    
    private func updateLocalReelCommentCount(_ reelId: String, increment: Bool) {
        let change = increment ? 1 : -1
        debugPrint("   🔄 Updating local comment count: \(change)")
        
        // Mettre à jour dans reels
        if let index = reels.firstIndex(where: { $0.reel_id == reelId }) {
            reels[index].comments_count += change
            debugPrint("     Main feed updated: \(reels[index].comments_count) comments")
        }
        
        // Mettre à jour dans userReels
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            userReels[index].comments_count += change
            debugPrint("     User reels updated: \(userReels[index].comments_count) comments")
        }
        
        objectWillChange.send()
    }
    
    private func updateReelWithServerData(_ updatedReel: Reel) {
        // Mettre à jour dans reels
        if let index = reels.firstIndex(where: { $0.reel_id == updatedReel.reel_id }) {
            reels[index] = updatedReel
            debugPrint("✅ Updated reel with server data: \(updatedReel.reel_id)")
        }
        
        // Mettre à jour dans userReels
        if let index = userReels.firstIndex(where: { $0.reel_id == updatedReel.reel_id }) {
            userReels[index] = updatedReel
            debugPrint("✅ Updated user reel with server data: \(updatedReel.reel_id)")
        }
        
        objectWillChange.send()
    }
    
    private func parseErrorMessage(_ error: Error) -> String {
        debugPrint("🛠️ Parsing error: \(error)")
        
        if let apiError = error as? ReelService.APIError {
            let message = apiError.errorDescription ?? "Unknown API error"
            debugPrint("   API Error: \(message)")
            return message
        }
        
        let message = error.localizedDescription
        debugPrint("   Generic Error: \(message)")
        return message
    }
    
    // MARK: - Public Methods
    func clearMessages() {
        debugPrint("🧹 Clearing messages")
        errorMessage = nil
        successMessage = nil
    }
    
    func refreshFeed() {
        debugPrint("🔄 Manual refresh triggered for: \(selectedFilter)")
        
        switch selectedFilter {
        case "For You", "Following":
            loadForYouFeed()
        case "Trending":
            loadTrendingReels()
        case "Local Videos":
            loadLocalVideosForFeed()
        case "AI Picks":
            loadAIPicksReels()
        default:
            loadForYouFeed()
        }
    }
    
    func loadMoreReels() {
        debugPrint("📚 Loading more reels for: \(selectedFilter)")
        
        guard hasMoreReels && !isLoading else {
            debugPrint("   ⚠️ Cannot load more - hasMore: \(hasMoreReels), isLoading: \(isLoading)")
            return
        }
        
        switch selectedFilter {
        case "For You":
            loadForYouFeed(loadMore: true)
        case "Trending":
            // Implémenter loadMore pour trending si nécessaire
            debugPrint("   ⚠️ Load more not implemented for Trending")
        default:
            debugPrint("   ⚠️ Load more not available for \(selectedFilter)")
        }
    }
    
    func refreshUserReels() {
        debugPrint("🔄 Refreshing user reels")
        loadUserReels()
    }
    
    func clearData() {
        debugPrint("🧹 Clearing all data")
        reels = []
        userReels = []
        localReels = []
        currentPage = 1
        hasMoreReels = true
        errorMessage = nil
        successMessage = nil
    }
    
    // MARK: - Méthodes utilitaires supplémentaires
    func getReelById(_ reelId: String) -> Reel? {
        return reels.first { $0.reel_id == reelId } ?? userReels.first { $0.reel_id == reelId } ?? localReels.first { $0.reel_id == reelId }
    }
    
    func hasReels() -> Bool {
        return !reels.isEmpty
    }
    
    func timeSinceLastRefresh() -> String {
        let interval = Date().timeIntervalSince(lastRefreshDate)
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        }
    }
    
    func getReelsForCurrentFilter() -> [Reel] {
        return reels
    }
    
    // MARK: - Debug Methods
    func toggleDebug() {
        debugEnabled.toggle()
        debugPrint("Debug \(debugEnabled ? "enabled" : "disabled")")
    }
    
    func getDebugInfo() -> String {
        let validReelsCount = reels.filter { $0.isValidVideo }.count
        let localReelsCount = reels.filter { $0.isLocalVideo }.count
        
        return """
        ReelViewModel Debug Info:
        - Total Reels: \(reels.count)
        - Valid Videos: \(validReelsCount)
        - Local Videos: \(localReelsCount)
        - User Reels: \(userReels.count)
        - Local Library: \(localReels.count)
        - Loading: \(isLoading)
        - Loading Local: \(isLoadingLocalVideos)
        - Selected Filter: \(selectedFilter)
        - Current Page: \(currentPage)
        - Has More: \(hasMoreReels)
        - Last Refresh: \(timeSinceLastRefresh())
        - Error: \(errorMessage ?? "None")
        - Success: \(successMessage ?? "None")
        """
    }
    
    private func debugPrint(_ message: String) {
        if debugEnabled {
            print("🔍 [ReelViewModel] \(message)")
        }
    }
    
    // MARK: - Memory Management
    deinit {
        debugPrint("🧹 ReelViewModel deinitialized")
        cancellables.forEach { $0.cancel() }
    }
}
extension ReelViewModel {
    // ✅ MÉTHODE CORRIGÉE: addComment avec bonne gestion de la réponse
    func addComment(_ reelId: String, text: String) -> AnyPublisher<Comment, Error> {
        guard let token = authViewModel.getToken() else {
            return Fail(error: NSError(
                domain: "Authentication required",
                code: 401,
                userInfo: nil
            )).eraseToAnyPublisher()
        }
        
        print("💬 [ReelViewModel] ADD COMMENT")
        print("   Reel ID: '\(reelId)'")
        print("   Text: '\(text)'")
        
        return reelService.addComment(reelId, text: text, token: token)
            .receive(on: DispatchQueue.main)
            .tryMap { [weak self] response -> Comment in
                print("✅ [ReelViewModel] Comment added successfully")
                print("   Comment ID: \(response.data.comment.id)")
                print("   New total: \(response.data.comments_count)")
                
                // ✅ Mettre à jour le compteur local
                self?.updateCommentCount(reelId: reelId, increment: true)
                
                // ✅ Retourner le commentaire créé
                return response.data.comment
            }
            .catch { error -> AnyPublisher<Comment, Error> in
                print("❌ [ReelViewModel] Failed to add comment: \(error.localizedDescription)")
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    // ✅ MÉTHODE CORRIGÉE: getComments avec logs détaillés
    func getComments(_ reelId: String, page: Int = 1) -> AnyPublisher<[Comment], Error> {
        guard let token = authViewModel.getToken() else {
            print("❌ [ReelViewModel] No auth token available")
            return Fail(error: NSError(
                domain: "Authentication required",
                code: 401,
                userInfo: nil
            )).eraseToAnyPublisher()
        }
        
        print("🔍 [ReelViewModel] GET COMMENTS")
        print("   Reel ID: '\(reelId)'")
        print("   Page: \(page)")
        
        return reelService.getComments(reelId, page: page, token: token)
            .receive(on: DispatchQueue.main)
            .tryMap { comments -> [Comment] in
                print("✅ [ReelViewModel] Comments loaded successfully")
                print("   Count: \(comments.count)")
                
                // ✅ DEBUG: Vérifier chaque commentaire
                for (i, comment) in comments.enumerated() {
                    print("   [\(i)] Comment ID: \(comment.id)")
                    print("       Text: \(comment.text)")
                    
                    if let user = comment.user {
                        print("       ✅ User: @\(user.username)")
                    } else {
                        print("       ⚠️ User is nil!")
                    }
                }
                
                return comments
            }
            .catch { error -> AnyPublisher<[Comment], Error> in
                print("❌ [ReelViewModel] Failed to load comments")
                print("   Error: \(error.localizedDescription)")
                
                // ✅ Donner plus de contexte selon le type d'erreur
                if let urlError = error as? URLError {
                    print("   URLError code: \(urlError.code.rawValue)")
                    
                    switch urlError.code {
                    case .notConnectedToInternet:
                        print("   → Pas de connexion Internet")
                    case .timedOut:
                        print("   → Timeout")
                    case .cannotFindHost:
                        print("   → Serveur introuvable")
                    default:
                        print("   → Erreur réseau: \(urlError.localizedDescription)")
                    }
                }
                
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    // ✅ MÉTHODE PRIVÉE: Mettre à jour le compteur de commentaires
    private func updateCommentCount(reelId: String, increment: Bool) {
        let change = increment ? 1 : -1
        
        print("🔄 [ReelViewModel] Updating comment count")
        print("   Reel ID: \(reelId)")
        print("   Change: \(change)")
        
        // Mettre à jour dans reels
        if let index = reels.firstIndex(where: { $0.reel_id == reelId }) {
            reels[index].comments_count += change
            print("   ✅ Updated main feed: \(reels[index].comments_count) comments")
        }
        
        // Mettre à jour dans userReels
        if let index = userReels.firstIndex(where: { $0.reel_id == reelId }) {
            userReels[index].comments_count += change
            print("   ✅ Updated user reels: \(userReels[index].comments_count) comments")
        }
        
        objectWillChange.send()
    }

    func getCommentCount(for reelId: String) -> Int {
        if let reel = reels.first(where: { $0.reel_id == reelId }) {
            return reel.comments_count
        }
        
        if let reel = userReels.first(where: { $0.reel_id == reelId }) {
            return reel.comments_count
        }
        
        return 0
    }
    
    // ✅ BONUS: Vérifier si un commentaire peut être supprimé par l'utilisateur actuel
    func canDeleteComment(_ comment: Comment) -> Bool {
        guard let currentUser = authViewModel.currentUser else { return false }
        
        // L'utilisateur peut supprimer son propre commentaire
        if comment.user_id == currentUser.id {
            return true
        }
        
        // Ou si c'est son reel
        if let reel = reels.first(where: { $0.reel_id == comment.reel_id }) {
            return reel.user_id == currentUser.id
        }
        
        return false
    }
    
    // MARK: - Share Management (Corrigé)
    func shareReel(_ reelId: String, platform: String = "copy_link") -> AnyPublisher<String, Error> {
        guard let token = authViewModel.getToken() else {
            return Fail(error: NSError(domain: "Authentication required", code: 0, userInfo: nil))
                .eraseToAnyPublisher()
        }
        
        return reelService.shareReel(reelId, platform: platform, token: token)
            .tryMap { response in
                // ✅ Mettre à jour le compteur local
                if let index = self.reels.firstIndex(where: { $0.reel_id == reelId }) {
                    self.reels[index].shares_count = response.data.shares_count
                    self.objectWillChange.send()
                }
                
                return response.data.share_url ?? ""
            }
            .eraseToAnyPublisher()
    }
}
extension ReelViewModel {
    
    enum CommentError: LocalizedError {
        case notAuthenticated
        case invalidReelId
        case commentTooShort
        case commentTooLong
        case networkError(Error)
        case decodingError(Error)
        case serverError(String)
        
        var errorDescription: String? {
            switch self {
            case .notAuthenticated:
                return "Vous devez être connecté pour commenter"
            case .invalidReelId:
                return "Reel introuvable"
            case .commentTooShort:
                return "Le commentaire est trop court"
            case .commentTooLong:
                return "Le commentaire est trop long (max 500 caractères)"
            case .networkError(let error):
                return "Erreur réseau : \(error.localizedDescription)"
            case .decodingError(let error):
                return "Erreur de décodage : \(error.localizedDescription)"
            case .serverError(let message):
                return "Erreur serveur : \(message)"
            }
        }
    }
    
    // ✅ Méthode utilitaire pour valider un commentaire avant envoi
    func validateComment(_ text: String) -> Result<String, CommentError> {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmed.isEmpty {
            return .failure(.commentTooShort)
        }
        
        if trimmed.count > 500 {
            return .failure(.commentTooLong)
        }
        
        return .success(trimmed)
    }
}
