import Foundation
import UIKit

// MARK: - Restaurant Models
struct Restaurant: Codable, Identifiable {
    let id: String
    let name: String
    let address: String
    let description: String?
    let photos: [String]?
    let predefinedPhoto: String?
    let ownerId: String
    let ownerUsername: String
    let rating: Double
    let reviews: [String]?
    let menu: [Dish]?
    let reels: [String]?
    let tags: [String]?
    
    var photo: String? {
        if let firstPhoto = photos?.first, !firstPhoto.isEmpty {
            return firstPhoto
        }
        return predefinedPhoto
    }
    
    var photoURL: URL? {
        guard let photoPath = photo else { return nil }
        if photoPath.starts(with: "http") {
            return URL(string: photoPath)
        }
        return URL(string: "http://localhost:3000\(photoPath.hasPrefix("/") ? photoPath : "/\(photoPath)")")
    }
}

struct Dish: Codable, Identifiable {
    let id: String
    let name: String
    let description: String?
    let price: Double?
    let image: String?
    
    var imageURL: URL? {
        guard let imagePath = image, !imagePath.isEmpty else { return nil }
        if imagePath.starts(with: "http") {
            return URL(string: imagePath)
        }
        return URL(string: "http://localhost:3000\(imagePath.hasPrefix("/") ? imagePath : "/\(imagePath)")")
    }
}

// MARK: - DTOs for API
struct CreateRestaurantRequest: Codable {
    let name: String
    let address: String
    let description: String?
    let photo: String
    let menu: [CreateDishDto]?
}

struct CreateDishDto: Codable {
    let name: String
    let description: String?
    let price: Double?
    let image: String?
}

struct AddReviewRequest: Codable {
    let rating: Double
    let comment: String
}

struct AddReviewResponse: Codable {
    let message: String
    let reviewId: String
    let userId: String
    let newRating: Double
}

struct LinkReelRequest: Codable {
    let reelId: String
}

// MARK: - Suggest Dish Name (AI)
struct SuggestDishNameRequest: Codable {
    let imageUrl: String
}

struct SuggestDishNameResponse: Codable {
    let suggestions: [String]
    let count: Int
}

// MARK: - Daily Culinary News
struct DailyCulinaryNews: Codable, Identifiable {
    let id = UUID()
    let title: String
    let imageUrl: String
    let description: String
    
    enum CodingKeys: String, CodingKey {
        case title, imageUrl, description
    }
}

// MARK: - Culinary Quiz
struct CulinaryQuizQuestion: Codable, Identifiable {
    let id: String
    let question: String
    let imageUrl: String
    let options: [String]
    let correctAnswer: Int
    let explanation: String
    let difficulty: String
    let category: String
}

struct CulinaryQuizResponse: Codable {
    let quiz: [CulinaryQuizQuestion]
    let count: Int
    let date: String
}

// MARK: - Guess the Dish
struct GuessTheDishQuestion: Codable, Identifiable {
    let id: String
    let question: String
    let imageUrl: String
    let options: [String]
    let correctAnswer: Int
    let explanation: String
    let difficulty: String
}

// MARK: - Culinary Trends
struct CulinaryTrend: Codable, Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let category: String
    let popularity: String
    
    enum CodingKeys: String, CodingKey {
        case title, description, category, popularity
    }
}

struct PopularDish: Codable, Identifiable {
    let id = UUID()
    let name: String
    let description: String
    
    enum CodingKeys: String, CodingKey {
        case name, description
    }
}

struct RestaurantType: Codable, Identifiable {
    let id = UUID()
    let description: String
    
    enum CodingKeys: String, CodingKey {
        case description
    }
}

struct CulinaryTrendsByCity: Codable {
    let city: String
    let cityImageUrl: String?
    let trends: [CulinaryTrend]
    let popularDishes: [PopularDish]
    let restaurantTypes: [RestaurantType]
    let summary: String
}

