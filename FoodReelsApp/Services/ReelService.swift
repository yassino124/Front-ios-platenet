import Foundation
import Combine

class ReelService: ObservableObject {
    private let apiService = APIService.shared
    static let shared = ReelService()
    private init() {}

    // MARK: - API Error Enum
    enum APIError: Error, LocalizedError {
        case invalidURL
        case invalidResponse
        case serverError(message: String)
        case encodingFailed
        case decodingFailed
        case unauthorized
        case moderationRejected(reason: String, suggestions: CreateReelResponse.Suggestions?)
        
        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "Invalid URL"
            case .invalidResponse:
                return "Invalid response from server"
            case .serverError(let message):
                return message
            case .encodingFailed:
                return "Failed to encode request data"
            case .decodingFailed:
                return "Failed to decode response data"
            case .unauthorized:
                return "Authentication required"
            case .moderationRejected(let reason, _):
                return reason
            }
        }
    }
    // MARK: - Upload Video
    func uploadVideo(_ videoData: Data, fileName: String, token: String) -> AnyPublisher<UploadResponse, Error> {
        return apiService.uploadVideo(videoData, fileName: fileName, token: token)
    }

    // MARK: - Get For You Feed
    func getForYouFeed(token: String, page: Int = 1, limit: Int = 10) -> AnyPublisher<[Reel], Error> {
        let endpoint = "/reels/for-you?page=\(page)&limit=\(limit)"
        
        print("🔍 DEBUG - Appel API For You Feed")
        print("🔍 Endpoint: \(endpoint)")
        
        return apiService.apiRequest(endpoint, token: token)
            .tryMap { (response: ForYouResponse) -> [Reel] in
                print("📥 RÉPONSE COMPLETE DU SERVEUR:")
                print("📥 Status Code: \(response.statusCode ?? 0)")
                print("📥 Message: \(response.message ?? "No message")")
                print("📥 Nombre de freels dans data: \(response.data.count)")
                
                // ✅ Debug détaillé des utilisateurs
                for (index, reel) in response.data.enumerated() {
                    print("🎬 Reel \(index): \(reel.reel_id)")
                    if let user = reel.user {
                        print("   👤 User: \(user.username) - \(user.full_name ?? "No name")")
                        print("   🖼️ Profile: \(user.profile_picture ?? "No picture")")
                    } else {
                        print("   ❌ USER IS NIL - C'EST LE PROBLÈME!")
                    }
                }
                
                if response.data.isEmpty {
                    print("❌ AUCUN REEL DANS LA RÉPONSE")
                    throw APIError.serverError(message: "Aucun reel disponible")
                }
                
                return response.data
            }
            .catch { error -> AnyPublisher<[Reel], Error> in
                print("❌ Erreur lors du chargement des reels: \(error)")
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }

    // MARK: - Get Trending Reels
    func getTrendingReels(token: String, page: Int = 1, limit: Int = 10, location: String? = nil) -> AnyPublisher<[Reel], Error> {
        var endpoint = "/reels/trending?page=\(page)&limit=\(limit)"
        if let location = location, !location.isEmpty {
            endpoint += "&location=\(location.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        }
        
        return apiService.apiRequest(endpoint, token: token)
            .tryMap { (response: TrendingResponse) in
                return response.data
            }
            .eraseToAnyPublisher()
    }

    // MARK: - Get User Reels
    func getUserReels(token: String, includeArchived: Bool = false, page: Int = 1, limit: Int = 10) -> AnyPublisher<[Reel], Error> {
        let endpoint = "/reels/user/my-reels?page=\(page)&limit=\(limit)&include_archived=\(includeArchived)"
        
        return apiService.apiRequest(endpoint, token: token)
            .tryMap { (response: UserReelsResponse) in
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Create Reel
    func createReel(_ request: CreateReelRequest, token: String) -> AnyPublisher<Reel, Error> {
        let endpoint = "/reels"
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            if let jsonString = String(data: jsonData, encoding: .utf8) {
                print("📤 CREATE REEL REQUEST:")
                print("   Video URL: \(request.video_url)")
                print("   Caption: \(request.caption)")
                print("   Hashtags: \(request.hashtags.joined(separator: ", "))")
                print("   Categories: \(request.categories.joined(separator: ", "))")
            }
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: CreateReelResponse) -> Reel in
                    print("📥 CREATE REEL RESPONSE:")
                    print("   Status Code: \(response.statusCode ?? 0)")
                    print("   Message: \(response.message ?? "No message")")
                    
                    // ✅ GESTION ERREUR DE MODÉRATION (400)
                    if response.statusCode == 400 {
                        let reason = response.reason ?? "Content rejected - not food-related"
                        
                        print("❌ MODERATION REJECTED:")
                        print("   Reason: \(reason)")
                        print("   Food Related: \(response.isFoodRelated ?? false)")
                        print("   Confidence: \(response.confidence ?? 0)%")
                        
                        // Vérifier si on a des suggestions du backend
                        if let suggestions = response.suggestions {
                            print("   💡 AI Suggestions disponibles:")
                            print("      Caption: \(suggestions.caption ?? "nil")")
                            print("      Hashtags: \(suggestions.hashtags?.joined(separator: ", ") ?? "nil")")
                            
                            throw APIError.moderationRejected(
                                reason: reason,
                                suggestions: suggestions
                            )
                        }
                        
                        // Pas de suggestions - juste l'erreur
                        throw APIError.moderationRejected(
                            reason: reason,
                            suggestions: nil
                        )
                    }
                    
                    // ✅ SUCCÈS - Vérifier que data existe
                    guard let reel = response.data else {
                        print("❌ No reel data in response")
                        throw APIError.serverError(
                            message: response.message ?? "No reel data returned"
                        )
                    }
                    
                    print("✅ REEL CREATED SUCCESSFULLY:")
                    print("   Reel ID: \(reel.reel_id)")
                    print("   Caption: \(reel.caption)")
                    print("   AI Enhanced: \(reel.ai_enhanced ?? false)")
                    
                    // Afficher les infos de modération
                    if let moderation = response.moderation {
                        print("   📊 Moderation Info:")
                        print("      Approved: \(moderation.approved)")
                        print("      Confidence: \(moderation.confidence)%")
                        print("      AI Enhanced: \(moderation.ai_enhanced ?? false)")
                        
                        if let videoAnalysis = moderation.video_analysis {
                            print("      Detected Categories: \(videoAnalysis.detected_categories?.joined(separator: ", ") ?? "none")")
                            print("      Detected Dishes: \(videoAnalysis.detected_dishes?.joined(separator: ", ") ?? "none")")
                        }
                    }
                    
                    return reel
                }
                .eraseToAnyPublisher()
        } catch {
            print("❌ ENCODING FAILED: \(error)")
            return Fail(error: APIError.encodingFailed)
                .eraseToAnyPublisher()
        }
    }
    
    // MARK: - Like/Unlike
    // MARK: - Like/Unlike avec meilleure gestion d'erreurs
    func likeReel(_ reelId: String, token: String) -> AnyPublisher<MessageResponse, Error> {
        let endpoint = "/reels/\(reelId)/like"
        
        print("❤️ API Like Request: \(endpoint)")
        print("❤️ Reel ID: \(reelId)")
        
        return apiService.apiRequest(endpoint, method: "POST", token: token)
            .tryMap { (response: MessageResponse) in
                print("❤️ Like Response - Status: \(response.statusCode ?? 0)")
                print("❤️ Like Response - Message: \(response.message ?? "No message")")
                
                if let statusCode = response.statusCode, statusCode != 200 {
                    throw APIError.serverError(message: response.message ?? "Like failed")
                }
                
                return response
            }
            .eraseToAnyPublisher()
    }

    func unlikeReel(_ reelId: String, token: String) -> AnyPublisher<MessageResponse, Error> {
        let endpoint = "/reels/\(reelId)/unlike"
        
        print("💔 API Unlike Request: \(endpoint)")
        print("💔 Reel ID: \(reelId)")
        
        return apiService.apiRequest(endpoint, method: "POST", token: token)
            .tryMap { (response: MessageResponse) in
                print("💔 Unlike Response - Status: \(response.statusCode ?? 0)")
                print("💔 Unlike Response - Message: \(response.message ?? "No message")")
                
                if let statusCode = response.statusCode, statusCode != 200 {
                    throw APIError.serverError(message: response.message ?? "Unlike failed")
                }
                
                return response
            }
            .eraseToAnyPublisher()
    }

    // MARK: - Vérification de l'état du like
    func getLikeState(_ reelId: String, token: String) -> AnyPublisher<LikeStateData, Error> {
        let endpoint = "/reels/\(reelId)/like-status"
        
        print("🔍 API Like State Request: \(endpoint)")
        print("🔍 Reel ID: \(reelId)")
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: LikeStateResponse) in
                print("🔍 Like State Response - Status: \(response.statusCode)")
                print("🔍 Like State Response - HasLiked: \(response.data.hasLiked)")
                print("🔍 Like State Response - LikesCount: \(response.data.likesCount)")
                
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Save/Unsave
    func saveReel(_ reelId: String, token: String) -> AnyPublisher<MessageResponse, Error> {
        let endpoint = "/reels/\(reelId)/save"
        return apiService.apiRequest(endpoint, method: "POST", token: token)
    }
    
    func unsaveReel(_ reelId: String, token: String) -> AnyPublisher<MessageResponse, Error> {
        let endpoint = "/reels/\(reelId)/unsave"
        return apiService.apiRequest(endpoint, method: "POST", token: token)
    }
    
    // MARK: - Comment Services
    func addComment(_ reelId: String, comment: CreateCommentRequest, token: String) -> AnyPublisher<Comment, Error> {
        let endpoint = "/reels/\(reelId)/comments"
        
        do {
            let jsonData = try JSONEncoder().encode(comment)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: CommentResponse) in
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: APIError.encodingFailed)
                .eraseToAnyPublisher()
        }
    }

    func getComments(_ reelId: String, token: String, page: Int = 1) -> AnyPublisher<[Comment], Error> {
        let endpoint = "/reels/\(reelId)/comments?page=\(page)&limit=50"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: CommentsResponse) in
                return response.data.comments
            }
            .eraseToAnyPublisher()
    }

    // MARK: - Get Reel with User State
    func getReelById(_ reelId: String, token: String) -> AnyPublisher<Reel, Error> {
        let endpoint = "/reels/\(reelId)"
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: ReelResponse) in
                return response.data
            }
            .eraseToAnyPublisher()
    }


}

