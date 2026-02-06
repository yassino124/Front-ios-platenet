import Foundation
import Photos
import UIKit

// MARK: - Local Video Support
struct LocalVideo {
    let id: String
    let url: URL
    let duration: Double
    let creationDate: Date?
    let thumbnail: UIImage?
    
    init(id: String, url: URL, duration: Double, creationDate: Date? = nil, thumbnail: UIImage? = nil) {
        self.id = id
        self.url = url
        self.duration = duration
        self.creationDate = creationDate
        self.thumbnail = thumbnail
    }
}

struct CreateCommentRequest: Codable {
    let text: String
}

struct CommentResponse: Codable {
    let statusCode: Int
    let message: String
    let data: Comment
}

struct CommentsResponse: Codable {
    let statusCode: Int
    let message: String
    let data: CommentsData
}

struct CommentsData: Codable {
    let comments: [Comment]
    let total: Int
    let page: Int
    let totalPages: Int
}

// MARK: - Like State Models
struct LikeStateResponse: Codable {
    let statusCode: Int
    let message: String
    let data: LikeStateData
}

struct LikeStateData: Codable {
    let hasLiked: Bool
    let likesCount: Int
}
// MARK: - Comment Models (Corrigés pour correspondre au backend)
// MARK: - Comment Models - VERSION CORRIGÉE
struct Comment: Codable, Identifiable {
    let id: String
    let user_id: String
    let text: String
    let reel_id: String
    let parent_comment_id: String?
    let replies: [Reply]?
    let created_at: Date
    let updated_at: Date
    let likes_count: Int
    let user_has_liked: Bool
    let user: CommentUser?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case user_id, text, reel_id, parent_comment_id, replies
        case created_at, updated_at, likes_count, user_has_liked
        case user
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Gestion des différents formats d'ID
        id = try container.decode(String.self, forKey: .id)
        text = try container.decode(String.self, forKey: .text)
        likes_count = (try? container.decode(Int.self, forKey: .likes_count)) ?? 0
        user_has_liked = (try? container.decode(Bool.self, forKey: .user_has_liked)) ?? false
        
        // Gestion flexible de user_id
        if let userString = try? container.decode(String.self, forKey: .user_id) {
            user_id = userString
        } else if let userObject = try? container.decode(CommentUser.self, forKey: .user_id) {
            user_id = userObject.user_id
        } else {
            user_id = "unknown"
        }
        
        // Gestion flexible de reel_id
        if let reelString = try? container.decode(String.self, forKey: .reel_id) {
            reel_id = reelString
        } else {
            reel_id = "unknown"
        }
        
        parent_comment_id = try? container.decodeIfPresent(String.self, forKey: .parent_comment_id)
        replies = try? container.decodeIfPresent([Reply].self, forKey: .replies)
        
        // Dates
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        if let createdAtString = try? container.decode(String.self, forKey: .created_at),
           let date = dateFormatter.date(from: createdAtString) {
            created_at = date
        } else {
            created_at = Date()
        }
        
        if let updatedAtString = try? container.decode(String.self, forKey: .updated_at),
           let date = dateFormatter.date(from: updatedAtString) {
            updated_at = date
        } else {
            updated_at = Date()
        }
        
        // User object
        user = try? container.decodeIfPresent(CommentUser.self, forKey: .user)
        
        print("✅ [Comment] Décodé: \(id)")
        print("   User ID: \(user_id)")
        print("   User Object: \(user?.username ?? "nil")")
        print("   Text: \(text)")
    }
}
// Structure Reply améliorée
struct Reply: Codable, Identifiable {
    let id: String
    let user_id: String
    let text: String
    let created_at: Date
    let likes_count: Int
    let user: CommentUser?
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case user_id, text, created_at, likes_count, user
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decode(String.self, forKey: .id)
        text = try container.decode(String.self, forKey: .text)
        likes_count = (try? container.decode(Int.self, forKey: .likes_count)) ?? 0
        
