import SwiftUI
import Combine

struct SearchScreen: View {
    @StateObject private var viewModel = SearchViewModel()
    @State private var showRestaurants = false
    @State private var selectedRestaurant: Restaurant?
    @State private var navigateToCreate = false
    @State private var navigateToDashboard = false
    @State private var navigateToFeatures = false
    @State private var navigateToChatbot = false
    @State private var navigateToGuessGame = false
    @State private var navigateToTrending = false
    
    // États pour la recherche
    @State private var searchQuery = ""
    @State private var showSearchResults = false
    @State private var activeCard: CardType = .quiz
    
    // ✅ NOUVEAU - Pour l'auto-rotation des news
    @State private var currentNewsIndex = 0
    @State private var autoScrollTimer: Timer?
    
    enum CardType {
        case quiz, news
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGray6).ignoresSafeArea()
                
                if showRestaurants {
                    restaurantsList
                } else {
                    defaultContent
                }
            }
            .navigationTitle("Discover")
            .background(
                NavigationLink(
                    destination: CreateRestaurantScreen(),
                    isActive: $navigateToCreate,
                    label: { EmptyView() }
                )
            )
            .background(
                NavigationLink(
                    destination: CulinaryFeaturesView(),
                    isActive: $navigateToFeatures,
                    label: { EmptyView() }
                )
            )
            .background(
                NavigationLink(
                    destination: ChatbotView(),
                    isActive: $navigateToChatbot,
                    label: { EmptyView() }
                )
            )
            .background(
                NavigationLink(
                    destination: GuessTheDishView(),
                    isActive: $navigateToGuessGame,
                    label: { EmptyView() }
                )
            )
            .background(
                NavigationLink(
                    destination: TrendingRestaurantsView(),
                    isActive: $navigateToTrending,
                    label: { EmptyView() }
                )
            )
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
            .sheet(isPresented: $showSearchResults) {
                SearchResultsView(
                    searchQuery: $searchQuery,
                    recipes: viewModel.searchResults,
                    onDismiss: { showSearchResults = false }
                )
            }
            .onAppear {
                startAutoScroll()
            }
            .onDisappear {
                stopAutoScroll()
            }
        }
    }
    
    private var defaultContent: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // ✅ AMÉLIORÉ - Barre de recherche avec auto-rotation des news
                enhancedSearchBarWithNews
                
                // Cartes interactives (Quiz & News)
                interactiveCardsSection
                
                // Quick Actions
                quickActionsSection
                
                // Create Restaurant Card
                createRestaurantCard
                
                // AI Features Card
                aiFeaturesCard
                
                // Trending
                trendingSection
                
                // ✅ NOUVEAU - Grille complète des news
                allNewsGridSection
                
                Spacer(minLength: 50)
            }
            .padding()
        }
    }
    
    // ✅ NOUVEAU - Barre de recherche améliorée avec auto-rotation des news
    private var enhancedSearchBarWithNews: some View {
        VStack(spacing: 16) {
            // Barre de recherche moderne
            HStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.orange)
                    .font(.system(size: 20, weight: .semibold))
                
                TextField("Search recipes, news, restaurants...", text: $searchQuery)
                    .textFieldStyle(PlainTextFieldStyle())
                    .font(.body)
                    .onSubmit {
                        performSearch()
                    }
                
                if !searchQuery.isEmpty {
                    Button {
                        withAnimation(.spring(response: 0.3)) {
                            searchQuery = ""
                            showSearchResults = false
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                            .font(.system(size: 18))
                    }
                } else {
                    Button {
                        showSearchResults = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .foregroundColor(.orange)
                            .font(.system(size: 18))
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white)
                    .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
            )
            .onTapGesture {
                if searchQuery.isEmpty {
                    showSearchResults = true
                }
            }
            
            // ✅ NOUVEAU - Section news auto-défilante
            if !viewModel.newsItems.isEmpty {
                TabView(selection: $currentNewsIndex) {
                    ForEach(Array(viewModel.newsItems.enumerated()), id: \.offset) { index, news in
                        AutoScrollingNewsCard(news: news)
                            .tag(index)
                    }
                }
                .tabViewStyle(PageTabViewStyle(indexDisplayMode: .automatic))
                .frame(height: 200)
                .cornerRadius(24)
                .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
            }
        }
    }
    
    // ✅ NOUVEAU - Grille complète des dernières news
    private var allNewsGridSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "newspaper.fill")
                    .foregroundColor(.blue)
                Text("Latest Culinary News")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button("View All") {
                    navigateToFeatures = true
                }
                .font(.subheadline)
                .foregroundColor(.orange)
            }
            
            // Grille de toutes les news
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(viewModel.newsItems) { news in
                    CompactNewsCard(news: news)
                }
            }
        }
    }
    
    // Cartes interactives (Quiz & News)
    private var interactiveCardsSection: some View {
        VStack(spacing: 12) {
            // Quiz Card
            Button {
                activeCard = .quiz
                navigateToFeatures = true
            } label: {
                InteractiveCard(
                    icon: "graduationcap.fill",
                    emoji: "🎓",
                    title: "Quiz Culinaire",
                    description: "Testez vos connaissances avec 10 questions quotidiennes",
                    colors: [Color.orange.opacity(0.8), Color.orange],
                    progress: 0.75,
                    isActive: activeCard == .quiz
                )
            }
            .buttonStyle(ScaleButtonStyle())
            
            // News Card
            Button {
                activeCard = .news
                navigateToFeatures = true
            } label: {
                InteractiveCard(
                    icon: "chart.line.uptrend.xyaxis",
                    emoji: "📰",
                    title: "Actualités",
                    description: "Découvrez les dernières tendances culinaires",
                    colors: [Color.purple.opacity(0.8), Color.purple],
                    badges: ["Nouveau", "Populaire"],
                    isActive: activeCard == .news
                )
            }
            .buttonStyle(ScaleButtonStyle())
        }
    }
    
    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Quick Actions")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(quickActions, id: \.name) { action in
                        QuickActionCard(action: action) {
                            handleQuickAction(action.name)
                        }
                    }
                }
            }
        }
    }
    
    private func handleQuickAction(_ name: String) {
        switch name {
        case "Restaurants":
            viewModel.loadRestaurants()
            showRestaurants = true
        case "Features":
            navigateToFeatures = true
        case "AI Guide":
            navigateToChatbot = true
        case "Guess Game":
            navigateToGuessGame = true
        case "Trending":
            navigateToTrending = true
        default:
            break
        }
    }
    
    private let quickActions = [
        QuickAction(name: "Restaurants", icon: "fork.knife", color: .orange),
        QuickAction(name: "Features", icon: "sparkles", color: .purple),
        QuickAction(name: "AI Guide", icon: "message.badge.filled.fill", color: .blue),
        QuickAction(name: "Guess Game", icon: "gamecontroller.fill", color: .green),
        QuickAction(name: "Trending", icon: "flame", color: .red)
    ]
    
    private var createRestaurantCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("🚀 Start Your Restaurant")
                    .font(.headline)
                    .fontWeight(.bold)
                
                Spacer()
                
                Image(systemName: "fork.knife")
                    .foregroundColor(.orange)
            }
            
            Text("Share your culinary passion with the world! Create your restaurant profile and start attracting customers.")
                .foregroundColor(.secondary)
                .lineSpacing(4)
            
            Button("Create Restaurant") {
                navigateToCreate = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 2)
    }
    
    private var aiFeaturesCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("🤖 AI Features")
                    .font(.headline)
                    .fontWeight(.bold)
                
                Spacer()
                
                Image(systemName: "sparkles")
                    .foregroundColor(.purple)
            }
            
            Text("Discover our AI-powered features: daily culinary news, interactive quizzes, city trends, and personalized restaurant recommendations!")
                .foregroundColor(.secondary)
                .lineSpacing(4)
            
            HStack(spacing: 12) {
                Button("News & Quiz") {
                    navigateToFeatures = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.purple)
                
                Button("AI Guide") {
                    navigateToChatbot = true
                }
                .buttonStyle(.bordered)
                
                Button("Guess Game") {
                    navigateToGuessGame = true
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 2)
    }
    
    private var trendingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: "flame.fill")
                    .foregroundColor(.red)
                Text("🔥 Trending This Week")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button("See All") {
                    navigateToTrending = true
                }
                .font(.caption)
                .foregroundColor(.orange)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(trendingItems, id: \.self) { item in
                        Button {
                            searchQuery = item
                            performSearch()
                        } label: {
                            Text(item)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 8)
                                .background(Color.blue.opacity(0.1))
                                .foregroundColor(.primary)
                                .cornerRadius(16)
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                    }
                }
            }
        }
    }
    
    private var restaurantsList: some View {
        VStack(spacing: 0) {
            // Header with close button
            HStack {
                Text("Restaurants")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Button("Create") {
                    navigateToCreate = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                
                Button("Close") {
                    showRestaurants = false
                    viewModel.restaurants = []
                }
                .foregroundColor(.secondary)
            }
            .padding()
            .background(Color.white)
            .shadow(color: .black.opacity(0.1), radius: 1)
            
            if viewModel.isLoading {
                ProgressView()
                    .scaleEffect(1.5)
                    .padding()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.restaurants.isEmpty {
                emptyStateView
            } else {
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(viewModel.restaurants) { restaurant in
                            Button {
                                selectedRestaurant = restaurant
                            } label: {
                                RestaurantRow(restaurant: restaurant)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .padding(.horizontal)
                        }
                    }
                    .padding(.vertical)
                }
                .background(Color(.systemGray6))
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            Image(systemName: "fork.knife")
                .font(.system(size: 64))
                .foregroundColor(.gray)
            
            Text("No restaurants found")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Text("Be the first to create one!")
                .font(.caption)
                .foregroundColor(.gray)
            
            Button("Create Restaurant") {
                navigateToCreate = true
            }
            .buttonStyle(.borderedProminent)
            .tint(.orange)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGray6))
    }
    
    private let trendingItems = [
        "Mediterranean Bowls",
        "Vegan Desserts",
        "Fusion Tacos",
        "Artisan Coffee"
    ]
    
    private func performSearch() {
        viewModel.performSearch(query: searchQuery)
        showSearchResults = true
    }
    
    // ✅ NOUVEAU - Démarrer l'auto-scroll des news
    private func startAutoScroll() {
        autoScrollTimer = Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
            withAnimation(.easeInOut(duration: 0.5)) {
                if !viewModel.newsItems.isEmpty {
                    currentNewsIndex = (currentNewsIndex + 1) % viewModel.newsItems.count
                }
            }
        }
    }
    
    // ✅ NOUVEAU - Arrêter l'auto-scroll
    private func stopAutoScroll() {
        autoScrollTimer?.invalidate()
        autoScrollTimer = nil
    }
}

