import Foundation

// MARK: - Boost Enums
enum BoostType: String, Codable {
    case sponsored = "sponsored"
    case promoted = "promoted"
    case organic = "organic"
}

enum BoostStatus: String, Codable {
    case pending = "pending"
    case active = "active"
    case completed = "completed"
    case cancelled = "cancelled"
    case expired = "expired"
}

// MARK: - Boost Details
struct BoostDetails: Codable {
    let amount: Double
    let currency: String
    let duration_days: Int
    let max_impressions: Int
    let target_audience: [String]
    let boosted_at: Date?
    let expires_at: Date?
    let stripe_payment_intent_id: String?
    let stripe_receipt_url: String?
    let metadata: [String: String]?
    
    var isExpired: Bool {
        guard let expiresAt = expires_at else { return false }
        return Date() > expiresAt
    }
    
    var remainingDays: Int {
        guard let expiresAt = expires_at else { return 0 }
        let days = Calendar.current.dateComponents([.day], from: Date(), to: expiresAt).day ?? 0
        return max(0, days)
    }
    
    var progressPercentage: Double {
        guard max_impressions > 0 else { return 0 }
        return 0.0 // Sera mis à jour avec boosted_impressions
    }
}

// MARK: - Boost Request Models
struct BoostReelRequest: Codable {
    let reel_id: String
    let amount: Double
    let duration_days: Int
    let target_audience: [String]?
    
    init(reelId: String, amount: Double, durationDays: Int = 3, targetAudience: [String]? = nil) {
        self.reel_id = reelId
        self.amount = amount
        self.duration_days = durationDays
        self.target_audience = targetAudience
    }
}

struct CancelBoostRequest: Codable {
    let reel_id: String
    let confirmation: String
    
    init(reelId: String) {
        self.reel_id = reelId
        self.confirmation = "CANCEL"
    }
}

// MARK: - Boost Response Models
struct BoostReelResponse: Codable {
    let statusCode: Int
    let message: String
    let data: BoostResponseData
}

struct BoostResponseData: Codable {
    let boost_details: BoostDetails
    let payment_intent: PaymentIntentData
    let next_steps: String?
}

struct PaymentIntentData: Codable {
    let client_secret: String
    let payment_intent_id: String
    let status: String
    let amount: Double
}

struct ConfirmBoostResponse: Codable {
    let statusCode: Int
    let message: String
    let data: Reel
}

struct CancelBoostResponse: Codable {
    let statusCode: Int
    let message: String
    let data: CancelBoostData
}

struct CancelBoostData: Codable {
    let refund_amount: Double?
    let note: String?
}

// MARK: - Boost Stats Models
struct BoostStatsResponse: Codable {
    let statusCode: Int
    let message: String
    let data: BoostStats
}

struct BoostStats: Codable {
    let reel_id: String
    let boost_status: String
    let budget: BudgetInfo
    let performance: PerformanceInfo
    let metrics: MetricsInfo
    let audience: AudienceInfo
    let timeline: TimelineInfo
}

struct BudgetInfo: Codable {
    let spent: Double
    let currency: String
    let remaining_days: Int
}

struct PerformanceInfo: Codable {
    let impressions: Int
    let clicks: Int
    let engagement: Int
    let max_impressions: Int
    let impression_rate: Int
    let engagement_rate: Int
}

struct MetricsInfo: Codable {
    let cpc: String // Cost Per Click
    let cpm: String // Cost Per Mille (1000 impressions)
    let roi: Int    // Return on Investment
}

struct AudienceInfo: Codable {
    let target: [String]
    let reached: [String]
}

struct TimelineInfo: Codable {
    let boosted_at: Date?
    let expires_at: Date?
    let duration_days: Int
}

// MARK: - Active Boosted Reels Response
struct ActiveBoostedReelsResponse: Codable {
    let statusCode: Int
    let message: String
    let data: [Reel]
}

// MARK: - Boost Package (pour l'UI)
struct BoostPackage: Identifiable {
    let id = UUID()
    let name: String
    let amount: Double
    let durationDays: Int
    let estimatedImpressions: Int
    let features: [String]
    let isPopular: Bool
    
    static let packages: [BoostPackage] = [
        BoostPackage(
            name: "Starter",
            amount: 5.0,
            durationDays: 1,
            estimatedImpressions: 500,
            features: [
                "500 impressions estimées",
                "Durée: 24h",
                "Ciblage basique"
            ],
            isPopular: false
        ),
        BoostPackage(
            name: "Standard",
            amount: 12.0,
            durationDays: 3,
            estimatedImpressions: 1200,
            features: [
                "1,200 impressions estimées",
                "Durée: 3 jours",
                "Ciblage avancé",
                "Statistiques détaillées"
            ],
            isPopular: true
        ),
        BoostPackage(
            name: "Premium",
            amount: 25.0,
            durationDays: 7,
            estimatedImpressions: 2500,
            features: [
                "2,500 impressions estimées",
                "Durée: 7 jours",
                "Ciblage premium",
                "Statistiques en temps réel",
                "Priorité maximale"
            ],
            isPopular: false
        ),
        BoostPackage(
            name: "Ultra",
            amount: 50.0,
            durationDays: 14,
            estimatedImpressions: 5000,
            features: [
                "5,000 impressions estimées",
                "Durée: 14 jours",
                "Ciblage ultra précis",
                "Rapport d'analyse complet",
                "Support prioritaire"
            ],
            isPopular: false
        )
    ]
}

// MARK: - Extensions pour Reel (ajout propriétés boost)
extension Reel {
    var isBoosted: Bool {
        guard let status = try? JSONDecoder().decode(BoostStatus.self, from: Data("\"active\"".utf8)) else {
            return false
        }
        // Vérifier si le reel a un boost_status actif
        return false // À implémenter avec les vraies données
    }
    
    var boostBadgeText: String? {
        guard isBoosted else { return nil }
        return "SPONSORISÉ"
    }
    
    var boostBadgeColor: String {
        return "gold"
    }
}