        // Gestion flexible de user_id
        if let userString = try? container.decode(String.self, forKey: .user_id) {
            user_id = userString
        } else if let userObject = try? container.decode(CommentUser.self, forKey: .user_id) {
            user_id = userObject.user_id
        } else {
            user_id = "unknown"
        }
        
        // Dates
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        if let createdAtString = try? container.decode(String.self, forKey: .created_at),
           let date = dateFormatter.date(from: createdAtString) {
            created_at = date
        } else {
            created_at = Date()
        }
        
        // User
        user = try? container.decode(CommentUser.self, forKey: .user)
    }
}
// ✅ NOUVEAU: Structure pour l'utilisateur du commentaire
struct CommentUser: Codable {
    let user_id: String
    let username: String
    let full_name: String?
    let profile_picture: String?
    
    var displayName: String {
        return full_name ?? "@\(username)"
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

// ✅ AJOUT: Structure pour la réponse API des commentaires
struct AddCommentResponse: Codable {
    let statusCode: Int
    let message: String
    let data: AddCommentData
}

struct AddCommentData: Codable {
    let comment: Comment
    let comments_count: Int
}

// ✅ AJOUT: Structure pour la récupération des commentaires
struct GetCommentsResponses: Codable {
    let statusCode: Int
    let message: String
    let data: CommentsData
}

struct CommentsDatas: Codable {
    let comments: [Comment]
    let total: Int
    let pagination: PaginationData?
}

struct PaginationData: Codable {
    let page: Int
    let limit: Int
    let total: Int
    let pages: Int
    let has_more: Bool
}
// MARK: - Main Reel Model
// MARK: - Main Reel Model
struct Reel: Codable, Identifiable {
    let reel_id: String
    let user_id: String
    let video_url: String
    let thumbnail_url: String?
    let video_duration: Int
    let caption: String
    let hashtags: [String]
    let categories: [String]
    let location: String?
    
    var likes_count: Int
    var comments_count: Int
    var shares_count: Int
    var views_count: Int
    var save_count: Int
    var status: String
    var visibility: String
    
    let ai_enhanced: Bool
    let ai_caption: String?
    let ai_hashtags: [String]?
    let music_track: String?
    let music_artist: String?
    let is_flagged: Bool
    let flagged_reasons: [String]
    let created_at: Date
    let updated_at: Date
    
    let user: User?
    
    // User State
    var userHasLiked: Bool?
    var userHasSaved: Bool?
    var userHasShared: Bool?
    
    // ✅ BOOST PROPERTIES (NOUVEAU)
    let boost_type: String?
    let boost_status: String?
    let boost_details: BoostDetails?
    let boosted_impressions: Int?
    let boosted_clicks: Int?
    let boosted_engagement: Int?
    let last_boosted_at: Date?
    
    var id: String { reel_id }
    
    // MARK: - Computed Properties
    
    var cleanedVideoURL: String {
        let cleaned = video_url
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "%20")
            .replacingOccurrences(of: "\\", with: "")
        
        return URL(string: cleaned) != nil ? cleaned : ""
    }
    
    var isValidVideo: Bool {
        if isLocalVideo {
            return FileManager.default.fileExists(atPath: localVideoURL?.path ?? "")
        }
        return !cleanedVideoURL.isEmpty &&
               (cleanedVideoURL.hasPrefix("http://") || cleanedVideoURL.hasPrefix("https://"))
    }
    
    var isLocalVideo: Bool {
        return video_url.hasPrefix("file://") ||
               video_url.hasPrefix("/var/") ||
               video_url.contains("DCIM") ||
               video_url.contains("tmp/") ||
               video_url.hasPrefix("/private/")
    }
    
    var localVideoURL: URL? {
        if isLocalVideo {
            if video_url.hasPrefix("file://") {
                return URL(string: video_url)
            } else {
                return URL(fileURLWithPath: video_url)
            }
        }
        return nil
    }
    
    var displayCaption: String {
        if caption.isEmpty {
            return "Delicious food creation 🍳"
        }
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
    
    var displayHashtags: [String] {
        return Array(hashtags.prefix(8))
    }
    
    var isLikedByUser: Bool {
        return userHasLiked ?? false
    }
    
    var isSavedByUser: Bool {
        return userHasSaved ?? false
    }
    
    var canBeBoosted: Bool {
        // Un reel peut être boosté s'il n'est pas déjà boosté
        return boost_status == nil || boost_status == "completed" || boost_status == "expired"
    }
    
    // MARK: - Coding Keys
    enum CodingKeys: String, CodingKey {
        case reel_id
        case user_id, video_url, thumbnail_url, video_duration, caption
        case hashtags, categories, location, likes_count, comments_count
        case shares_count, views_count, save_count, visibility, status
        case ai_enhanced, ai_caption, ai_hashtags, music_track, music_artist
        case is_flagged, flagged_reasons, created_at, updated_at, user
        case userHasLiked, userHasSaved, userHasShared
        // ✅ BOOST KEYS (NOUVEAU)
        case boost_type, boost_status, boost_details
        case boosted_impressions, boosted_clicks, boosted_engagement
        case last_boosted_at
    }
    
    // MARK: - Initializer
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        reel_id = try container.decode(String.self, forKey: .reel_id)
        
        if let userString = try? container.decode(String.self, forKey: .user_id) {
            user_id = userString
        } else if let userObject = try? container.decode(User.self, forKey: .user_id) {
            user_id = userObject.id
        } else {
            user_id = "unknown"
        }
        
        let rawVideoURL = (try? container.decode(String.self, forKey: .video_url)) ?? ""
        let cleanedVideoURL = rawVideoURL
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "%20")
            .replacingOccurrences(of: "\\", with: "")
        
        if cleanedVideoURL.isEmpty {
            video_url = ""
        } else if cleanedVideoURL.hasPrefix("file://") || cleanedVideoURL.contains("DCIM") {
            video_url = cleanedVideoURL
        } else if URL(string: cleanedVideoURL) != nil {
            video_url = cleanedVideoURL
        } else {
            video_url = ""
        }
        
        if let rawThumbnailURL = try? container.decode(String.self, forKey: .thumbnail_url) {
            let cleanedThumbnailURL = rawThumbnailURL
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: " ", with: "%20")
                .replacingOccurrences(of: "\\", with: "")
            
            thumbnail_url = URL(string: cleanedThumbnailURL) != nil ? cleanedThumbnailURL : nil
        } else {
            thumbnail_url = nil
        }
        
