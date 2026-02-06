//
//  CulinaryFeaturesView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 6/12/2025.
//

import SwiftUI
import Combine

// MARK: - Culinary Features View (News & Quiz & Trends)
struct CulinaryFeaturesView: View {
    @StateObject private var viewModel = CulinaryFeaturesViewModel()
    @State private var selectedTab = 0
    
    var body: some View {
        VStack(spacing: 0) {
            // Custom Tab Bar
            Picker("Feature", selection: $selectedTab) {
                Text("News").tag(0)
                Text("Quiz").tag(1)
                Text("Trends").tag(2)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding()
            
            // Content
            TabView(selection: $selectedTab) {
                dailyNewsView.tag(0)
                quizView.tag(1)
                trendsView.tag(2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
        }
        .navigationTitle("Culinary Features")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.loadDailyNews()
            viewModel.loadDailyQuiz()
        }
    }
    
    // MARK: - Daily News View
    private var dailyNewsView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                if viewModel.isLoadingNews {
                    ProgressView()
                        .scaleEffect(1.5)
                        .padding()
                } else if viewModel.dailyNews.isEmpty {
                    emptyNewsView
                } else {
                    ForEach(viewModel.dailyNews) { news in
                        NewsCard(news: news)
                            .padding(.horizontal)
                    }
                }
            }
            .padding(.vertical)
        }
        .refreshable {
            await viewModel.refreshDailyNews()
        }
    }
    
    private var emptyNewsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "newspaper")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No culinary news available")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Button("Refresh") {
                viewModel.loadDailyNews()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Quiz View
    private var quizView: some View {
        ScrollView {
            VStack(spacing: 20) {
                if viewModel.isLoadingQuiz {
                    ProgressView()
                        .scaleEffect(1.5)
                        .padding()
                } else if let currentQuestion = viewModel.currentQuizQuestion {
                    QuizQuestionCard(
                        question: currentQuestion,
                        selectedAnswer: $viewModel.selectedAnswer,
                        showResult: $viewModel.showQuizResult,
                        onSubmit: { viewModel.submitQuizAnswer() },
                        onNext: { viewModel.nextQuestion() }
                    )
                    .padding()
                    
                    // Quiz Progress
                    HStack {
                        Text("Question \(viewModel.currentQuestionIndex + 1) / \(viewModel.quizQuestions.count)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Text("Score: \(viewModel.quizScore) / \(viewModel.currentQuestionIndex)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal)
                } else {
                    emptyQuizView
                }
            }
            .padding(.vertical)
        }
    }
    
    private var emptyQuizView: some View {
        VStack(spacing: 16) {
            Image(systemName: "questionmark.circle")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No quiz available")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Button("Load Quiz") {
                viewModel.loadDailyQuiz()
            }
            .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
    
    // MARK: - Trends View
    private var trendsView: some View {
        ScrollView {
            VStack(spacing: 16) {
                // City Selection
                HStack {
                    TextField("Enter city name", text: $viewModel.selectedCity)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                    
                    Button("Search") {
                        viewModel.loadCulinaryTrends()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)
                
                if viewModel.isLoadingTrends {
                    ProgressView()
                        .scaleEffect(1.5)
                        .padding()
                } else if let trends = viewModel.culinaryTrends {
                    CulinaryTrendsCard(trends: trends)
                        .padding(.horizontal)
                } else {
                    emptyTrendsView
                }
            }
            .padding(.vertical)
        }
    }
    
    private var emptyTrendsView: some View {
        VStack(spacing: 16) {
            Image(systemName: "flame")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("Enter a city to explore culinary trends")
                .font(.headline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - News Card
struct NewsCard: View {
    let news: DailyCulinaryNews
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            AsyncImage(url: URL(string: news.imageUrl)) { phase in
                switch phase {
                case .empty:
                    Rectangle()
                        .fill(Color.orange.opacity(0.3))
                        .frame(height: 180)
                        .overlay { ProgressView() }
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(height: 180)
                        .clipped()
                case .failure:
                    Rectangle()
                        .fill(Color.orange.opacity(0.3))
                        .frame(height: 180)
                        .overlay {
                            Image(systemName: "photo")
                                .foregroundColor(.orange)
                        }
                @unknown default:
                    EmptyView()
                }
            }
            .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 8) {
                Text(news.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Text(news.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(3)
            }
            .padding(.horizontal, 4)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
    }
}

// MARK: - Quiz Question Card
struct QuizQuestionCard: View {
    let question: CulinaryQuizQuestion
    @Binding var selectedAnswer: Int?
    @Binding var showResult: Bool
    let onSubmit: () -> Void
    let onNext: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            // Question Image
            AsyncImage(url: URL(string: question.imageUrl)) { phase in
                switch phase {
                case .empty:
                    Rectangle()
                        .fill(Color.blue.opacity(0.3))
                        .frame(height: 200)
                        .overlay { ProgressView() }
                case .success(let image):
                    image
                        .resizable()
                        .scaledToFill()
                        .frame(height: 200)
                        .clipped()
                case .failure:
                    Rectangle()
                        .fill(Color.blue.opacity(0.3))
                        .frame(height: 200)
                @unknown default:
                    EmptyView()
                }
            }
            .cornerRadius(12)
            
            // Question
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(question.category)
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.2))
                        .foregroundColor(.blue)
                        .cornerRadius(8)
                    
                    Text(question.difficulty.uppercased())
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 4)
                        .background(difficultyColor.opacity(0.2))
                        .foregroundColor(difficultyColor)
                        .cornerRadius(8)
                }
                
                Text(question.question)
                    .font(.headline)
                    .foregroundColor(.primary)
            }
            
            // Options
            VStack(spacing: 12) {
                ForEach(0..<question.options.count, id: \.self) { index in
                    QuizOptionButton(
                        text: question.options[index],
                        isSelected: selectedAnswer == index,
                        isCorrect: showResult && index == question.correctAnswer,
                        isWrong: showResult && selectedAnswer == index && index != question.correctAnswer,
                        onTap: { if !showResult { selectedAnswer = index } }
                    )
                }
            }
            
            // Result or Submit
            if showResult {
                VStack(spacing: 12) {
                    Text(question.explanation)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                        .padding()
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                    
                    Button("Next Question") {
                        onNext()
                    }
                    .buttonStyle(.borderedProminent)
                }
            } else {
                Button("Submit Answer") {
                    onSubmit()
                }
                .buttonStyle(.borderedProminent)
                .disabled(selectedAnswer == nil)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
    }
    
    private var difficultyColor: Color {
        switch question.difficulty.lowercased() {
        case "easy": return .green
        case "medium": return .orange
        case "hard": return .red
        default: return .gray
        }
    }
}

struct QuizOptionButton: View {
    let text: String
    let isSelected: Bool
    let isCorrect: Bool
    let isWrong: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(text)
                    .foregroundColor(textColor)
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                if isCorrect {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                } else if isWrong {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                }
            }
            .padding()
            .background(backgroundColor)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: 2)
            )
        }
    }
    
    private var backgroundColor: Color {
        if isCorrect { return Color.green.opacity(0.2) }
        if isWrong { return Color.red.opacity(0.2) }
        if isSelected { return Color.blue.opacity(0.1) }
        return Color.white
    }
    
    private var borderColor: Color {
        if isCorrect { return .green }
        if isWrong { return .red }
        if isSelected { return .blue }
        return Color.gray.opacity(0.3)
    }
    
    private var textColor: Color {
        if isCorrect || isWrong { return .primary }
        return .primary
    }
}

