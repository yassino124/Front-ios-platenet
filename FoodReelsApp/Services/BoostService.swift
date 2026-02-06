import Foundation
import Combine

class BoostService: ObservableObject {
    private let apiService = APIService.shared
    static let shared = BoostService()
    
    private init() {}
    
    // MARK: - Boost API Error
    enum BoostAPIError: Error, LocalizedError {
        case invalidRequest
        case paymentFailed(String)
        case boostAlreadyActive
        case insufficientFunds
        case unauthorized
        case serverError(String)
        
        var errorDescription: String? {
            switch self {
            case .invalidRequest:
                return "Requête invalide"
            case .paymentFailed(let message):
                return "Paiement échoué: \(message)"
            case .boostAlreadyActive:
                return "Ce reel est déjà boosté"
            case .insufficientFunds:
                return "Fonds insuffisants"
            case .unauthorized:
                return "Authentification requise"
            case .serverError(let message):
                return message
            }
        }
    }
    
    // MARK: - Boost Reel (Initialiser le boosting)
    func boostReel(_ request: BoostReelRequest, token: String) -> AnyPublisher<BoostResponseData, Error> {
        let endpoint = "/reels/boost"
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            print("🚀 [BoostService] Boosting reel: \(request.reel_id)")
            print("   Amount: $\(request.amount)")
            print("   Duration: \(request.duration_days) days")
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: BoostReelResponse) -> BoostResponseData in
                    print("✅ [BoostService] Boost initialized")
                    print("   Payment Intent ID: \(response.data.payment_intent.payment_intent_id)")
                    print("   Client Secret: \(response.data.payment_intent.client_secret.prefix(20))...")
                    
                    return response.data
                }
                .mapError { error -> Error in
                    print("❌ [BoostService] Boost failed: \(error)")
                    return error
                }
                .eraseToAnyPublisher()
        } catch {
            print("❌ [BoostService] Encoding failed: \(error)")
            return Fail(error: BoostAPIError.invalidRequest)
                .eraseToAnyPublisher()
        }
    }
    
    // MARK: - Confirm Boost Payment (Webhook/après paiement Stripe)
    func confirmBoostPayment(paymentIntentId: String, receiptUrl: String? = nil, token: String) -> AnyPublisher<Reel, Error> {
        let endpoint = "/reels/boost/confirm"
        
        var requestBody: [String: Any] = [
            "payment_intent_id": paymentIntentId
        ]
        
        if let receipt = receiptUrl {
            requestBody["receipt_url"] = receipt
        }
        
        do {
            let jsonData = try JSONSerialization.data(withJSONObject: requestBody)
            
            print("✅ [BoostService] Confirming boost payment")
            print("   Payment Intent: \(paymentIntentId)")
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: ConfirmBoostResponse) -> Reel in
                    print("🎉 [BoostService] Boost confirmed and activated!")
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: BoostAPIError.invalidRequest)
                .eraseToAnyPublisher()
        }
    }
    
    // MARK: - Cancel Boost
    func cancelBoost(_ request: CancelBoostRequest, token: String) -> AnyPublisher<CancelBoostData, Error> {
        let endpoint = "/reels/boost/cancel"
        
        do {
            let jsonData = try JSONEncoder().encode(request)
            
            print("🚫 [BoostService] Cancelling boost for: \(request.reel_id)")
            
            return apiService.apiRequest(endpoint, method: "POST", body: jsonData, token: token)
                .tryMap { (response: CancelBoostResponse) -> CancelBoostData in
                    print("✅ [BoostService] Boost cancelled")
                    if let refund = response.data.refund_amount {
                        print("   Refund: $\(refund)")
                    }
                    return response.data
                }
                .eraseToAnyPublisher()
        } catch {
            return Fail(error: BoostAPIError.invalidRequest)
                .eraseToAnyPublisher()
        }
    }
    
    // MARK: - Get Boost Stats
    func getBoostStats(reelId: String, startDate: String? = nil, endDate: String? = nil, token: String) -> AnyPublisher<BoostStats, Error> {
        var endpoint = "/reels/boost/stats/\(reelId)"
        
        var queryParams: [String] = []
        if let start = startDate {
            queryParams.append("start_date=\(start)")
        }
        if let end = endDate {
            queryParams.append("end_date=\(end)")
        }
        
        if !queryParams.isEmpty {
            endpoint += "?" + queryParams.joined(separator: "&")
        }
        
        print("📊 [BoostService] Fetching boost stats: \(reelId)")
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: BoostStatsResponse) -> BoostStats in
                print("✅ [BoostService] Stats received")
                print("   Impressions: \(response.data.performance.impressions)/\(response.data.performance.max_impressions)")
                print("   Engagement Rate: \(response.data.performance.engagement_rate)%")
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Get Active Boosted Reels
    func getActiveBoostedReels(limit: Int = 10, token: String) -> AnyPublisher<[Reel], Error> {
        let endpoint = "/reels/boost/active?limit=\(limit)"
        
        print("🔥 [BoostService] Fetching active boosted reels")
        
        return apiService.apiRequest(endpoint, method: "GET", token: token)
            .tryMap { (response: ActiveBoostedReelsResponse) -> [Reel] in
                print("✅ [BoostService] \(response.data.count) boosted reels found")
                return response.data
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Helper: Calculate Estimated Impressions
    func calculateEstimatedImpressions(amount: Double) -> Int {
        // Formule: ~100 impressions par dollar
        return Int(amount * 100)
    }
    
    // MARK: - Helper: Validate Boost Request
    func validateBoostRequest(_ request: BoostReelRequest) -> Result<Void, BoostAPIError> {
        // Montant minimum
        guard request.amount >= 5.0 else {
            return .failure(.invalidRequest)
        }
        
        // Durée valide
        guard request.duration_days >= 1 && request.duration_days <= 30 else {
            return .failure(.invalidRequest)
        }
        
        // Reel ID valide
        guard !request.reel_id.isEmpty else {
            return .failure(.invalidRequest)
        }
        
        return .success(())
    }
    
    // MARK: - Helper: Format Currency
    func formatCurrency(_ amount: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        return formatter.string(from: NSNumber(value: amount)) ?? "$\(amount)"
    }
    
    // MARK: - Helper: Format Impressions
    func formatImpressions(_ count: Int) -> String {
        if count >= 1_000_000 {
            return String(format: "%.1fM", Double(count) / 1_000_000.0)
        } else if count >= 1_000 {
            return String(format: "%.1fK", Double(count) / 1_000.0)
        } else {
            return "\(count)"
        }
    }
}