        video_duration = (try? container.decode(Int.self, forKey: .video_duration)) ?? 15
        caption = (try? container.decode(String.self, forKey: .caption)) ?? "Delicious food creation 🍳"
        hashtags = (try? container.decode([String].self, forKey: .hashtags)) ?? ["food", "cooking", "delicious"]
        categories = (try? container.decode([String].self, forKey: .categories)) ?? ["homecooking"]
        location = try? container.decodeIfPresent(String.self, forKey: .location)
        
        likes_count = (try? container.decode(Int.self, forKey: .likes_count)) ?? 0
        comments_count = (try? container.decode(Int.self, forKey: .comments_count)) ?? 0
        shares_count = (try? container.decode(Int.self, forKey: .shares_count)) ?? 0
        views_count = (try? container.decode(Int.self, forKey: .views_count)) ?? 0
        save_count = (try? container.decode(Int.self, forKey: .save_count)) ?? 0
        status = (try? container.decode(String.self, forKey: .status)) ?? "active"
        visibility = (try? container.decode(String.self, forKey: .visibility)) ?? "public"
        
        ai_enhanced = (try? container.decode(Bool.self, forKey: .ai_enhanced)) ?? false
        ai_caption = try? container.decodeIfPresent(String.self, forKey: .ai_caption)
        ai_hashtags = try? container.decodeIfPresent([String].self, forKey: .ai_hashtags)
        music_track = try? container.decodeIfPresent(String.self, forKey: .music_track)
        music_artist = try? container.decodeIfPresent(String.self, forKey: .music_artist)
        is_flagged = (try? container.decode(Bool.self, forKey: .is_flagged)) ?? false
        flagged_reasons = (try? container.decode([String].self, forKey: .flagged_reasons)) ?? []
        
