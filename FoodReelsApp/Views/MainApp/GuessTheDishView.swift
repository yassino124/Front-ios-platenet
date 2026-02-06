//
//  GuessTheDishView.swift
//  FoodReelsApp
//
//  Created by mohamed yassine ouertani on 6/12/2025.
//

import SwiftUI
import Combine

// MARK: - Guess The Dish View
struct GuessTheDishView: View {
    @StateObject private var viewModel = GuessTheDishViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color(.systemGray6).ignoresSafeArea()
            
            VStack(spacing: 20) {
                // Header
                headerView
                
                if viewModel.isLoading {
                    Spacer()
                    ProgressView()
                        .scaleEffect(1.5)
                    Spacer()
                } else if let question = viewModel.currentQuestion {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Dish Image
                            dishImageView(question: question)
                            
                            // Question
                            Text(question.question)
                                .font(.title3)
                                .fontWeight(.bold)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                            
                            // Options
                            optionsView(question: question)
                            
                            // Result
                            if viewModel.showResult {
                                resultView(question: question)
                            }
                            
                            Spacer(minLength: 20)
                        }
                        .padding()
                    }
                } else {
                    emptyStateView
                }
            }
        }
        .navigationTitle("Guess The Dish")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.loadQuestion()
        }
    }
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Guess The Dish")
                    .font(.headline)
                Text("Test your culinary knowledge!")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            HStack(spacing: 16) {
                VStack {
                    Text("\(viewModel.correctAnswers)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                    Text("Correct")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                VStack {
                    Text("\(viewModel.totalQuestions)")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.orange)
                    Text("Total")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
        .padding()
    }
    
    private func dishImageView(question: GuessTheDishQuestion) -> some View {
        AsyncImage(url: URL(string: question.imageUrl)) { phase in
            switch phase {
            case .empty:
                Rectangle()
                    .fill(Color.orange.opacity(0.3))
                    .frame(height: 250)
                    .overlay {
                        ProgressView()
                    }
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
                    .frame(height: 250)
                    .clipped()
            case .failure:
                Rectangle()
                    .fill(Color.orange.opacity(0.3))
                    .frame(height: 250)
                    .overlay {
                        VStack {
                            Image(systemName: "photo")
                                .font(.largeTitle)
                                .foregroundColor(.orange)
                            Text("Image not available")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
            @unknown default:
                EmptyView()
            }
        }
        .cornerRadius(16)
        .shadow(radius: 4)
    }
    
    private func optionsView(question: GuessTheDishQuestion) -> some View {
        VStack(spacing: 12) {
            ForEach(0..<question.options.count, id: \.self) { index in
                optionButton(
                    text: question.options[index],
                    index: index,
                    correctAnswer: question.correctAnswer
                )
            }
        }
    }
    
    private func optionButton(text: String, index: Int, correctAnswer: Int) -> some View {
        Button {
            if !viewModel.showResult {
                viewModel.selectAnswer(index)
            }
        } label: {
            HStack {
                Text(text)
                    .foregroundColor(buttonTextColor(index: index, correctAnswer: correctAnswer))
                    .multilineTextAlignment(.leading)
                
                Spacer()
                
                if viewModel.showResult {
                    if index == correctAnswer {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else if index == viewModel.selectedAnswer {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.red)
                    }
                }
            }
            .padding()
            .background(buttonBackground(index: index, correctAnswer: correctAnswer))
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(buttonBorder(index: index, correctAnswer: correctAnswer), lineWidth: 2)
            )
        }
        .disabled(viewModel.showResult)
    }
    
    private func buttonBackground(index: Int, correctAnswer: Int) -> Color {
        if !viewModel.showResult {
            return viewModel.selectedAnswer == index ? Color.blue.opacity(0.1) : Color.white
        }
        
        if index == correctAnswer {
            return Color.green.opacity(0.2)
        } else if index == viewModel.selectedAnswer {
            return Color.red.opacity(0.2)
        }
        return Color.white
    }
    
    private func buttonBorder(index: Int, correctAnswer: Int) -> Color {
        if !viewModel.showResult {
            return viewModel.selectedAnswer == index ? Color.blue : Color.gray.opacity(0.3)
        }
        
        if index == correctAnswer {
            return .green
        } else if index == viewModel.selectedAnswer {
            return .red
        }
        return Color.gray.opacity(0.3)
    }
    
    private func buttonTextColor(index: Int, correctAnswer: Int) -> Color {
        return .primary
    }
    
    private func resultView(question: GuessTheDishQuestion) -> some View {
        VStack(spacing: 16) {
            if viewModel.selectedAnswer == question.correctAnswer {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title)
                    Text("Correct!")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.green)
                }
            } else {
                HStack {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                        .font(.title)
                    Text("Incorrect")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.red)
                }
            }
            
            Text(question.explanation)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding()
                .background(Color.gray.opacity(0.1))
                .cornerRadius(12)
            
            HStack(spacing: 12) {
                Button("Try Another") {
                    viewModel.loadQuestion()
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
                
                Button("Close") {
                    dismiss()
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "fork.knife.circle")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No question available")
                .font(.headline)
                .foregroundColor(.secondary)
            
            Button("Try Again") {
                viewModel.loadQuestion()
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
}

// MARK: - Guess The Dish ViewModel
class GuessTheDishViewModel: ObservableObject {
    @Published var currentQuestion: GuessTheDishQuestion?
    @Published var selectedAnswer: Int?
    @Published var showResult = false
    @Published var isLoading = false
    @Published var correctAnswers = 0
    @Published var totalQuestions = 0
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    func loadQuestion() {
        isLoading = true
        selectedAnswer = nil
        showResult = false
        
        restaurantService.getGuessTheDishQuestion()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("❌ Error loading question: \(error)")
                }
            } receiveValue: { [weak self] question in
                self?.currentQuestion = question
                print("✅ Loaded question: \(question.question)")
            }
            .store(in: &cancellables)
    }
    
    func selectAnswer(_ index: Int) {
        selectedAnswer = index
        totalQuestions += 1
        
        if let question = currentQuestion {
            if index == question.correctAnswer {
                correctAnswers += 1
            }
        }
        
        showResult = true
    }
}