// ✅ NOUVEAU - Carte news auto-défilante
struct AutoScrollingNewsCard: View {
    let news: DailyCulinaryNews
    
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            // Background image
            AsyncImage(url: URL(string: news.imageUrl)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(height: 200)
                        .clipped()
                case .failure, .empty:
                    LinearGradient(
                        colors: [Color.orange.opacity(0.6), Color.purple.opacity(0.6)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .overlay {
                        Text(getEmojiForNews(news.title))
                            .font(.system(size: 72))
                    }
                @unknown default:
                    EmptyView()
                }
            }
            
            // Gradient overlay
            LinearGradient(
                colors: [Color.clear, Color.black.opacity(0.8)],
                startPoint: .top,
                endPoint: .bottom
            )
            
            // Content
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "sparkles")
                        .foregroundColor(.yellow)
                        .font(.caption)
                    Text("TRENDING NOW")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    Spacer()
                }
                
                Text(news.title)
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .lineLimit(2)
                
                Text(news.description)
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.9))
                    .lineLimit(2)
            }
            .padding(20)
        }
        .cornerRadius(24)
    }
    
    private func getEmojiForNews(_ title: String) -> String {
        let lowercased = title.lowercased()
        if lowercased.contains("fermentation") { return "🧪" }
        if lowercased.contains("méditerranéen") { return "🫒" }
        if lowercased.contains("street food") { return "🌮" }
        if lowercased.contains("dessert") { return "🍰" }
        if lowercased.contains("vegan") { return "🥗" }
        return "🍽️"
    }
}