        userHasLiked = try? container.decodeIfPresent(Bool.self, forKey: .userHasLiked)
        userHasSaved = try? container.decodeIfPresent(Bool.self, forKey: .userHasSaved)
        userHasShared = try? container.decodeIfPresent(Bool.self, forKey: .userHasShared)
        
        // ✅ BOOST PROPERTIES DECODING (NOUVEAU)
        boost_type = try? container.decodeIfPresent(String.self, forKey: .boost_type)
        boost_status = try? container.decodeIfPresent(String.self, forKey: .boost_status)
        boost_details = try? container.decodeIfPresent(BoostDetails.self, forKey: .boost_details)
        boosted_impressions = try? container.decodeIfPresent(Int.self, forKey: .boosted_impressions)
        boosted_clicks = try? container.decodeIfPresent(Int.self, forKey: .boosted_clicks)
        boosted_engagement = try? container.decodeIfPresent(Int.self, forKey: .boosted_engagement)
        
        let dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        if let dateString = try? container.decode(String.self, forKey: .created_at) {
            if let date = dateFormatter.date(from: dateString) {
                created_at = date
            } else {
                created_at = Date()
            }
        } else {
            created_at = Date()
        }
        
        if let dateString = try? container.decode(String.self, forKey: .updated_at) {
            if let date = dateFormatter.date(from: dateString) {
                updated_at = date
            } else {
                updated_at = Date()
            }
        } else {
            updated_at = Date()
        }
        
        // ✅ BOOST DATE DECODING (NOUVEAU)
        if let boostedAtString = try? container.decode(String.self, forKey: .last_boosted_at),
           let date = dateFormatter.date(from: boostedAtString) {
            last_boosted_at = date
        } else {
            last_boosted_at = nil
        }
        
        user = try? container.decodeIfPresent(User.self, forKey: .user)
    }
    
    // MARK: - Local Video Initializer
    init(fromLocalVideo localVideo: LocalVideo, user: User? = nil, caption: String? = nil, hashtags: [String]? = nil) {
        self.reel_id = UUID().uuidString
        self.user_id = user?.id ?? "local_user"
        self.video_url = localVideo.url.absoluteString
        self.thumbnail_url = nil
        self.video_duration = Int(localVideo.duration)
        self.caption = caption ?? "Ma création culinaire 🍳"
        self.hashtags = hashtags ?? ["food", "cooking", "recipe", "delicious", "homemade"]
        self.categories = ["homecooking"]
        self.location = nil
        
        self.likes_count = 0
        self.comments_count = 0
        self.shares_count = 0
        self.views_count = 0
        self.save_count = 0
        self.status = "active"
        self.visibility = "public"
        
        self.ai_enhanced = false
        self.ai_caption = nil
        self.ai_hashtags = nil
        self.music_track = nil
        self.music_artist = nil
        self.is_flagged = false
        self.flagged_reasons = []
        
        self.userHasLiked = false
        self.userHasSaved = false
        self.userHasShared = false
        
        // ✅ BOOST INIT (NOUVEAU)
        self.boost_type = nil
        self.boost_status = nil
        self.boost_details = nil
        self.boosted_impressions = nil
        self.boosted_clicks = nil
        self.boosted_engagement = nil
        self.last_boosted_at = nil
        
        self.created_at = localVideo.creationDate ?? Date()
        self.updated_at = Date()
        self.user = user
    }
    
    // MARK: - Helper Methods
    func getVideoURLForPlayer() -> URL? {
        if isLocalVideo, let localURL = localVideoURL {
            return localURL
        } else if !cleanedVideoURL.isEmpty, let remoteURL = URL(string: cleanedVideoURL) {
            return remoteURL
        }
        return nil
    }
    
    func getThumbnailURL() -> URL? {
        guard let thumbnail = thumbnail_url, !thumbnail.isEmpty else { return nil }
        let cleanedThumbnail = thumbnail
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "%20")
        return URL(string: cleanedThumbnail)
    }
}
// MARK: - Response Models