// MARK: - Culinary Trends Card
struct CulinaryTrendsCard: View {
    let trends: CulinaryTrendsByCity
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // City Header
            if let imageUrl = trends.cityImageUrl, !imageUrl.isEmpty {
                AsyncImage(url: URL(string: imageUrl)) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(height: 150)
                            .clipped()
                    default:
                        Rectangle()
                            .fill(Color.purple.opacity(0.3))
                            .frame(height: 150)
                    }
                }
                .cornerRadius(12)
            }
            
            Text(trends.city)
                .font(.title)
                .fontWeight(.bold)
            
            Text(trends.summary)
                .font(.body)
                .foregroundColor(.secondary)
            
            // Trends Section
            if !trends.trends.isEmpty {
                Text("🔥 Trending Now")
                    .font(.headline)
                
                ForEach(trends.trends.prefix(3)) { trend in
                    TrendRow(trend: trend)
                }
            }
            
            // Popular Dishes
            if !trends.popularDishes.isEmpty {
                Text("🍽️ Popular Dishes")
                    .font(.headline)
                
                ForEach(trends.popularDishes.prefix(3)) { dish in
                    DishRow(dish: dish)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
    }
}

struct TrendRow: View {
    let trend: CulinaryTrend
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(trend.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                
                Spacer()
                
                Text(trend.popularity.uppercased())
                    .font(.caption2)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(popularityColor.opacity(0.2))
                    .foregroundColor(popularityColor)
                    .cornerRadius(4)
            }
            
