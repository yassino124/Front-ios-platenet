// CreateReelViewModel.swift - REMPLACER COMPLÈTEMENT

import Foundation
import SwiftUI
import Combine

class CreateReelViewModel: ObservableObject {
    // MARK: - Published Properties
    @Published var selectedEnhancement = "Vivid"
    @Published var isAISuggestionsEnabled = true
    @Published var selectedMusic = "Original"
    @Published var isLoading = false
    @Published var reelCreationSuccess = false
    @Published var errorMessage: String?
    @Published var showErrorAlert = false
    @Published var caption: String = ""
    @Published var selectedHashtags: [String] = []
    @Published var selectedCategories: [CuisineCategory] = []
    @Published var location: String = ""
    @Published var showVideoPicker = false
    @Published var selectedVideoURL: URL?
    @Published var isUploading = false
    @Published var uploadProgress: Double = 0.0
    
    // ✅ NOUVEAU: Propriétés de modération
    @Published var moderationRejected = false
    @Published var moderationReason: String?
    @Published var moderationConfidence: Int = 0
    @Published var moderationIsFoodRelated: Bool = false
    @Published var suggestedCaption: String?
    @Published var suggestedHashtags: [String] = []
    @Published var showModerationSheet = false
    
    // MARK: - Services
    private let apiService = APIService.shared
    private let reelService = ReelService.shared
    private let authViewModel: AuthViewModel
    
    // MARK: - Enhancement Options
    let enhancements = ["Vivid", "Cool", "Warm", "B&W", "Cinematic", "Foodie"]
    let musicOptions = ["Original", "Upbeat", "Chill", "Cooking", "Trending"]
    
    // MARK: - AI Tools
    let aiTools = [
        AITool(id: 1, name: "AI Seasoning", icon: "sparkles", description: "Auto-flavor enhancement", color: .orange, isPro: false),
        AITool(id: 2, name: "Smart Music", icon: "music.note", description: "Match mood automatically", color: .purple, isPro: true),
        AITool(id: 3, name: "Auto Captions", icon: "text.bubble", description: "Speech to text conversion", color: .blue, isPro: false),
        AITool(id: 4, name: "Magic Filters", icon: "camera.filters", description: "Food optimized filters", color: .pink, isPro: true),
        AITool(id: 5, name: "AI Cropping", icon: "crop", description: "Smart video framing", color: .green, isPro: true),
        AITool(id: 6, name: "Recipe Detector", icon: "fork.knife", description: "Auto recipe suggestions", color: .red, isPro: true)
    ]
    
    // MARK: - AI Suggestions
    let aiSuggestions = [
        AISuggestion(
            title: "Flavor Enhancement",
            description: "Try pairing your dish with wasabi and ginger for an extra flavor kick. Perfect for seafood!",
            matchPercentage: 95,
            hashtags: ["JapaneseFood", "FreshSeafood", "FoodPorn", "SushiLover"]
        )
    ]
    
    private var cancellables = Set<AnyCancellable>()
    
    init(authViewModel: AuthViewModel) {
        self.authViewModel = authViewModel
    }
    
