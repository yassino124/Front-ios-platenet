import Foundation
import Combine

class RestaurantService: ObservableObject {
    static let shared = RestaurantService()
    private let apiService = APIService.shared
    
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Helper pour récupérer le token
    private func getAuthToken() -> String? {
        return UserDefaults.standard.string(forKey: "authToken")
    }
    
    // MARK: - Restaurant Endpoints
    
    func getRestaurants() -> AnyPublisher<[Restaurant], Error> {
        return apiService.request("/restaurants", method: "GET")
    }
    
    func getRestaurantDetails(_ id: String) -> AnyPublisher<RestaurantDetailsResponse, Error> {
        return apiService.request("/restaurants/\(id)/details", method: "GET")
    }
    
    func getRestaurantAddress(_ id: String) -> AnyPublisher<RestaurantAddressResponse, Error> {
        return apiService.request("/restaurants/\(id)/adresse", method: "GET")
    }
    
    func getRestaurant(_ id: String) -> AnyPublisher<Restaurant, Error> {
        return apiService.request("/restaurants/\(id)", method: "GET")
    }
    
    func createRestaurant(_ request: CreateRestaurantRequest) -> AnyPublisher<Restaurant, Error> {
        do {
            let requestData = try JSONEncoder().encode(request)
            print("📤 Creating restaurant: \(request.name)")
            
            guard let token = getAuthToken() else {
                print("❌ No auth token found!")
                return Fail(error: URLError(.userAuthenticationRequired))
                    .eraseToAnyPublisher()
            }
            
            print("🔐 Using token for restaurant creation: \(token.prefix(20))...")
            
            return apiService.request("/restaurants", method: "POST", body: requestData, token: token)
        } catch {
            print("❌ Encoding error: \(error)")
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    func addReview(restaurantId: String, request: AddReviewRequest) -> AnyPublisher<AddReviewResponse, Error> {
        do {
            let requestData = try JSONEncoder().encode(request)
            
            guard let token = getAuthToken() else {
                return Fail(error: URLError(.userAuthenticationRequired))
                    .eraseToAnyPublisher()
            }
            
            return apiService.request("/restaurants/\(restaurantId)/reviews", method: "POST", body: requestData, token: token)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Daily Culinary News
    func getDailyCulinaryNews() -> AnyPublisher<[DailyCulinaryNews], Error> {
        return apiService.request("/restaurants/daily-news", method: "GET")
    }
    
    // MARK: - Culinary Quiz
    func getDailyCulinaryQuiz() -> AnyPublisher<CulinaryQuizResponse, Error> {
        return apiService.request("/restaurants/quiz/daily", method: "GET")
    }
    
    // MARK: - Guess The Dish
    func getGuessTheDishQuestion() -> AnyPublisher<GuessTheDishQuestion, Error> {
        return apiService.request("/restaurants/quiz/guess-the-dish", method: "GET")
    }
    
    // MARK: - Culinary Trends by City
    func getCulinaryTrendsByCity(_ city: String) -> AnyPublisher<CulinaryTrendsByCity, Error> {
        let encodedCity = city.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? city
        return apiService.request("/restaurants/trends/\(encodedCity)", method: "GET")
    }
    
    // MARK: - Recommended Restaurants
    func getRecommendedRestaurants() -> AnyPublisher<[RecommendedRestaurant], Error> {
        return apiService.request("/restaurants/recommended", method: "GET")
    }
    
    // MARK: - Gemini AI Endpoints
    
    func generateCompleteSummary(restaurantId: String) -> AnyPublisher<SummaryResponse, Error> {
        return apiService.request("/restaurants/\(restaurantId)/generate-summary", method: "POST")
    }
    
    func generateRestaurantTags(restaurantId: String) -> AnyPublisher<TagsResponse, Error> {
        return apiService.request("/restaurants/\(restaurantId)/generate-tags", method: "POST")
    }
    
    // MARK: - Chatbot
    func sendChatbotMessage(_ request: ChatbotRequest) -> AnyPublisher<ChatbotResponse, Error> {
        do {
            let requestData = try JSONEncoder().encode(request)
            return apiService.request("/restaurants/chatbot", method: "POST", body: requestData)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    // MARK: - Image Upload
    func uploadRestaurantImage(restaurantId: String, imageData: Data) -> AnyPublisher<String, Error> {
        let boundary = "Boundary-\(UUID().uuidString)"
        
        var request = URLRequest(url: URL(string: "http://localhost:3000/restaurants/\(restaurantId)/upload-photo")!)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        if let token = getAuthToken() {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            print("🔐 Using token for image upload: \(token.prefix(20))...")
        }
        
        var body = Data()
        
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"photo\"; filename=\"restaurant.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { data, response -> String in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw URLError(.badServerResponse)
                }
                
                print("📡 Image upload response: \(httpResponse.statusCode)")
                
                if let responseString = String(data: data, encoding: .utf8) {
                    print("📡 Upload response body: \(responseString)")
                }
                
                if httpResponse.statusCode == 200 {
                    return "Image uploaded successfully"
                } else {
                    throw URLError(.badServerResponse)
                }
            }
            .eraseToAnyPublisher()
    }
    
    // MARK: - Additional Methods
    
    func linkReel(restaurantId: String, reelId: String) -> AnyPublisher<[String: String], Error> {
        let request = LinkReelRequest(reelId: reelId)
        
        do {
            let requestData = try JSONEncoder().encode(request)
            guard let token = getAuthToken() else {
                return Fail(error: URLError(.userAuthenticationRequired))
                    .eraseToAnyPublisher()
            }
            
            return apiService.request("/restaurants/\(restaurantId)/link-reel", method: "POST", body: requestData, token: token)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    
    struct AddDishResponse: Codable {
        let message: String
        let dish: Dish
    }

    func addDish(restaurantId: String, dish: CreateDishDto) -> AnyPublisher<AddDishResponse, Error> {
        do {
            let requestData = try JSONEncoder().encode(dish)
            guard let token = getAuthToken() else {
                return Fail(error: URLError(.userAuthenticationRequired))
                    .eraseToAnyPublisher()
            }
            
            return apiService.request("/restaurants/\(restaurantId)/menu", method: "POST", body: requestData, token: token)
        } catch {
            return Fail(error: error).eraseToAnyPublisher()
        }
    }
    func getTrendingRestaurantsWithDetails() -> AnyPublisher<[TrendingRestaurantResponse], Error> {
        return apiService.request("/restaurants/trending/with-details", method: "GET")
    }

    // Modèle de réponse
    struct TrendingRestaurantResponse: Codable {
        let id: String
        let restaurant: Restaurant
        let tag: String
    }
    // MARK: - ✅ NOUVEAU - Suggest Dish Name (Async version)
    func suggestDishNameAsync(imageUrl: String) async throws -> [String] {
        return try await withCheckedThrowingContinuation { continuation in
            let request = SuggestDishNameRequest(imageUrl: imageUrl)
            
            do {
                let requestData = try JSONEncoder().encode(request)
                guard let token = getAuthToken() else {
                    continuation.resume(throwing: URLError(.userAuthenticationRequired))
                    return
                }
                
                apiService.request("/restaurants/suggest-dish-name", method: "POST", body: requestData, token: token)
                    .sink(
                        receiveCompletion: { completion in
                            if case .failure(let error) = completion {
                                continuation.resume(throwing: error)
                            }
                        },
                        receiveValue: { (response: SuggestDishNameResponse) in
                            continuation.resume(returning: response.suggestions)
                        }
                    )
                    .store(in: &cancellables)
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}

// MARK: - Test Method
extension RestaurantService {
    func testConnection() -> AnyPublisher<String, Error> {
        return getRestaurants()
            .map { _ in "✅ Connection successful" }
            .eraseToAnyPublisher()
    }
}