            Text(trend.description)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.gray.opacity(0.05))
        .cornerRadius(8)
    }
    
    private var popularityColor: Color {
        switch trend.popularity.lowercased() {
        case "high": return .red
        case "medium": return .orange
        case "emerging": return .green
        default: return .gray
        }
    }
}

struct DishRow: View {
    let dish: PopularDish
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(dish.name)
                .font(.subheadline)
                .fontWeight(.semibold)
            
            Text(dish.description)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.orange.opacity(0.05))
        .cornerRadius(8)
    }
}

// MARK: - ViewModel
class CulinaryFeaturesViewModel: ObservableObject {
    @Published var dailyNews: [DailyCulinaryNews] = []
    @Published var quizQuestions: [CulinaryQuizQuestion] = []
    @Published var currentQuestionIndex = 0
    @Published var selectedAnswer: Int?
    @Published var showQuizResult = false
    @Published var quizScore = 0
    @Published var culinaryTrends: CulinaryTrendsByCity?
    @Published var selectedCity = "Tunis"
    
    @Published var isLoadingNews = false
    @Published var isLoadingQuiz = false
    @Published var isLoadingTrends = false
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    var currentQuizQuestion: CulinaryQuizQuestion? {
        guard currentQuestionIndex < quizQuestions.count else { return nil }
        return quizQuestions[currentQuestionIndex]
    }
    
    func loadDailyNews() {
        isLoadingNews = true
        
        restaurantService.getDailyCulinaryNews()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoadingNews = false
                if case .failure(let error) = completion {
                    print("❌ Error loading news: \(error)")
                }
            } receiveValue: { [weak self] news in
                self?.dailyNews = news
                print("✅ Loaded \(news.count) news items")
            }
            .store(in: &cancellables)
    }
    
    func loadDailyQuiz() {
        isLoadingQuiz = true
        
        restaurantService.getDailyCulinaryQuiz()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoadingQuiz = false
                if case .failure(let error) = completion {
                    print("❌ Error loading quiz: \(error)")
                }
            } receiveValue: { [weak self] response in
                self?.quizQuestions = response.quiz
                self?.currentQuestionIndex = 0
                self?.quizScore = 0
                print("✅ Loaded \(response.count) quiz questions")
            }
            .store(in: &cancellables)
    }
    
    func loadCulinaryTrends() {
        guard !selectedCity.isEmpty else { return }
        
        isLoadingTrends = true
        
        restaurantService.getCulinaryTrendsByCity(selectedCity)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoadingTrends = false
                if case .failure(let error) = completion {
                    print("❌ Error loading trends: \(error)")
                }
            } receiveValue: { [weak self] trends in
                self?.culinaryTrends = trends
                print("✅ Loaded trends for \(trends.city)")
            }
            .store(in: &cancellables)
    }
    
    func submitQuizAnswer() {
        guard let selected = selectedAnswer,
              let current = currentQuizQuestion else { return }
        
        if selected == current.correctAnswer {
            quizScore += 1
        }
        
        showQuizResult = true
    }
    
    func nextQuestion() {
        currentQuestionIndex += 1
        selectedAnswer = nil
        showQuizResult = false
    }
    
    func refreshDailyNews() async {
        await MainActor.run {
            loadDailyNews()
        }
    }
}