// MARK: - Reel Response pour getReelById
struct ReelResponse: Codable {
    let statusCode: Int
    let message: String
    let data: Reel
}
extension ReelService {
    
    // ✅ CORRIGÉ: Nouvelle structure de réponse pour les commentaires
    struct GetCommentsAPIResponse: Codable {
        let statusCode: Int
        let message: String
        let data: [Comment]  // ✅ CORRECTION: data est un Array DIRECT
        let pagination: CommentsPagination?
        
        struct CommentsPagination: Codable {
            let page: Int
            let limit: Int
            let total: Int
            let pages: Int
            let has_more: Bool
        }
    }
    
    // ✅ MÉTHODE CORRIGÉE
    func getComments(_ reelId: String, page: Int = 1, limit: Int = 10, token: String) -> AnyPublisher<[Comment], Error> {
        let endpoint = "/reels/\(reelId)/comments?page=\(page)&limit=\(limit)"
        
        print("🔍 [ReelService] GET COMMENTS")
        print("   Reel ID: '\(reelId)'")
        print("   Endpoint: \(endpoint)")
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: GetCommentsAPIResponse) -> [Comment] in
                print("✅ [ReelService] Response decoded successfully")
                print("   Status: \(response.statusCode)")
                print("   Message: \(response.message)")
                print("   Comments count: \(response.data.count)")
                