struct CreateReelResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: Reel?
    
    // ✅ Ajout des champs de modération
    let moderation: ModerationInfo?
    
    // ✅ Champs de modération (BadRequestException du backend)
    let reason: String?
    let isFoodRelated: Bool?
    let confidence: Int?
    let detectedContent: String?
    let suggestions: Suggestions?
    
    struct Suggestions: Codable {
        let caption: String?
        let hashtags: [String]?
    }
    
    enum CodingKeys: String, CodingKey {
        case statusCode, message, data, moderation  // ✅ AJOUTÉ moderation
        case reason, isFoodRelated, confidence, detectedContent, suggestions
    }
    
    var reel: Reel? {
        return data
    }
    
    var isValid: Bool {
        return data?.isValidVideo == true
    }
    
    var isModerationError: Bool {
        return statusCode == 400 && reason != nil
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        print("🔍 [CreateReelResponse] Début décodage")
        
        statusCode = try? container.decode(Int.self, forKey: .statusCode)
        message = try? container.decode(String.self, forKey: .message)
        
        print("📊 [CreateReelResponse] Status: \(statusCode ?? 0)")
        print("📊 [CreateReelResponse] Message: \(message ?? "nil")")
        
        // ✅ Décoder data (peut être nil si erreur)
        if let reelData = try? container.decode(Reel.self, forKey: .data) {
            data = reelData
            print("✅ [CreateReelResponse] Reel décodé: \(reelData.reel_id)")
        } else {
            data = nil
            print("⚠️ [CreateReelResponse] data is nil (probablement erreur de modération)")
        }
        
        // ✅ AJOUTÉ: Décoder moderation
        moderation = try? container.decode(ModerationInfo.self, forKey: .moderation)
        if let mod = moderation {
            print("📊 [CreateReelResponse] Moderation Info:")
            print("   Approved: \(mod.approved)")
            print("   Confidence: \(mod.confidence)%")
            print("   AI Enhanced: \(mod.ai_enhanced ?? false)")
        }
        
        // ✅ Décoder les champs de modération (erreur)
        reason = try? container.decode(String.self, forKey: .reason)
        isFoodRelated = try? container.decode(Bool.self, forKey: .isFoodRelated)
        confidence = try? container.decode(Int.self, forKey: .confidence)
        detectedContent = try? container.decode(String.self, forKey: .detectedContent)
        suggestions = try? container.decode(Suggestions.self, forKey: .suggestions)
        
        if let reason = reason {
            print("⚠️ [CreateReelResponse] Moderation error:")
            print("   Reason: \(reason)")
            print("   Food Related: \(isFoodRelated?.description ?? "nil")")
            print("   Confidence: \(confidence?.description ?? "nil")")
            
            if let suggestions = suggestions {
                print("   Suggestions:")
                print("      Caption: \(suggestions.caption ?? "nil")")
                print("      Hashtags: \(suggestions.hashtags?.joined(separator: ", ") ?? "nil")")
            }
        }
    }
}
struct UploadResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: UploadData
    
    var isValid: Bool {
        return data.video_url != nil && !data.video_url!.isEmpty
    }
}

struct UploadData: Codable {
    let video_url: String?
    let thumbnail_url: String?
    let file_size: Int?
    let mime_type: String?
    let video_id: String?
    let original_name: String?
    
    var cleanedVideoURL: String? {
        guard let url = video_url else { return nil }
        return url
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: " ", with: "%20")
    }
}

