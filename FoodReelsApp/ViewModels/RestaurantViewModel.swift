import Foundation
import Combine

class RestaurantViewModel: ObservableObject {
    @Published var restaurantDetails: RestaurantDetailsResponse?
    @Published var parsedReviews: [ReviewData] = []
    @Published var isLoading = false
    @Published var showError = false
    @Published var errorMessage = ""
    @Published var isSubmittingReview = false
    @Published var hasNetworkError = false
    @Published var newReviewText = ""
    @Published var newReviewRating: Double = 5
    @Published var showReviewSuccess = false
    @Published var aiSummary: String?
    @Published var isGeneratingSummary = false
    @Published var isGeneratingTags = false
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // MARK: - Load Restaurant Details
    func loadRestaurantDetails(_ restaurantId: String) {
        isLoading = true
        hasNetworkError = false
        print("🔄 Loading restaurant details for: \(restaurantId)")
        
        restaurantService.getRestaurantDetails(restaurantId)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("❌ Error loading restaurant: \(error)")
                    self?.errorMessage = error.localizedDescription
                    self?.showError = true
                    self?.hasNetworkError = true
                }
            } receiveValue: { [weak self] details in
                print("✅ Restaurant loaded successfully")
                print("📸 Photo path: \(details.photo ?? "No photo")")
                print("🍽️ Menu items: \(details.menu.count)")
                print("⭐ Rating: \(details.rating)")
                print("📝 Reviews: \(details.reviews.count)")
                print("🏷️ Tags: \(details.tags?.count ?? 0)")
                
                self?.restaurantDetails = details
                self?.parsedReviews = self?.parseReviews(details.reviews) ?? []
                self?.hasNetworkError = false
                
                // Load AI summary if description exists
                if let description = details.description, !description.isEmpty {
                    self?.aiSummary = description
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Submit Review
    func submitReview(restaurantId: String) {
        guard !newReviewText.isEmpty else { return }
        
        isSubmittingReview = true
        let request = AddReviewRequest(rating: newReviewRating, comment: newReviewText)
        
        print("📝 Submitting review for restaurant: \(restaurantId)")
        print("⭐ Rating: \(newReviewRating)")
        print("💬 Comment: \(newReviewText)")
        
        restaurantService.addReview(restaurantId: restaurantId, request: request)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isSubmittingReview = false
                if case .failure(let error) = completion {
                    print("❌ Review submission failed: \(error)")
                    self?.errorMessage = error.localizedDescription
                    self?.showError = true
                }
            } receiveValue: { [weak self] response in
                print("✅ Review submitted successfully")
                print("🆕 New rating: \(response.newRating)")
                
                self?.newReviewText = ""
                self?.newReviewRating = 5
                self?.showReviewSuccess = true
                
                // Recharger les détails du restaurant
                self?.loadRestaurantDetails(restaurantId)
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Gemini AI Functions
    func generateCompleteSummary(restaurantId: String) {
        isGeneratingSummary = true
        
        restaurantService.generateCompleteSummary(restaurantId: restaurantId)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isGeneratingSummary = false
                if case .failure(let error) = completion {
                    print("❌ Error generating summary: \(error)")
                    self?.errorMessage = "Failed to generate summary: \(error.localizedDescription)"
                    self?.showError = true
                }
            } receiveValue: { [weak self] response in
                print("✅ AI Summary generated successfully")
                self?.aiSummary = response.summary
                // Mettre à jour la description locale
                self?.restaurantDetails?.description = response.summary
            }
            .store(in: &cancellables)
    }
    
    func generateTags(restaurantId: String) {
        isGeneratingTags = true
        
        restaurantService.generateRestaurantTags(restaurantId: restaurantId)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isGeneratingTags = false
                if case .failure(let error) = completion {
                    print("❌ Error generating tags: \(error)")
                    self?.errorMessage = "Failed to generate tags: \(error.localizedDescription)"
                    self?.showError = true
                }
            } receiveValue: { [weak self] response in
                print("✅ Tags generated successfully: \(response.tags)")
                // Mettre à jour les tags localement
                self?.restaurantDetails?.tags = response.tags
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Helper Methods
    func refreshRestaurantDetails(_ restaurantId: String) async {
        await MainActor.run {
            loadRestaurantDetails(restaurantId)
        }
    }
    
    private func parseReviews(_ reviewStrings: [String]) -> [ReviewData] {
        return reviewStrings.compactMap { reviewString in
            let parts = reviewString.split(separator: "|")
            guard parts.count >= 4 else {
                print("⚠️ Invalid review format: \(reviewString)")
                return nil
            }
            
            guard let rating = Double(parts[2]), rating >= 1 && rating <= 5 else {
                print("⚠️ Invalid rating in review: \(parts[2])")
                return nil
            }
            
            return ReviewData(
                id: String(parts[0]),
                userId: String(parts[1]),
                username: "User \(String(parts[1].prefix(4)))",
                userPhoto: nil,
                rating: rating,
                comment: String(parts[3]),
                createdAt: parts.count > 4 ? String(parts[4]) : "Recently"
            )
        }
    }
    
    // MARK: - Filter Bad Words in Real-time
    func filterReviewText(_ text: String) -> String {
        return BadWordsFilter.shared.filterBadWords(text)
    }
    
    func containsBadWords(_ text: String) -> Bool {
        return BadWordsFilter.shared.containsBadWords(text)
    }
    
}
