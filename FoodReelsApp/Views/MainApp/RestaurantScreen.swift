import SwiftUI
import Combine

struct RestaurantScreen: View {
    let restaurantId: String
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel = RestaurantViewModel()
    @State private var showingReviewSheet = false
    @State private var showingAISummary = false
    
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // Header Image
                restaurantHeaderImage
                
                // Restaurant Info Card
                restaurantInfoCard
                
                // AI Summary Section
                aiSummarySection
                
                // Action Buttons
                actionButtons
                
                // Menu Section
                if let menu = viewModel.restaurantDetails?.menu, !menu.isEmpty {
                    menuSection(menu)
                }
                
                // Reviews Section
                reviewsSection
            }
            .padding(.vertical)
        }
        .navigationTitle("Restaurant Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        generateAISummary()
                    } label: {
                        Label("Generate AI Summary", systemImage: "sparkles")
                    }
                    
                    Button {
                        generateTags()
                    } label: {
                        Label("Generate Tags", systemImage: "tag.fill")
                    }
                    
                    Button {
                        showingReviewSheet = true
                    } label: {
                        Label("Add Review", systemImage: "star.fill")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.orange)
                }
            }
        }
        .onAppear {
            print("🔄 Loading restaurant: \(restaurantId)")
            viewModel.loadRestaurantDetails(restaurantId)
        }
        .overlay {
            if viewModel.isLoading {
                ProgressView()
                    .scaleEffect(1.5)
                    .padding()
                    .background(Color.black.opacity(0.8))
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage)
        }
        .alert("Success", isPresented: $viewModel.showReviewSuccess) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Review submitted successfully!")
        }
        .sheet(isPresented: $showingReviewSheet) {
            AddReviewView(restaurantId: restaurantId, viewModel: viewModel)
        }
        .sheet(isPresented: $showingAISummary) {
            AISummaryView(summary: viewModel.aiSummary ?? "No summary available")
        }
        .refreshable {
            await viewModel.refreshRestaurantDetails(restaurantId)
        }
    }
    
    // MARK: - Header Image
    private var restaurantHeaderImage: some View {
        Group {
            if let restaurant = viewModel.restaurantDetails {
                if let photoURL = restaurant.mainPhotoURL {
                    AsyncImage(url: photoURL) { phase in
                        switch phase {
                        case .empty:
                            Color.orange.opacity(0.3)
                                .frame(height: 250)
                                .overlay {
                                    ProgressView()
                                        .tint(.orange)
                                }
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(height: 250)
                                .clipped()
                        case .failure:
                            placeholderHeader
                        @unknown default:
                            placeholderHeader
                        }
                    }
                    .cornerRadius(16)
                    .padding(.horizontal)
                } else {
                    placeholderHeader
                }
            } else {
                placeholderHeader
            }
        }
    }
    
    private var placeholderHeader: some View {
        Color.orange.opacity(0.3)
            .frame(height: 250)
            .overlay {
                VStack(spacing: 12) {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.orange)
                    Text("No photo available")
                        .font(.headline)
                        .foregroundColor(.orange)
                }
            }
            .cornerRadius(16)
            .padding(.horizontal)
    }
    
    // MARK: - Restaurant Info Card
    private var restaurantInfoCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let restaurant = viewModel.restaurantDetails {
                Text(restaurant.name)
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                // Tags Section
                if let tags = restaurant.tags, !tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(tags, id: \.self) { tag in
                                Text(tag)
                                    .font(.caption)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.orange.opacity(0.2))
                                    .foregroundColor(.orange)
                                    .cornerRadius(16)
                            }
                        }
                    }
                }
                
                HStack {
                    Image(systemName: "location.fill")
                        .foregroundColor(.orange)
                    Text(restaurant.address)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                    
                    Spacer()
                }
                
                HStack {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                    Text(String(format: "%.1f", restaurant.rating))
                        .fontWeight(.bold)
                    
                    Text("(\(viewModel.parsedReviews.count) reviews)")
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    if restaurant.photo != nil || !(restaurant.photos?.isEmpty ?? true) {
                        HStack {
                            Image(systemName: "photo.circle.fill")
                                .foregroundColor(.blue)
                            Text("With photo")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                }
                
                if let description = restaurant.description, !description.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("About")
                            .font(.headline)
                            .foregroundColor(.primary)
                        Text(description)
                            .foregroundColor(.secondary)
                            .lineSpacing(4)
                    }
                }
                
                HStack {
                    Image(systemName: "person.circle.fill")
                        .foregroundColor(.green)
                    Text("Owner: \(restaurant.ownerUsername)")
                        .foregroundColor(.secondary)
                    
                    Spacer()
                }
            } else {
                // Skeleton loading
                VStack(alignment: .leading, spacing: 16) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 20)
                        .cornerRadius(4)
                    
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 16)
                        .cornerRadius(4)
                    
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 16)
                        .cornerRadius(4)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
        .padding(.horizontal)
    }
    
    // MARK: - AI Summary Section
    private var aiSummarySection: some View {
        Group {
            if let summary = viewModel.aiSummary {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(.purple)
                        Text("AI Summary")
                            .font(.headline)
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        Button {
                            showingAISummary = true
                        } label: {
                            Text("View Full")
                                .font(.caption)
                                .foregroundColor(.purple)
                        }
                    }
                    
                    Text(summary)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                }
                .padding()
                .background(Color.purple.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
            } else if viewModel.isGeneratingSummary {
                HStack {
                    ProgressView()
                        .scaleEffect(0.8)
                    Text("Generating AI Summary...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
            }
        }
    }
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button {
                showingReviewSheet = true
            } label: {
                HStack {
                    Image(systemName: "star.fill")
                    Text("Add Review")
                }
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.orange)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
            
            Button {
                generateAISummary()
            } label: {
                HStack {
                    Image(systemName: "sparkles")
                    Text("AI Summary")
                }
                .fontWeight(.semibold)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.purple)
                .foregroundColor(.white)
                .cornerRadius(12)
            }
        }
        .padding(.horizontal)
    }
    
    // MARK: - Menu Section
    private func menuSection(_ menu: [Dish]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Menu")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text("\(menu.count) dishes")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal)
            
            LazyVStack(spacing: 12) {
                ForEach(menu) { dish in
                    DishCard(dish: dish)
                        .padding(.horizontal)
                }
            }
        }
    }
    
    // MARK: - Reviews Section
    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Customer Reviews")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                
                Spacer()
                
                if let rating = viewModel.restaurantDetails?.rating {
                    HStack {
                        Image(systemName: "star.fill")
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f/5", rating))
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                    }
                }
            }
            .padding(.horizontal)
            
            if viewModel.parsedReviews.isEmpty {
                emptyReviewsView
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.parsedReviews.prefix(5)) { review in
                        ReviewCard(review: review)
                            .padding(.horizontal)
                    }
                    
                    if viewModel.parsedReviews.count > 5 {
                        Button("See All Reviews") {
                            // Show all reviews
                        }
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                        .padding()
                    }
                }
            }
        }
    }
    
    private var emptyReviewsView: some View {
        VStack(spacing: 12) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40))
                .foregroundColor(.gray)
            Text("No reviews yet")
                .foregroundColor(.secondary)
            Text("Be the first to share your experience!")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.gray.opacity(0.1))
        .cornerRadius(12)
        .padding(.horizontal)
    }
    
    private func generateAISummary() {
        viewModel.generateCompleteSummary(restaurantId: restaurantId)
    }
    
    private func generateTags() {
        viewModel.generateTags(restaurantId: restaurantId)
    }
}