struct ForYouResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: [Reel]
    let pagination: Pagination?
    
    var validReels: [Reel] {
        return data.filter { $0.isValidVideo }
    }
    
    var hasValidReels: Bool {
        return !validReels.isEmpty
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        print("🔍 [ForYouResponse] Début décodage")
        
        statusCode = try? container.decode(Int.self, forKey: .statusCode)
        message = try? container.decode(String.self, forKey: .message)
        pagination = try? container.decode(Pagination.self, forKey: .pagination)
        
        print("📊 [ForYouResponse] Status: \(statusCode ?? 0)")
        print("📊 [ForYouResponse] Message: \(message ?? "nil")")
        
        // ✅ Décoder le tableau de reels
        do {
            let allReels = try container.decode([Reel].self, forKey: .data)
            print("📥 [ForYouResponse] \(allReels.count) reels bruts décodés")
            
            // Filtrer seulement les reels valides
            data = allReels.filter { $0.isValidVideo }
            print("✅ [ForYouResponse] \(data.count) reels valides après filtrage")
            
            // Log des reels filtrés
            if data.count < allReels.count {
                let invalidCount = allReels.count - data.count
                print("🚫 [ForYouResponse] \(invalidCount) reels invalides filtrés")
                
                allReels.forEach { reel in
                    if !reel.isValidVideo {
                        print("   ❌ Reel \(reel.reel_id) - URL: \(reel.video_url)")
                    }
                }
            }
            
            // Statistiques
            let localVideosCount = data.filter { $0.isLocalVideo }.count
            let serverVideosCount = data.filter { !$0.isLocalVideo }.count
            print("📊 [ForYouResponse] Local: \(localVideosCount), Server: \(serverVideosCount)")
            
        } catch {
            print("❌ [ForYouResponse] Erreur décodage reels: \(error)")
            
            // Debug: afficher le type d'erreur
            if let decodingError = error as? DecodingError {
                switch decodingError {
                case .keyNotFound(let key, let context):
                    print("   Clé manquante: \(key.stringValue)")
                    print("   Contexte: \(context.debugDescription)")
                case .typeMismatch(let type, let context):
                    print("   Type attendu: \(type)")
                    print("   Contexte: \(context.debugDescription)")
                case .valueNotFound(let type, let context):
                    print("   Valeur manquante: \(type)")
                    print("   Contexte: \(context.debugDescription)")
                case .dataCorrupted(let context):
                    print("   Données corrompues: \(context.debugDescription)")
                @unknown default:
                    print("   Erreur inconnue")
                }
            }
            
            data = []
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case statusCode, message, data, pagination
    }
}

struct Pagination: Codable {
    let has_more: Bool
    let next_page: Int?
    let page: Int?
    let limit: Int?
    
    var canLoadMore: Bool {
        return has_more && next_page != nil
    }
}

struct TrendingResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: [Reel]
    let pagination: PaginationInfo?
    
    var validReels: [Reel] {
        return data.filter { $0.isValidVideo }
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        statusCode = try? container.decode(Int.self, forKey: .statusCode)
        message = try? container.decode(String.self, forKey: .message)
        pagination = try? container.decode(PaginationInfo.self, forKey: .pagination)
        
        // Filtrer seulement les reels valides
        let allReels = (try? container.decode([Reel].self, forKey: .data)) ?? []
        data = allReels.filter { $0.isValidVideo }
        
        print("✅ [TrendingResponse] \(data.count)/\(allReels.count) reels valides")
    }
}

struct UserReelsResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: [Reel]
    let pagination: PaginationInfo?
    
    var validReels: [Reel] {
        return data.filter { $0.isValidVideo }
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        statusCode = try? container.decode(Int.self, forKey: .statusCode)
        message = try? container.decode(String.self, forKey: .message)
        pagination = try? container.decode(PaginationInfo.self, forKey: .pagination)
        
        // Filtrer seulement les reels valides
        let allReels = (try? container.decode([Reel].self, forKey: .data)) ?? []
        data = allReels.filter { $0.isValidVideo }
        
        print("✅ [UserReelsResponse] \(data.count)/\(allReels.count) reels valides")
    }
}

struct PaginationInfo: Codable {
    let page: Int?
    let limit: Int?
    let total: Int?
    let pages: Int?
    let has_more: Bool?
    
    var canLoadMore: Bool {
        return has_more == true
    }
}

// MARK: - Request Models

struct CreateReelRequest: Codable {
    let video_url: String
    let caption: String
    let hashtags: [String]
    let categories: [String]
    let location: String?
    let thumbnail_url: String?
    let video_duration: Int
    let visibility: String
    let ai_enhanced: Bool
    