    // MARK: - Public Methods
    func createReel(with videoURL: URL?) {
        guard let videoURL = videoURL else {
            showError("Please select a video first")
            return
        }
        
        // Validation
        guard !caption.isEmpty else {
            showError("Please add a caption for your reel")
            return
        }
        
        guard selectedCategories.isEmpty == false else {
            showError("Please select at least one category")
            return
        }
        
        guard let token = authViewModel.getToken() else {
            showError("Authentication required")
            return
        }
        
        guard FileManager.default.fileExists(atPath: videoURL.path) else {
            showError("Selected video file not found")
            return
        }
        
        isLoading = true
        isUploading = true
        errorMessage = nil
        reelCreationSuccess = false
        
        print("🎬 Starting reel creation process...")
        
        // Étape 1: Upload de la vidéo
        uploadVideo(videoURL, token: token) { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let uploadResponse):
                    guard let videoURLString = uploadResponse.data.video_url else {
                        self?.isLoading = false
                        self?.isUploading = false
                        self?.showError("No video URL received from server")
                        return
                    }
                    
                    print("✅ Video uploaded successfully: \(videoURLString)")
                    
                    // Étape 2: Créer le reel après l'upload
                    self?.createReelAfterUpload(
                        videoURL: videoURLString,
                        thumbnailURL: uploadResponse.data.thumbnail_url,
                        token: token
                    )
                    
                case .failure(let error):
                    self?.isLoading = false
                    self?.isUploading = false
                    self?.showError("Upload failed: \(error.localizedDescription)")
                }
            }
        }
    }
    
    // MARK: - Video Upload Method
    private func uploadVideo(_ videoURL: URL, token: String, completion: @escaping (Result<UploadResponse, Error>) -> Void) {
        do {
            let videoData = try Data(contentsOf: videoURL)
            let fileName = "reel_\(UUID().uuidString).mp4"
            
            print("📤 Uploading video: \(fileName) (\(videoData.count) bytes)")
            
            apiService.uploadVideo(videoData, fileName: fileName, token: token)
                .sink { result in
                    switch result {
                    case .failure(let error):
                        print("❌ Upload failed: \(error)")
                        completion(.failure(error))
                    case .finished:
                        break
                    }
                } receiveValue: { response in
                    print("✅ Upload response received")
                    completion(.success(response))
                }
                .store(in: &cancellables)
                
        } catch {
            print("❌ Failed to read video data: \(error)")
            completion(.failure(error))
        }
    }
    
    // MARK: - Reel Creation After Upload ✅ ALIGNÉ AVEC NESTJS
    private func createReelAfterUpload(videoURL: String, thumbnailURL: String?, token: String) {
        // ✅ Le backend fait TOUT automatiquement maintenant
        // Juste envoyer video_url et catégories (optionnel)
        let request = CreateReelRequest(
            video_url: videoURL,
            caption: caption.isEmpty ? "" : caption,  // Backend génère si vide
            hashtags: selectedHashtags.isEmpty ? [] : selectedHashtags,  // Backend génère si vide
            categories: selectedCategories.isEmpty ? [] : selectedCategories.map { $0.rawValue },
            location: location.isEmpty ? nil : location,
            thumbnail_url: thumbnailURL,
            video_duration: 15,
            visibility: "public",
            ai_enhanced: false  // Backend détermine automatiquement
        )
        
        print("📦 CREATE REEL REQUEST:")
        print("   Video URL: \(videoURL)")
        print("   Caption: \(request.caption.isEmpty ? "EMPTY - Backend will generate" : request.caption)")
        print("   Hashtags: \(request.hashtags.isEmpty ? "EMPTY - Backend will generate" : request.hashtags.joined(separator: ", "))")
        print("   Categories: \(request.categories.isEmpty ? "EMPTY - Backend will detect" : request.categories.joined(separator: ", "))")
        
        reelService.createReel(request, token: token)
            .sink { [weak self] completion in
                self?.isLoading = false
                self?.isUploading = false
                
                if case .failure(let error) = completion {
                    print("❌ REEL CREATION FAILED: \(error.localizedDescription)")
                    
                    // ✅ GESTION ERREUR DE MODÉRATION
                    if case ReelService.APIError.moderationRejected(let reason, let suggestions) = error {
                        self?.handleModerationRejection(reason: reason, suggestions: suggestions)
                    } else {
                        self?.showError("Creation failed: \(error.localizedDescription)")
                    }
                }
            } receiveValue: { [weak self] reel in
                print("✅ REEL CREATED SUCCESSFULLY:")
                print("   Reel ID: \(reel.reel_id)")
                print("   Caption: \(reel.caption)")
                print("   AI Enhanced: \(reel.ai_enhanced ?? false)")
                
                self?.reelCreationSuccess = true
                self?.resetForm()
                
                // Rafraîchir le feed
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("RefreshReelFeed"),
                        object: nil,
                        userInfo: ["newReel": reel]
                    )
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Moderation Rejection Handler ✅ NOUVEAU
    private func handleModerationRejection(
        reason: String,
        suggestions: CreateReelResponse.Suggestions?
    ) {
        print("🚫 CONTENT MODERATION REJECTED:")
        print("   Reason: \(reason)")
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            self.moderationRejected = true
            self.moderationReason = reason
            
            if let suggestions = suggestions {
                print("   Suggested Caption: \(suggestions.caption ?? "None")")
                print("   Suggested Hashtags: \(suggestions.hashtags?.joined(separator: ", ") ?? "None")")
                
                self.suggestedCaption = suggestions.caption
                self.suggestedHashtags = suggestions.hashtags ?? []
                
                // Afficher le sheet avec suggestions
                self.showModerationSheet = true
            } else {
                // Pas de suggestions, afficher erreur simple
                let message = """
                ❌ Content Moderation Failed
                
                \(reason)
                
                Please ensure your content is food-related and appropriate.
                """
                self.showError(message)
            }
        }
    }
    
    // MARK: - Apply Suggestions ✅ NOUVEAU
    func applyModerationSuggestions() {
        print("✨ APPLYING MODERATION SUGGESTIONS")
        
        if let suggestedCaption = suggestedCaption {
            caption = suggestedCaption
            print("   Applied Caption: \(suggestedCaption)")
        }
        
        if !suggestedHashtags.isEmpty {
            selectedHashtags = suggestedHashtags
            print("   Applied Hashtags: \(suggestedHashtags.joined(separator: ", "))")
        }
        
        // Reset moderation state
        moderationRejected = false
        moderationReason = nil
        suggestedCaption = nil
        suggestedHashtags = []
        showModerationSheet = false
        
        print("✅ Suggestions applied - Ready to retry")
    }
    
    // MARK: - Dismiss Moderation Sheet ✅ NOUVEAU
    func dismissModerationSheet() {
        showModerationSheet = false
        moderationRejected = false
        moderationReason = nil
        suggestedCaption = nil
        suggestedHashtags = []
    }
    
    // MARK: - UI Methods
    func handleVideoSelection(_ videoURL: URL) {
        selectedVideoURL = videoURL
        print("✅ Video selected: \(videoURL.lastPathComponent)")
        
        if isAISuggestionsEnabled {
            generateAISuggestions()
        }
    }
    
    func clearVideo() {
        selectedVideoURL = nil
    }
    
    func toggleCategory(_ category: CuisineCategory) {
        if selectedCategories.contains(category) {
            selectedCategories.removeAll { $0 == category }
        } else {
            selectedCategories.append(category)
        }
    }
    
    func addHashtag(_ hashtag: String) {
        let cleanHashtag = hashtag.replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
        if !cleanHashtag.isEmpty && !selectedHashtags.contains(cleanHashtag) {
            selectedHashtags.append(cleanHashtag)
        }
    }
    
    func removeHashtag(_ hashtag: String) {
        selectedHashtags.removeAll { $0 == hashtag }
    }
    
    func selectEnhancement(_ enhancement: String) {
        selectedEnhancement = enhancement
    }
    
    func toggleAISuggestions() {
        isAISuggestionsEnabled.toggle()
        if isAISuggestionsEnabled && selectedVideoURL != nil {
            generateAISuggestions()
        }
    }
    
    func selectMusic(_ music: String) {
        selectedMusic = music
    }
    
    func applyAITool(_ tool: AITool) {
        if tool.isPro {
            showError("\(tool.name) is a PRO feature. Upgrade to unlock!")
        } else {
            applyAIToolLogic(tool)
        }
    }
    
    func getCurrentAISuggestion() -> AISuggestion {
        return aiSuggestions.first ?? AISuggestion(
            title: "Default Suggestion",
            description: "Add more details about your dish for better AI recommendations.",
            matchPercentage: 75,
            hashtags: ["Foodie", "Cooking", "Recipe"]
        )
    }
    
    // MARK: - Reset ✅ MIS À JOUR
    func reset() {
        selectedEnhancement = "Vivid"
        isAISuggestionsEnabled = true
        selectedMusic = "Original"
        isLoading = false
        reelCreationSuccess = false
        errorMessage = nil
        showErrorAlert = false
        caption = ""
        selectedHashtags = []
        selectedCategories = []
        location = ""
        selectedVideoURL = nil
        isUploading = false
        uploadProgress = 0.0
        
        // Reset moderation state
        moderationRejected = false
        moderationReason = nil
        moderationConfidence = 0
        moderationIsFoodRelated = false
        suggestedCaption = nil
        suggestedHashtags = []
        showModerationSheet = false
    }
    
    // MARK: - AI Generation Methods
    func generateAICaption() -> String {
        let baseCaption = caption.isEmpty ? "Delicious food creation" : caption
        let enhancementText = getEnhancementText()
        return "✨ \(baseCaption) \(enhancementText) \n\n#AIGenerated #FoodContent"
    }
    
    func generateAIHashtags() -> [String] {
        var hashtags = Set<String>()
        
        selectedCategories.forEach { category in
            hashtags.insert(category.rawValue)
        }
        
        let keywords = caption.lowercased().components(separatedBy: .whitespacesAndNewlines)
            .filter { $0.count > 3 }
            .filter { !stopWords.contains($0) }
        
        keywords.forEach { keyword in
            hashtags.insert(keyword)
        }
        
        let popularHashtags = ["food", "cooking", "recipe", "delicious", "foodie", "yummy", "tasty"]
        popularHashtags.forEach { hashtags.insert($0) }
        
        let enhancementHashtags = getEnhancementHashtags()
        enhancementHashtags.forEach { hashtags.insert($0) }
        
        return Array(hashtags).prefix(10).map { String($0) }
    }
    
    // MARK: - Private Methods
    private func resetForm() {
        caption = ""
        selectedHashtags = []
        selectedCategories = []
        location = ""
        selectedVideoURL = nil
    }
    
    private func generateAISuggestions() {
        print("🤖 Generating AI suggestions...")
    }
    
    private func applyAIToolLogic(_ tool: AITool) {
        switch tool.name {
        case "AI Seasoning":
            selectedEnhancement = "Foodie"
        case "Auto Captions":
            if caption.isEmpty {
                caption = generateAICaption()
            }
        default:
            break
        }
    }
    
    private func getEnhancementText() -> String {
        switch selectedEnhancement {
        case "Vivid": return "with vibrant colors!"
        case "Cool": return "with cool tones!"
        case "Warm": return "with warm, inviting tones!"
        case "B&W": return "in classic black & white!"
        case "Cinematic": return "with cinematic vibes!"
        case "Foodie": return "enhanced for food perfection!"
        default: return ""
        }
    }
    
    private func getEnhancementHashtags() -> [String] {
        switch selectedEnhancement {
        case "Vivid": return ["VividColors", "Colorful"]
        case "Cool": return ["CoolTones", "ModernEdit"]
        case "Warm": return ["WarmTones", "CozyVibes"]
        case "B&W": return ["BlackAndWhite", "Classic"]
        case "Cinematic": return ["Cinematic", "MovieVibes"]
        case "Foodie": return ["FoodPerfection", "Yummy"]
        default: return []
        }
    }
    
    private func showError(_ message: String) {
        // Ne pas afficher si le sheet de modération est actif
        guard !showModerationSheet else {
            print("⚠️ Skipping error alert - moderation sheet is showing")
            return
        }
        
        DispatchQueue.main.async { [weak self] in
            self?.errorMessage = message
            self?.showErrorAlert = true
            self?.isLoading = false
            self?.isUploading = false
        }
    }
    
    private let stopWords = [
        "with", "the", "and", "for", "this", "that", "your", "have", "from",
        "are", "was", "were", "will", "would", "could", "should", "about"
    ]
}

// MARK: - Supporting Models
struct AITool: Identifiable, Hashable {
    let id: Int
    let name: String
    let icon: String
    let description: String
    let color: Color
    let isPro: Bool
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: AITool, rhs: AITool) -> Bool {
        lhs.id == rhs.id
    }
}

struct AISuggestion: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let matchPercentage: Int
    let hashtags: [String]
}