// MARK: - Supporting Views

struct DishCard: View {
    let dish: Dish
    
    var body: some View {
        HStack(spacing: 12) {
            if let imageUrl = dish.imageURL {
                AsyncImage(url: imageUrl) { phase in
                    switch phase {
                    case .empty:
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.gray.opacity(0.3))
                            .frame(width: 80, height: 80)
                            .overlay {
                                ProgressView()
                                    .tint(.orange)
                            }
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 80, height: 80)
                            .cornerRadius(10)
                    case .failure:
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.orange.opacity(0.2))
                            .frame(width: 80, height: 80)
                            .overlay {
                                Image(systemName: "fork.knife.circle")
                                    .foregroundColor(.orange)
                                    .font(.title2)
                            }
                    @unknown default:
                        EmptyView()
                    }
                }
            } else {
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.orange.opacity(0.2))
                    .frame(width: 80, height: 80)
                    .overlay {
                        VStack(spacing: 4) {
                            Image(systemName: "fork.knife.circle.fill")
                                .foregroundColor(.orange)
                            Text("No image")
                                .font(.caption2)
                                .foregroundColor(.orange)
                        }
                    }
            }
            
            VStack(alignment: .leading, spacing: 6) {
                Text(dish.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                if let description = dish.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }
                
                if let price = dish.price {
                    Text(String(format: "%.2f TND", price))
                        .font(.subheadline)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                }
            }
            
            Spacer()
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(radius: 1)
    }
}