// ✅ NOUVEAU - Carte news compacte pour la grille
struct CompactNewsCard: View {
    let news: DailyCulinaryNews
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Image header
            AsyncImage(url: URL(string: news.imageUrl)) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(height: 120)
                        .clipped()
                case .failure, .empty:
                    ZStack {
                        LinearGradient(
                            colors: [Color.orange.opacity(0.3), Color.orange.opacity(0.5)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                        .frame(height: 120)
                        
                        Text(getEmojiForNews(news.title))
                            .font(.system(size: 48))
                    }
                @unknown default:
                    EmptyView()
                }
            }
            
            // Content
            VStack(alignment: .leading, spacing: 8) {
                Text(news.title)
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                
                Text(news.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 4, x: 0, y: 2)
    }
    
    private func getEmojiForNews(_ title: String) -> String {
        let lowercased = title.lowercased()
        if lowercased.contains("fermentation") { return "🧪" }
        if lowercased.contains("méditerranéen") { return "🫒" }
        if lowercased.contains("street food") { return "🌮" }
        if lowercased.contains("dessert") { return "🍰" }
        if lowercased.contains("vegan") { return "🥗" }
        return "🍽️"
    }
}

// MARK: - Supporting Views and Models
struct QuickAction: Identifiable {
    let id = UUID()
    let name: String
    let icon: String
    let color: Color
}

