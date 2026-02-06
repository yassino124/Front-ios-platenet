import Foundation

struct User: Codable, Identifiable {
    var id: String { user_id }
    let user_id: String
    var username: String
    var email: String
    var full_name: String?
    var profile_picture: String?
    var bio: String?
    let role: String
    let account_status: String
    var preferred_categories: [String]?
    let followers_count: Int?
    let following_count: Int?
    let posts_count: Int?
    let likes_received: Int?
    let created_at: String?
    let updated_at: String?
    
    // Initializer pour le decoding
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        user_id = try container.decode(String.self, forKey: .user_id)
        username = (try? container.decode(String.self, forKey: .username)) ?? "user_\(user_id.prefix(8))"
        email = (try? container.decode(String.self, forKey: .email)) ?? ""
        full_name = try? container.decodeIfPresent(String.self, forKey: .full_name)
        profile_picture = try? container.decodeIfPresent(String.self, forKey: .profile_picture)
        bio = try? container.decodeIfPresent(String.self, forKey: .bio)
        role = (try? container.decode(String.self, forKey: .role)) ?? "user"
        account_status = (try? container.decode(String.self, forKey: .account_status)) ?? "active"
        preferred_categories = try? container.decodeIfPresent([String].self, forKey: .preferred_categories)
        followers_count = try? container.decodeIfPresent(Int.self, forKey: .followers_count)
        following_count = try? container.decodeIfPresent(Int.self, forKey: .following_count)
        posts_count = try? container.decodeIfPresent(Int.self, forKey: .posts_count)
        likes_received = try? container.decodeIfPresent(Int.self, forKey: .likes_received)
        created_at = try? container.decodeIfPresent(String.self, forKey: .created_at)
        updated_at = try? container.decodeIfPresent(String.self, forKey: .updated_at)
    }
    
    // Initializer manuel
    init(
        user_id: String,
        username: String,
        email: String,
        full_name: String? = nil,
        profile_picture: String? = nil,
        bio: String? = nil,
        role: String = "user",
        account_status: String = "active",
        preferred_categories: [String]? = nil,
        followers_count: Int? = nil,
        following_count: Int? = nil,
        posts_count: Int? = nil,
        likes_received: Int? = nil,
        created_at: String? = nil,
        updated_at: String? = nil
    ) {
        self.user_id = user_id
        self.username = username
        self.email = email
        self.full_name = full_name
        self.profile_picture = profile_picture
        self.bio = bio
        self.role = role
        self.account_status = account_status
        self.preferred_categories = preferred_categories
        self.followers_count = followers_count
        self.following_count = following_count
        self.posts_count = posts_count
        self.likes_received = likes_received
        self.created_at = created_at
        self.updated_at = updated_at
    }
    
    // Propriétés calculées
    var displayName: String {
        return "@\(username)"
    }
    
    var safeFullName: String {
        return full_name ?? "Utilisateur"
    }
    
    var isVerified: Bool {
        return account_status == "active" || account_status == "verified"
    }
    
    var isSuspended: Bool {
        return account_status == "suspended"
    }
    
    var isPendingDeletion: Bool {
        return account_status == "pending_deletion"
    }
    
    // Fonction pour créer une copie modifiée
    func copyWith(
        username: String? = nil,
        email: String? = nil,
        full_name: String? = nil,
        profile_picture: String? = nil,
        bio: String? = nil,
        preferred_categories: [String]? = nil,
        role: String? = nil
    ) -> User {
        return User(
            user_id: self.user_id,
            username: username ?? self.username,
            email: email ?? self.email,
            full_name: full_name ?? self.full_name,
            profile_picture: profile_picture ?? self.profile_picture,
            bio: bio ?? self.bio,
            role: role ?? self.role,
            account_status: self.account_status,
            preferred_categories: preferred_categories ?? self.preferred_categories,
            followers_count: self.followers_count,
            following_count: self.following_count,
            posts_count: self.posts_count,
            likes_received: self.likes_received,
            created_at: self.created_at,
            updated_at: ISO8601DateFormatter().string(from: Date())
        )
    }
}

// Extension pour les données mock
extension User {
    static let mockUser = User(
        user_id: "550e8400-e29b-41d4-a716-446655440000",
        username: "foodie_chef",
        email: "chef@food.tn",
        full_name: "Chef Ali",
        profile_picture: nil,
        bio: "Professional Chef | Recipe Creator",
        role: "chef",
        account_status: "active",
        preferred_categories: ["tunisian", "seafood", "desserts"],
        followers_count: 45200,
        following_count: 127,
        posts_count: 892,
        likes_received: 12500,
        created_at: "2024-01-01T00:00:00Z",
        updated_at: "2024-11-05T00:00:00Z"
    )
}


// Enums pour correspondre à votre NestJS
enum UserRole: String, Codable {
    case user = "user"
    case chef = "chef"
    case restaurant = "restaurant"
}

enum AccountStatus: String, Codable {
    case pending = "pending"
    case verified = "verified"
    case active = "active"
    case suspended = "suspended"
    case banned = "banned"
    case pendingDeletion = "pending_deletion"
}

enum CuisineCategory: String, Codable, CaseIterable {
    case tunisian = "tunisian"
    case mediterranean = "mediterranean"
    case italian = "italian"
    case french = "french"
    case asian = "asian"
    case mexican = "mexican"
    case middleEastern = "middle_eastern"
    case american = "american"
    case indian = "indian"
    case japanese = "japanese"
    case seafood = "seafood"
    case meat = "meat"
    case vegetarian = "vegetarian"
    case vegan = "vegan"
    case pasta = "pasta"
    case pizza = "pizza"
    case burgers = "burgers"
    case salads = "salads"
    case soups = "soups"
    case grilled = "grilled"
    case desserts = "desserts"
    case pastries = "pastries"
    case bakery = "bakery"
    case streetFood = "street_food"
    case fastFood = "fast_food"
    case fineDining = "fine_dining"
    case homeCooking = "home_cooking"
    case fusion = "fusion"
    case healthy = "healthy"
    case organic = "organic"
    case glutenFree = "gluten_free"
    case keto = "keto"
    case lowCarb = "low_carb"
    case breakfast = "breakfast"
    case brunch = "brunch"
    case lunch = "lunch"
    case dinner = "dinner"
    case snacks = "snacks"
    case drinks = "drinks"
    case cocktails = "cocktails"
    case coffee = "coffee"
    
    var displayName: String {
        switch self {
        case .tunisian: return "Tunisienne"
        case .mediterranean: return "Méditerranéenne"
        case .middleEastern: return "Moyen-Orient"
        case .streetFood: return "Street Food"
        case .fastFood: return "Fast Food"
        case .fineDining: return "Gastronomie"
        case .homeCooking: return "Cuisine Maison"
        case .glutenFree: return "Sans Gluten"
        case .lowCarb: return "Low Carb"
        default: return self.rawValue.capitalized
        }
    }
}