// MARK: - Chatbot Models
struct ChatbotRequest: Codable {
    let peopleCount: Int?
    let profile: String?
    let budget: String?
    let availability: String?
    let cuisine: String?
    let dietaryRestrictions: String?
}

struct ChatbotMenuSuggestion: Codable, Identifiable {
    let id = UUID()
    let name: String
    let price: Double?
    
    enum CodingKeys: String, CodingKey {
        case name, price
    }
}

struct ChatbotRecommendation: Codable, Identifiable {
    let id: String
    let name: String
    let matchReason: String
    let menuSuggestions: [ChatbotMenuSuggestion]
    let estimatedCostPerPerson: String?
    let availabilityNote: String?
    let friendlyMessage: String?
}

struct ChatbotResponse: Codable {
    let status: String
    let step: String
    let question: String?
    let context: ChatbotContext?
    let recommendations: [ChatbotRecommendation]?
    let message: String?
}

struct ChatbotContext: Codable {
    let peopleCount: Int?
    let profile: String?
    let budget: String?
    let availability: String?
    let cuisine: String?
    let dietaryRestrictions: String?
}

// MARK: - Response Models
struct RestaurantDetailsResponse: Codable {
    let id: String
    let name: String
    let address: String
    var description: String?
    let photo: String?
    let photos: [String]?
    let predefinedPhoto: String?
    let ownerId: String
    let ownerUsername: String
    let rating: Double
    let reviews: [String]
    let menu: [Dish]
    let reels: [String]
    var tags: [String]? // ✅ Changé de 'let' à 'var' pour permettre la modification
    
    var mainPhotoURL: URL? {
        if let photo = photo, !photo.isEmpty {
            return createURL(from: photo)
        } else if let firstPhoto = photos?.first, !firstPhoto.isEmpty {
            return createURL(from: firstPhoto)
        } else if let predefined = predefinedPhoto, !predefined.isEmpty {
            return createURL(from: predefined)
        }
        return nil
    }
    
    private func createURL(from path: String) -> URL? {
        if path.starts(with: "http") {
            return URL(string: path)
        }
        return URL(string: "http://localhost:3000\(path.hasPrefix("/") ? path : "/\(path)")")
    }
}

struct RestaurantAddressResponse: Codable {
    let address: String
}

struct SummaryResponse: Codable {
    let restaurantId: String
    let restaurantName: String
    let summary: String
}

struct DescriptionResponse: Codable {
    let restaurantId: String
    let restaurantName: String
    let generatedDescription: String
}

struct RecommendedRestaurant: Codable, Identifiable {
    let id: String
    let tag: String
}

struct TagsResponse: Codable {
    let restaurantId: String
    let restaurantName: String
    let tags: [String]
    let count: Int
}

// MARK: - Review Data Model
struct ReviewData: Identifiable {
    let id: String
    let userId: String
    let username: String
    let userPhoto: String?
    let rating: Double
    let comment: String
    let createdAt: String
}

struct DishUI: Identifiable {
    let id = UUID()
    var name: String
    var description: String
    var price: String
    var image: UIImage?
}

// MARK: - Bad Words Filter
class BadWordsFilter {
    static let shared = BadWordsFilter()
    
    private let badWords: [String] = [
        "insulte", "gros mot", "violence", "haine", "racisme",
        "sexisme", "con", "connard", "putain", "merde", "salope",
        "fuck", "shit", "asshole", "bitch", "damn", "hell"
    ]
    
    func containsBadWords(_ text: String) -> Bool {
        let lowercasedText = text.lowercased()
        return badWords.contains { badWord in
            lowercasedText.contains(badWord.lowercased())
        }
    }
    
    func filterBadWords(_ text: String) -> String {
        var filteredText = text
        for badWord in badWords {
            filteredText = filteredText.replacingOccurrences(
                of: badWord,
                with: String(repeating: "*", count: badWord.count),
                options: .caseInsensitive
            )
        }
        return filteredText
    }
}