struct QuickActionCard: View {
    let action: QuickAction
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 8) {
                Image(systemName: action.icon)
                    .font(.system(size: 24))
                    .foregroundColor(.white)
                    .frame(width: 60, height: 60)
                    .background(
                        LinearGradient(
                            colors: [action.color, action.color.opacity(0.8)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .clipShape(Circle())
                
                Text(action.name)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(width: 80)
        }
    }
}

struct RestaurantRow: View {
    let restaurant: Restaurant
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Image and rating
            ZStack(alignment: .topTrailing) {
                if let photo = restaurant.photo {
                    AsyncImage(url: URL(string: "http://localhost:3000\(photo)")) { image in
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 180)
                            .clipped()
                    } placeholder: {
                        Color.orange.opacity(0.3)
                            .frame(height: 180)
                            .overlay {
                                Image(systemName: "fork.knife")
                                    .font(.system(size: 48))
                                    .foregroundColor(.white.opacity(0.8))
                            }
                    }
                } else {
                    Color.orange.opacity(0.3)
                        .frame(height: 180)
                        .overlay {
                            Image(systemName: "fork.knife")
                                .font(.system(size: 48))
                                .foregroundColor(.white.opacity(0.8))
                        }
                }
                
                // Rating badge
                HStack {
                    Image(systemName: "star.fill")
                        .font(.caption2)
                        .foregroundColor(.yellow)
                    Text(String(format: "%.1f", restaurant.rating))
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.7))
                .cornerRadius(8)
                .padding(8)
            }
            .cornerRadius(12)
            .clipped()
            
            // Content
            VStack(alignment: .leading, spacing: 8) {
                Text(restaurant.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                HStack(alignment: .top, spacing: 4) {
                    Image(systemName: "location")
                        .font(.caption)
                        .foregroundColor(.orange)
                        .padding(.top, 1)
                    Text(restaurant.address)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                
                if let description = restaurant.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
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
            .padding(.horizontal, 4)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.1), radius: 3, x: 0, y: 2)
    }
}