struct ReviewCard: View {
    let review: ReviewData
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                defaultAvatar
                
                VStack(alignment: .leading) {
                    Text(review.username)
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    HStack {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= Int(review.rating) ? "star.fill" : "star")
                                .foregroundColor(star <= Int(review.rating) ? .yellow : .gray)
                                .font(.caption)
                        }
                        
                        if !review.createdAt.isEmpty {
                            Text("• \(review.createdAt)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Spacer()
            }
            
            if !review.comment.isEmpty {
                Text(review.comment)
                    .foregroundColor(.secondary)
                    .lineSpacing(4)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .shadow(radius: 1)
    }
    
    private var defaultAvatar: some View {
        Circle()
            .fill(Color.orange)
            .frame(width: 40, height: 40)
            .overlay {
                Text(String(review.username.prefix(1)).uppercased())
                    .foregroundColor(.white)
                    .fontWeight(.bold)
            }
    }
}

// MARK: - Add Review View
struct AddReviewView: View {
    let restaurantId: String
    @ObservedObject var viewModel: RestaurantViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var comment = ""
    @State private var rating: Double = 5
    @State private var showBadWordsWarning = false
    
    var body: some View {
        NavigationView {
            Form {
                Section("Your Rating") {
                    HStack {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= Int(rating) ? "star.fill" : "star")
                                .foregroundColor(star <= Int(rating) ? .yellow : .gray)
                                .font(.title2)
                                .onTapGesture {
                                    withAnimation {
                                        rating = Double(star)
                                    }
                                }
                        }
                        
                        Spacer()
                        
                        Text("\(Int(rating))/5")
                            .fontWeight(.semibold)
                            .foregroundColor(.orange)
                    }
                    .padding(.vertical, 8)
                }
                
                Section("Your Review") {
                    TextField("Share your experience...", text: $comment, axis: .vertical)
                        .lineLimit(4...8)
                        .onChange(of: comment) { newValue in
                            if viewModel.containsBadWords(newValue) {
                                showBadWordsWarning = true
                                comment = viewModel.filterReviewText(newValue)
                            }
                        }
                    
                    if showBadWordsWarning {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text("Inappropriate language detected")
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                Section {
                    Button {
                        submitReview()
                    } label: {
                        if viewModel.isSubmittingReview {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                        } else {
                            Text("Submit Review")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .disabled(comment.isEmpty || viewModel.isSubmittingReview || viewModel.containsBadWords(comment))
                }
            }
            .navigationTitle("Add Review")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(viewModel.errorMessage)
            }
        }
    }
    
    private func submitReview() {
        viewModel.newReviewText = comment
        viewModel.newReviewRating = rating
        viewModel.submitReview(restaurantId: restaurantId)
        dismiss()
    }
}

// MARK: - AI Summary View
struct AISummaryView: View {
    let summary: String
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(.purple)
                            .font(.title2)
                        
                        Text("AI-Powered Summary")
                            .font(.title2)
                            .fontWeight(.bold)
                            .foregroundColor(.primary)
                        
                        Spacer()
                    }
                    
                    Text(summary)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .lineSpacing(6)
                        .multilineTextAlignment(.leading)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
