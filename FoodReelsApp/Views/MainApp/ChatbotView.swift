import SwiftUI
import Combine

// MARK: - Chatbot View
struct ChatbotView: View {
    @StateObject private var viewModel = ChatbotViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            // Chat Messages
            ScrollView {
                ScrollViewReader { proxy in
                    LazyVStack(spacing: 16) {
                        ForEach(viewModel.messages) { message in
                            ChatMessageBubble(message: message)
                                .id(message.id)
                        }
                        
                        if viewModel.isLoading {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Thinking...")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            .padding()
                        }
                    }
                    .padding()
                    .onChange(of: viewModel.messages.count) { _ in
                        if let lastMessage = viewModel.messages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
            }
            
            // Input Area
            if viewModel.showRecommendations {
                recommendationsView
            } else {
                inputView
            }
        }
        .navigationTitle("AI Restaurant Guide")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.startConversation()
        }
    }
    
    private var headerView: some View {
        ZStack {
            LinearGradient(
                colors: [.orange, .orange.opacity(0.7)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            HStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 60, height: 60)
                    
                    Image(systemName: "sparkles")
                        .foregroundColor(.white)
                        .font(.title)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("AI Restaurant Guide")
                        .font(.headline)
                        .foregroundColor(.white)
                        .fontWeight(.bold)
                    
                    Text("Your personal restaurant assistant")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.9))
                }
                
                Spacer()
            }
            .padding()
        }
        .frame(height: 100)
        .shadow(radius: 4)
    }
    
    private var inputView: some View {
        VStack(spacing: 0) {
            // Question bubble si disponible
            if let currentQuestion = viewModel.currentQuestion {
                HStack {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: "questionmark.circle.fill")
                                .foregroundColor(.orange)
                            Text("Question")
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(.orange)
                        }
                        
                        Text(currentQuestion)
                            .font(.subheadline)
                            .foregroundColor(.primary)
                    }
                    Spacer()
                }
                .padding()
                .background(Color.orange.opacity(0.1))
                .cornerRadius(12)
                .padding(.horizontal)
                .padding(.top, 12)
            }
            
            // Input field
            HStack(spacing: 12) {
                TextField("Type your answer...", text: $viewModel.currentInput)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .disabled(viewModel.isLoading)
                
                Button {
                    viewModel.sendMessage()
                } label: {
                    ZStack {
                        Circle()
                            .fill(viewModel.currentInput.isEmpty ? Color.gray.opacity(0.2) : Color.orange)
                            .frame(width: 44, height: 44)
                        
                        Image(systemName: "arrow.up")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(viewModel.currentInput.isEmpty ? .gray : .white)
                    }
                }
                .disabled(viewModel.currentInput.isEmpty || viewModel.isLoading)
            }
            .padding()
            .background(Color(.systemBackground))
        }
    }
    
    private var recommendationsView: some View {
        VStack(spacing: 16) {
            Text("🎉 Here are my top recommendations!")
                .font(.headline)
                .padding(.top)
            
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(viewModel.recommendations) { recommendation in
                        RecommendationCard(recommendation: recommendation)
                    }
                }
                .padding(.horizontal)
            }
            
            HStack(spacing: 12) {
                Button("Start Over") {
                    viewModel.reset()
                }
                .buttonStyle(.bordered)
                
                Button("Close") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .background(Color(.systemGray6))
    }
}

// MARK: - Chat Message Bubble
struct ChatMessageBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.isUser {
                Spacer()
            }
            
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(message.isUser ? Color.orange : Color.gray.opacity(0.2))
                    .foregroundColor(message.isUser ? .white : .primary)
                    .cornerRadius(20)
                
                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            if !message.isUser {
                Spacer()
            }
        }
    }
}

// MARK: - Recommendation Card
struct RecommendationCard: View {
    let recommendation: ChatbotRecommendation
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(recommendation.name)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                Spacer()
                
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
            }
            
            Text(recommendation.matchReason)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            if !recommendation.menuSuggestions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Suggested Dishes:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(.orange)
                    
                    ForEach(recommendation.menuSuggestions) { dish in
                        HStack {
                            Text("• \(dish.name)")
                                .font(.caption)
                            
                            Spacer()
                            
                            if let price = dish.price {
                                Text(String(format: "%.2f TND", price))
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .padding()
                .background(Color.orange.opacity(0.05))
                .cornerRadius(8)
            }
            
            if let cost = recommendation.estimatedCostPerPerson {
                HStack {
                    Image(systemName: "dollarsign.circle")
                        .foregroundColor(.green)
                    Text(cost)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if let message = recommendation.friendlyMessage {
                Text(message)
                    .font(.caption)
                    .italic()
                    .foregroundColor(.orange)
            }
        }
        .padding()
        .background(Color.white)
        .cornerRadius(16)
        .shadow(radius: 2)
    }
}

// MARK: - Chat Message Model
struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
    let timestamp: Date
}