struct InteractiveCard: View {
    let icon: String
    let emoji: String
    let title: String
    let description: String
    let colors: [Color]
    var progress: Double?
    var badges: [String]?
    let isActive: Bool
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                }
                
                // Text Content
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text(description)
                        .font(.subheadline)
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(2)
                }
                
                // Progress or Badges
                if let progress = progress {
                    ProgressView(value: progress)
                        .tint(.white)
                        .frame(width: 180)
                } else if let badges = badges {
                    HStack(spacing: 8) {
                        ForEach(badges, id: \.self) { badge in
                            Text(badge)
                                .font(.caption)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.white.opacity(0.2))
                                .foregroundColor(.white)
                                .cornerRadius(12)
                        }
                    }
                }
            }
            
            Spacer()
            
            // Emoji
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.1))
                    .frame(width: 90, height: 90)
                
                Text(emoji)
                    .font(.system(size: 44))
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(
                colors: colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .cornerRadius(24)
        .shadow(color: isActive ? colors.first!.opacity(0.4) : .clear, radius: 8, x: 0, y: 4)
        .scaleEffect(isActive ? 1.02 : 1.0)
        .animation(.spring(response: 0.3), value: isActive)
    }
}

struct SearchResultsView: View {
    @Binding var searchQuery: String
    let recipes: [SearchRecipe]
    let onDismiss: () -> Void
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    ForEach(recipes) { recipe in
                        HStack(spacing: 12) {
                            AsyncImage(url: URL(string: recipe.imageUrl)) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 60, height: 60)
                                        .cornerRadius(12)
                                case .failure, .empty:
                                    RoundedRectangle(cornerRadius: 12)
                                        .fill(Color.orange.opacity(0.2))
                                        .frame(width: 60, height: 60)
                                        .overlay {
                                            Image(systemName: "fork.knife")
                                                .foregroundColor(.orange)
                                        }
                                @unknown default:
                                    EmptyView()
                                }
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(recipe.name)
                                    .font(.headline)
                                    .foregroundColor(.primary)
                                
                                Text(recipe.restaurant)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    HStack {
                        Image(systemName: "book.fill")
                            .foregroundColor(.orange)
                        Text("Recipes")
                    }
                }
            }
            .navigationTitle("Search Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        onDismiss()
                    }
                }
            }
        }
    }
}

struct SearchRecipe: Identifiable {
    let id = UUID()
    let name: String
    let restaurant: String
    let imageUrl: String
}

struct ScaleButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.98 : 1.0)
            .animation(.spring(response: 0.3), value: configuration.isPressed)
    }
}

// MARK: - Search ViewModel (ÉTENDU)
class SearchViewModel: ObservableObject {
    @Published var restaurants: [Restaurant] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    // Pour la recherche et les news
    @Published var newsItems: [DailyCulinaryNews] = []
    @Published var searchResults: [SearchRecipe] = []
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        loadNews()
    }
    
    func loadRestaurants() {
        isLoading = true
        errorMessage = nil
        
        restaurantService.getRestaurants()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    self?.errorMessage = error.localizedDescription
                    print("❌ Error loading restaurants: \(error)")
                }
            } receiveValue: { [weak self] restaurants in
                self?.restaurants = restaurants
                print("✅ Loaded \(restaurants.count) restaurants")
            }
            .store(in: &cancellables)
    }
    
    func loadNews() {
        restaurantService.getDailyCulinaryNews()
            .receive(on: DispatchQueue.main)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("❌ Error loading news: \(error)")
                }
            } receiveValue: { [weak self] news in
                self?.newsItems = news
                print("✅ Loaded \(news.count) news items")
            }
            .store(in: &cancellables)
    }
    
    func performSearch(query: String) {
        guard !query.isEmpty else {
            searchResults = []
            return
        }
        
        // Résultats simulés - remplacer par un appel API réel si disponible
        searchResults = [
            SearchRecipe(name: "Plat Oriental", restaurant: "Le Casdal", imageUrl: "https://images.unsplash.com/photo-1562967914-608f82629710?w=400"),
            SearchRecipe(name: "Plat Mexicaine", restaurant: "Le Coin Bouslimi", imageUrl: "https://images.unsplash.com/photo-1599974815580-ab4c8d6d0417?w=400"),
            SearchRecipe(name: "Plat Turk", restaurant: "Restaurant Sultan Ahmet", imageUrl: "https://images.unsplash.com/photo-1529042410759-befb1204b468?w=400")
        ].filter { $0.name.lowercased().contains(query.lowercased()) || $0.restaurant.lowercased().contains(query.lowercased()) }
    }
}
