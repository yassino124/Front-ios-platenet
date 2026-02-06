import SwiftUI
import Combine

class OnboardingViewModel: ObservableObject {
    @Published var currentStep = 0
    @Published var animationAmount = 1.0
    @Published var showSignUp = false
    @Published var showLogin = false
    
    // Login Properties
    @Published var loginEmail = ""
    @Published var loginPassword = ""
    @Published var showForgotPassword = false
    @Published var showSnackbar = false
    @Published var snackbarMessage = ""

    // Registration Properties
    @Published var registerUsername = ""
    @Published var registerEmail = ""
    @Published var registerPassword = ""
    @Published var registerFullName = ""
    @Published var registerRole = "user"
    @Published var registerPreferredCategories: [String] = []
    
    var isLoginFormValid: Bool {
        !loginEmail.isEmpty &&
        !loginPassword.isEmpty &&
        loginPassword.count >= 6 &&
        loginEmail.contains("@")
    }
    
    var isRegisterFormValid: Bool {
        !registerUsername.isEmpty &&
        !registerEmail.isEmpty &&
        !registerPassword.isEmpty &&
        !registerFullName.isEmpty &&
        registerPassword.count >= 6 &&
        registerEmail.contains("@") &&
        registerUsername.count >= 3
    }
    
    let onboardingSteps = [
        OnboardingStep(
            title: "Discover Amazing Recipes",
            description: "Explore thousands of recipes from chefs around the world",
            image: "fork.knife.circle.fill",
            color: Color.orange
        ),
        OnboardingStep(
            title: "Share Your Creations",
            description: "Post your own recipes and get feedback from the community",
            image: "photo.circle.fill",
            color: Color.green
        ),
        OnboardingStep(
            title: "Connect with Food Lovers",
            description: "Follow chefs, save recipes, and build your food network",
            image: "person.2.circle.fill",
            color: Color.blue
        )
    ]
    
    func startAnimation() {
        withAnimation(.easeInOut(duration: 1.0)) {
            animationAmount = 1.2
        }
    }
    
    func resetAnimation() {
        withAnimation(.easeInOut(duration: 0.5)) {
            animationAmount = 1.0
        }
    }
    
    func nextStep() {
        withAnimation(.spring()) {
            if currentStep < onboardingSteps.count - 1 {
                currentStep += 1
            }
        }
    }
    
    func previousStep() {
        withAnimation(.spring()) {
            if currentStep > 0 {
                currentStep -= 1
            }
        }
    }
    
    func showSignUpView() {
        withAnimation(.spring()) {
            showSignUp = true
        }
    }
    
    func showLoginView() {
        withAnimation(.spring()) {
            showLogin = true
        }
    }
    
    func hideAuthViews() {
        withAnimation(.spring()) {
            showSignUp = false
            showLogin = false
        }
    }
    
    func resetForms() {
        loginEmail = ""
        loginPassword = ""
        registerUsername = ""
        registerEmail = ""
        registerPassword = ""
        registerFullName = ""
        registerRole = "user"
        registerPreferredCategories = []
        showForgotPassword = false
    }
    
    func login(authViewModel: AuthViewModel) {
        authViewModel.login(email: loginEmail, password: loginPassword)
    }
    
    func register(authViewModel: AuthViewModel) {
        authViewModel.register(
            username: registerUsername,
            email: registerEmail,
            password: registerPassword,
            fullName: registerFullName,
            role: registerRole,
            preferredCategories: registerPreferredCategories.isEmpty ? nil : registerPreferredCategories
        )
    }
}

struct OnboardingStep {
    let title: String
    let description: String
    let image: String
    let color: Color
}