// MARK: - Chatbot ViewModel
class ChatbotViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var currentInput = ""
    @Published var currentQuestion: String?
    @Published var isLoading = false
    @Published var showRecommendations = false
    @Published var recommendations: [ChatbotRecommendation] = []
    
    private var chatbotContext = ChatbotRequest(
        peopleCount: nil,
        profile: nil,
        budget: nil,
        availability: nil,
        cuisine: nil,
        dietaryRestrictions: nil
    )
    
    private let restaurantService = RestaurantService.shared
    private var cancellables = Set<AnyCancellable>()
    
    func startConversation() {
        addBotMessage("Hello! 👋 I'm your AI restaurant guide. Let me help you find the perfect place to eat!")
        sendChatbotRequest()
    }
    
    func sendMessage() {
        guard !currentInput.isEmpty else { return }
        
        let userMessage = currentInput
        addUserMessage(userMessage)
        currentInput = ""
        
        // Update context based on current step
        updateContext(with: userMessage)
        
        // Send to backend
        sendChatbotRequest()
    }
    
    private func updateContext(with answer: String) {
        // Parse answer based on current question
        if chatbotContext.peopleCount == nil {
            chatbotContext = ChatbotRequest(
                peopleCount: Int(answer),
                profile: nil,
                budget: nil,
                availability: nil,
                cuisine: nil,
                dietaryRestrictions: nil
            )
        } else if chatbotContext.profile == nil {
            chatbotContext = ChatbotRequest(
                peopleCount: chatbotContext.peopleCount,
                profile: answer,
                budget: nil,
                availability: nil,
                cuisine: nil,
                dietaryRestrictions: nil
            )
        } else if chatbotContext.budget == nil {
            chatbotContext = ChatbotRequest(
                peopleCount: chatbotContext.peopleCount,
                profile: chatbotContext.profile,
                budget: answer,
                availability: nil,
                cuisine: nil,
                dietaryRestrictions: nil
            )
        } else if chatbotContext.availability == nil {
            chatbotContext = ChatbotRequest(
                peopleCount: chatbotContext.peopleCount,
                profile: chatbotContext.profile,
                budget: chatbotContext.budget,
                availability: answer,
                cuisine: nil,
                dietaryRestrictions: nil
            )
        } else if chatbotContext.cuisine == nil {
            chatbotContext = ChatbotRequest(
                peopleCount: chatbotContext.peopleCount,
                profile: chatbotContext.profile,
                budget: chatbotContext.budget,
                availability: chatbotContext.availability,
                cuisine: answer,
                dietaryRestrictions: nil
            )
        } else if chatbotContext.dietaryRestrictions == nil {
            chatbotContext = ChatbotRequest(
                peopleCount: chatbotContext.peopleCount,
                profile: chatbotContext.profile,
                budget: chatbotContext.budget,
                availability: chatbotContext.availability,
                cuisine: chatbotContext.cuisine,
                dietaryRestrictions: answer
            )
        }
    }
    
    private func sendChatbotRequest() {
        isLoading = true
        
        restaurantService.sendChatbotMessage(chatbotContext)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    print("❌ Chatbot error: \(error)")
                    self?.addBotMessage("Sorry, I encountered an error. Please try again.")
                }
            } receiveValue: { [weak self] response in
                self?.handleChatbotResponse(response)
            }
            .store(in: &cancellables)
    }
    
    private func handleChatbotResponse(_ response: ChatbotResponse) {
        if response.status == "completed" {
            if let recs = response.recommendations, !recs.isEmpty {
                recommendations = recs
                showRecommendations = true
            } else {
                addBotMessage("I couldn't find any restaurants matching your criteria. Would you like to try different filters?")
            }
        } else if let question = response.question {
            currentQuestion = question
            addBotMessage(question)
        }
    }
    
    private func addUserMessage(_ text: String) {
        let message = ChatMessage(text: text, isUser: true, timestamp: Date())
        messages.append(message)
    }
    
    private func addBotMessage(_ text: String) {
        let message = ChatMessage(text: text, isUser: false, timestamp: Date())
        messages.append(message)
    }
    
    func reset() {
        messages = []
        currentInput = ""
        currentQuestion = nil
        showRecommendations = false
        recommendations = []
        chatbotContext = ChatbotRequest(
            peopleCount: nil,
            profile: nil,
            budget: nil,
            availability: nil,
            cuisine: nil,
            dietaryRestrictions: nil
        )
        startConversation()
    }
}
