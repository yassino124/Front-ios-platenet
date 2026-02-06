//
//  TrendingRestaurantsView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 6/12/2025.
//

import SwiftUI
import Combine

struct TrendingRestaurantsView: View {
    @StateObject private var viewModel = TrendingRestaurantsViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var selectedRestaurant: Restaurant?
    
    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Content
                if viewModel.isLoading {
                    loadingView
                } else if viewModel.trendingRestaurants.isEmpty {
                    emptyStateView
                } else {
                    restaurantsListView
                }
            }
        }
        .navigationTitle("Trending Restaurants")
        .navigationBarTitleDisplayMode(.inline)
        .background(
            NavigationLink(
                destination: Group {
                    if let restaurant = selectedRestaurant {
                        RestaurantScreen(restaurantId: restaurant.id)
                    }
                },
                isActive: Binding(
                    get: { selectedRestaurant != nil },
                    set: { if !$0 { selectedRestaurant = nil } }
                ),
                label: { EmptyView() }
            )
        )
        .onAppear {
            viewModel.loadTrendingRestaurants()
        }
        .refreshable {
            await viewModel.refreshTrendingRestaurants()
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "flame.fill")
                    .font(.title2)
                    .foregroundColor(.red)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Trending Now")
                        .font(.title3)
                        .fontWeight(.bold)
                    
                    Text("\(viewModel.trendingRestaurants.count) restaurants")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            // Filter Chips
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    FilterChip(
                        text: "All",
                        isSelected: viewModel.selectedFilter == .all,
                        count: viewModel.allRestaurants.count,
                        color: .blue
                    ) {
                        viewModel.filterRestaurants(.all)
                    }
                    
                    FilterChip(
                        text: "🔥 Hot",
                        isSelected: viewModel.selectedFilter == .hot,
                        count: viewModel.hotCount,
                        color: .red
                    ) {
                        viewModel.filterRestaurants(.hot)
                    }
                    
                    FilterChip(
                        text: "⭐ Average",
                        isSelected: viewModel.selectedFilter == .average,
                        count: viewModel.averageCount,
                        color: .orange
                    ) {
                        viewModel.filterRestaurants(.average)
                    }
                    
                    FilterChip(
                        text: "❄️ Cold",
                        isSelected: viewModel.selectedFilter == .cold,
                        count: viewModel.coldCount,
                        color: .gray
                    ) {
                        viewModel.filterRestaurants(.cold)
                    }
                }
            }
        }
        .padding()
        .background(Color.white)
        .shadow(radius: 2)
    }
    
    // MARK: - Loading View
    private var loadingView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Loading trending restaurants...")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Empty State
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "flame.fill")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No trending restaurants")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Check back later for updates")
                .font(.caption)
                .foregroundColor(.secondary)
            
            Button("Refresh") {
                viewModel.loadTrendingRestaurants()
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // MARK: - Restaurants List
    private var restaurantsListView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(viewModel.trendingRestaurants) { item in
                    TrendingRestaurantCard(
                        restaurant: item.restaurant,
                        tag: item.tag
                    ) {
                        selectedRestaurant = item.restaurant
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
    }
}

// MARK: - Filter Chip
struct FilterChip: View {
    let text: String
    let isSelected: Bool
    let count: Int
    let color: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Text(text)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Text("\(count)")
                    .font(.caption)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(isSelected ? Color.white.opacity(0.3) : color.opacity(0.2))
                    .cornerRadius(8)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(isSelected ? color : Color.gray.opacity(0.1))
            .foregroundColor(isSelected ? .white : .primary)
            .cornerRadius(20)
        }
    }
}

// MARK: - Trending Restaurant Card
struct TrendingRestaurantCard: View {
    let restaurant: Restaurant
    let tag: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                // Image with tag badge
                ZStack(alignment: .topTrailing) {
                    if let photo = restaurant.photo {
                        AsyncImage(url: URL(string: "http://localhost:3000\(photo)")) { image in
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipped()
                        } placeholder: {
                            Color.orange.opacity(0.3)
                                .frame(height: 200)
                                .overlay {
                                    ProgressView()
                                }
                        }
                    } else {
                        Color.orange.opacity(0.3)
                            .frame(height: 200)
                            .overlay {
                                Image(systemName: "fork.knife")
                                    .font(.system(size: 48))
                                    .foregroundColor(.white.opacity(0.8))
                            }
                    }
                    
                    // Tag Badge
                    TagBadge(tag: tag)
                        .padding(12)
                }
                
                // Content
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(restaurant.name)
                            .font(.headline)
                            .foregroundColor(.primary)
                            .lineLimit(1)
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundColor(.yellow)
                            