                // ✅ DEBUG: Vérifier le premier commentaire
                if let firstComment = response.data.first {
                    print("   First comment:")
                    print("      ID: \(firstComment.id)")
                    print("      Text: \(firstComment.text)")
                    print("      User: \(firstComment.user?.username ?? "nil")")
                }
                
                return response.data  // ✅ Retourner directement data (qui est déjà [Comment])
            }
            .catch { error -> AnyPublisher<[Comment], Error> in
                print("❌ [ReelService] GET COMMENTS ERROR:")
                print("   Type: \(type(of: error))")
                print("   Description: \(error.localizedDescription)")
                
                // ✅ Debug détaillé si c'est une erreur de décodage
                if let decodingError = error as? DecodingError {
                    switch decodingError {
                    case .keyNotFound(let key, let context):
                        print("   ❌ Key not found: \(key.stringValue)")
                        print("      Context: \(context.debugDescription)")
                        print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
                        
                    case .typeMismatch(let type, let context):
                        print("   ❌ Type mismatch: Expected \(type)")
                        print("      Context: \(context.debugDescription)")
                        print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
                        
                    case .valueNotFound(let type, let context):
                        print("   ❌ Value not found: \(type)")
                        print("      Context: \(context.debugDescription)")
                        print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
                        
                    case .dataCorrupted(let context):
                        print("   ❌ Data corrupted")
                        print("      Context: \(context.debugDescription)")
                        print("      Path: \(context.codingPath.map { $0.stringValue }.joined(separator: "."))")
                        
                    @unknown default:
                        print("   ❌ Unknown decoding error")
                    }
                }
                
                return Fail(error: error).eraseToAnyPublisher()
            }
            .eraseToAnyPublisher()
    }
    
    // ✅ Méthode addComment également corrigée
    func addComment(_ reelId: String, text: String, parentCommentId: String? = nil, token: String) -> AnyPublisher<AddCommentResponse, Error> {
        let endpoint = "/reels/\(reelId)/comments"
        
        let request: [String: Any] = [
            "text": text,
            "parent_comment_id": parentCommentId as Any
        ]
        
        print("📝 [ReelService] ADD COMMENT")
        print("   Reel ID: '\(reelId)'")
        print("   Text: '\(text)'")
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: AddCommentResponse) -> AddCommentResponse in
                    print("✅ [ReelService] Comment added successfully")
                    print("   New comment ID: \(response.data.comment.id)")
                    print("   Total comments: \(response.data.comments_count)")
                    
                    return response
                }
                .catch { error -> AnyPublisher<AddCommentResponse, Error> in
                    print("❌ [ReelService] ADD COMMENT ERROR: \(error.localizedDescription)")
                    return Fail(error: error).eraseToAnyPublisher()
                }
                .eraseToAnyPublisher()
        } catch {
            print("❌ [ReelService] Failed to encode comment request")
            return Fail(error: APIError.encodingFailed)
                .eraseToAnyPublisher()
        }
    }
    
    // ✅ Méthode shareReel (pour compléter l'extension)
    func shareReel(_ reelId: String, platform: String, token: String) -> AnyPublisher<ShareReelResponse, Error> {
        let endpoint = "/reels/\(reelId)/share"
        
        let request: [String: Any] = ["platform": platform]
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: request)
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: APIError.encodingFailed)
                .eraseToAnyPublisher()
        }
    }
}