    init(video_url: String, caption: String, hashtags: [String], categories: [String], location: String? = nil, thumbnail_url: String? = nil, video_duration: Int = 15, visibility: String = "public", ai_enhanced: Bool = false) {
        self.video_url = video_url
        self.caption = caption
        self.hashtags = hashtags
        self.categories = categories
        self.location = location
        self.thumbnail_url = thumbnail_url
        self.video_duration = video_duration
        self.visibility = visibility
        self.ai_enhanced = ai_enhanced
    }
    
    var isValid: Bool {
        return !video_url.isEmpty && !caption.isEmpty
    }
}

// MARK: - Message Response

struct MessageResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: MessageData?
    
    var isSuccess: Bool {
        return statusCode == 200 || statusCode == 201
    }
}

struct MessageData: Codable {
    let success: Bool?
    let count: Int?
    
    var operationSuccessful: Bool {
        return success == true
    }
}

// MARK: - Helper pour décoder des types inconnus
struct AnyCodable: Codable {
    let value: Any
    
    init(value: Any) {
        self.value = value
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        
        if let string = try? container.decode(String.self) {
            value = string
        } else if let int = try? container.decode(Int.self) {
            value = int
        } else if let double = try? container.decode(Double.self) {
            value = double
        } else if let bool = try? container.decode(Bool.self) {
            value = bool
        } else if let dict = try? container.decode([String: AnyCodable].self) {
            value = dict.mapValues { $0.value }
        } else if let array = try? container.decode([AnyCodable].self) {
            value = array.map { $0.value }
        } else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unsupported type")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        
        switch value {
        case let string as String:
            try container.encode(string)
        case let int as Int:
            try container.encode(int)
        case let double as Double:
            try container.encode(double)
        case let bool as Bool:
            try container.encode(bool)
        default:
            throw EncodingError.invalidValue(value, EncodingError.Context(codingPath: [], debugDescription: "Unsupported type"))
        }
    }
}

// MARK: - Extensions utiles

extension Reel: Equatable {
    static func == (lhs: Reel, rhs: Reel) -> Bool {
        return lhs.reel_id == rhs.reel_id
    }
}

extension Reel: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(reel_id)
    }
}

extension Array where Element == Reel {
    func filterValidVideos() -> [Reel] {
        return self.filter { $0.isValidVideo }
    }
    
    func filterLocalVideos() -> [Reel] {
        return self.filter { $0.isLocalVideo }
    }
    
    func filterServerVideos() -> [Reel] {
        return self.filter { !$0.isLocalVideo }
    }
}
struct ModerationInfo: Codable {
    let approved: Bool
    let confidence: Int
    let ai_enhanced: Bool?
    let ai_generated: AIGeneratedContent?
    let video_analysis: VideoAnalysis?
}

struct AIGeneratedContent: Codable {
    let caption: String?
    let hashtags: [String]?
}

struct VideoAnalysis: Codable {
    let detected_categories: [String]?
    let detected_dishes: [String]?
    let detected_content: String?
    let confidence: Int?
}
// MARK: - Share Models (Corrigés pour correspondre au backend)
struct Share: Codable, Identifiable {
    let id: String
    let user_id: String
    let platform: String
    let shared_at: Date
    let reel_id: String
    
    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case user_id, platform, shared_at, reel_id
    }
}

struct ShareReelResponse: Codable {
    let statusCode: Int
    let message: String
    let data: ShareData
}

struct ShareData: Codable {
    let shares_count: Int
    let share_url: String?
}

struct ShareStatsResponse: Codable {
    let statusCode: Int
    let message: String
    let data: ShareStatsData
}

struct ShareStatsData: Codable {
    let total_shares: Int
    let by_platform: [String: Int]
    let recent_shares: [Share]
}
extension Comment {
    var displayUsername: String {
        return user?.username ?? "user_\(user_id.prefix(8))"
    }
    
    var displayFullName: String {
        return user?.displayName ?? "Utilisateur"
    }
    
    var displayProfilePicture: String? {
        return user?.safeProfilePicture
    }
    
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: created_at, relativeTo: Date())
    }
}