                            Text(String(format: "%.1f", restaurant.rating))
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundColor(.primary)
                        }
                    }
                    
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.caption2)
                            .foregroundColor(.orange)
                        
                        Text(restaurant.address)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(1)
                    }
                    
                    if let description = restaurant.description, !description.isEmpty {
                        Text(description)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .lineLimit(2)
                    }
                    
                    // Tags
                    if let tags = restaurant.tags, !tags.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(tags.prefix(3), id: \.self) { tag in
                                    Text(tag)
                                        .font(.caption2)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color.orange.opacity(0.1))
                                        .foregroundColor(.orange)
                                        .cornerRadius(8)
                                }
                            }
                        }
                    }
                    
                    HStack {
                        Text("\(restaurant.reviews?.count ?? 0) reviews")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        
                        Spacer()
                        
                        HStack(spacing: 4) {
                            Text("View Details")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.orange)
                            
                            Image(systemName: "chevron.right")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }
                }
                .padding()
            }
            .background(Color.white)
            .cornerRadius(16)
            .shadow(radius: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Tag Badge
struct TagBadge: View {
    let tag: String
    
    var tagColor: Color {
        switch tag.lowercased() {
        case "hot": return .red
        case "average": return .orange
        case "cold": return .gray
        default: return .blue
        }
    }
    
    var tagIcon: String {
        switch tag.lowercased() {
        case "hot": return "flame.fill"
        case "average": return "star.fill"
        case "cold": return "snowflake"
        default: return "circle.fill"
        }
    }
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: tagIcon)
                .font(.caption2)
            
            Text(tag.uppercased())
                .font(.caption)
                .fontWeight(.bold)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(tagColor)
        )
        .foregroundColor(.white)
        .shadow(radius: 2)
    }
}

// MARK: - Trending Item Model
struct TrendingRestaurantItem: Identifiable {
    let id: String
    let restaurant: Restaurant
    let tag: String
}

// MARK: - Filter Type
enum RestaurantFilter {
    case all, hot, average, cold
}

// MARK: - Trending Restaurants ViewModel
// MARK: - Trending Restaurants ViewModel
class TrendingRestaurantsViewModel: ObservableObject {
    @Published var allRestaurants: [TrendingRestaurantItem] = []
    @Published var trendingRestaurants: [TrendingRestaurantItem] = []
    @Published var isLoading = false
    @Published var selectedFilter: RestaurantFilter = .all
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    private var recommendedList: [RecommendedRestaurant] = []
    private var restaurantsDict: [String: Restaurant] = [:]
    
    var hotCount: Int {
        allRestaurants.filter { $0.tag.lowercased() == "hot" }.count
    }
    
    var averageCount: Int {
        allRestaurants.filter { $0.tag.lowercased() == "average" }.count
    }
    
    var coldCount: Int {
        allRestaurants.filter { $0.tag.lowercased() == "cold" }.count
    }
    
    func loadTrendingRestaurants() {
        isLoading = true
        
        // Créer un groupe de publishers pour charger les deux sources en parallèle
        let restaurantsPublisher = restaurantService.getRestaurants()
        let recommendedPublisher = restaurantService.getRecommendedRestaurants()
        
        // Combiner les deux publishers
        Publishers.Zip(restaurantsPublisher, recommendedPublisher)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("❌ Error loading trending restaurants: \(error)")
                }
            } receiveValue: { [weak self] (restaurants, recommended) in
                guard let self = self else { return }
                
                // 1. Créer un dictionnaire des restaurants par ID
                self.restaurantsDict = Dictionary(uniqueKeysWithValues:
                    restaurants.map { ($0.id, $0) }
                )
                
                // 2. Combiner les restaurants avec leurs tags
                let items: [TrendingRestaurantItem] = recommended.compactMap { rec in
                    guard let restaurant = self.restaurantsDict[rec.id] else {
                        // Si le restaurant n'existe pas dans la liste, créer un restaurant factice
                        let dummyRestaurant = Restaurant(
                            id: rec.id,
                            name: "Restaurant \(rec.tag.capitalized)",
                            address: "Adresse inconnue",
                            description: "Restaurant classé comme \(rec.tag)",
                            //photo: nil,
                            photos: [],
                            predefinedPhoto: nil,
                            ownerId: "",
                            ownerUsername: "",
                            rating: rec.tag == "hot" ? 4.5 : rec.tag == "average" ? 3.0 : 2.0,
                            reviews: [],
                            menu: [],
                            reels: [],
                            tags: [rec.tag]
                        )
                        return TrendingRestaurantItem(
                            id: rec.id,
                            restaurant: dummyRestaurant,
                            tag: rec.tag
                        )
                    }
                    
                    return TrendingRestaurantItem(
                        id: rec.id,
                        restaurant: restaurant,
                        tag: rec.tag
                    )
                }
                
                // 3. Trier: d'abord les "hot", puis "average", puis "cold"
                self.allRestaurants = items.sorted { item1, item2 in
                    let order: [String: Int] = ["hot": 0, "average": 1, "cold": 2]
                    return order[item1.tag.lowercased()] ?? 3 < order[item2.tag.lowercased()] ?? 3
                }
                
                // 4. Appliquer le filtre
                self.filterRestaurants(.all)
                
                print("✅ Loaded \(items.count) trending restaurants")
                print("🔥 Hot: \(self.hotCount), ⭐ Average: \(self.averageCount), ❄️ Cold: \(self.coldCount)")
            }
            .store(in: &cancellables)
    }
    
    func filterRestaurants(_ filter: RestaurantFilter) {
        selectedFilter = filter
        
        switch filter {
        case .all:
            trendingRestaurants = allRestaurants
        case .hot:
            trendingRestaurants = allRestaurants.filter { $0.tag.lowercased() == "hot" }
        case .average:
            trendingRestaurants = allRestaurants.filter { $0.tag.lowercased() == "average" }
        case .cold:
            trendingRestaurants = allRestaurants.filter { $0.tag.lowercased() == "cold" }
        }
        
        print("🔍 Filtered to \(filter): \(trendingRestaurants.count) restaurants")
    }
    
    func refreshTrendingRestaurants() async {
        await MainActor.run {
            loadTrendingRestaurants()
        }
    }
}
