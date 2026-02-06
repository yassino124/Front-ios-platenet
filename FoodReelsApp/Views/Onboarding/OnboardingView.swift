import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var viewModel = OnboardingViewModel()
    
    var body: some View {
        ZStack {
            AnimatedGradientBackground()
            
            VStack {
                if viewModel.showSignUp {
                    SignUpView()
                        .environmentObject(authViewModel)
                } else if viewModel.currentStep == 0 {
                    splashScreen
                } else if viewModel.currentStep == 1 {
                    onboardingStep1
                } else {
                    loginView
                }
            }
        }
        .onAppear {
            viewModel.startAnimation()
        }
    }
    
    private var splashScreen: some View {
        VStack(spacing: 30) {
            Spacer()
            
            // Animated logo
            ZStack {
                Circle()
                    .fill(AppColors.primary)
                    .frame(width: 120, height: 120)
                    .scaleEffect(viewModel.animationAmount)
                    .animation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true), value: viewModel.animationAmount)
                
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.white)
            }
            
            VStack(spacing: 10) {
                Text("PlateNet")
                    .font(.system(size: 42, weight: .black, design: .rounded))
                    .foregroundColor(.white) // ✅ Changé de .foregroundStyle à .foregroundColor
                
                Text("Discover. Cook. Share.")
                    .font(.title3)
                    .fontWeight(.medium)
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            Button(action: {
                viewModel.nextStep()
            }) {
                HStack {
                    Text("Get Started")
                    Image(systemName: "arrow.right")
                }
                .font(.headline)
                .foregroundColor(.white)
                .padding()
                .frame(maxWidth: .infinity)
                .background(AppColors.primary)
                .cornerRadius(25)
                .shadow(color: AppColors.primary.opacity(0.3), radius: 10, x: 0, y: 5)
            }
            .padding(.horizontal, 40)
            
            Spacer()
        }
    }
    
    private var onboardingStep1: some View {
        VStack(spacing: 40) {
            Spacer()
            
            VStack(spacing: 30) {
                // Animated icon
                LottieLikeAnimation()
                    .frame(height: 120)
                
                VStack(spacing: 15) {
                    Text("Discover Amazing Recipes")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Watch short Reels from top chefs and home cooks worldwide. Get AI-powered recipe suggestions tailored to your taste.")
                        .font(.body)
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
            }
            
            Spacer()
            
            HStack {
                Text("Step 2/3")
                    .font(.caption)
                    .foregroundColor(.white.opacity(0.7))
                
                Spacer()
                
                Button("Next") {
                    viewModel.nextStep()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
            .padding(.horizontal, 40)
            
            Spacer()
        }
    }
    
    private var loginView: some View {
        VStack(spacing: 40) {
            Spacer()
            
            VStack(spacing: 10) {
                Text("Welcome Back 👋")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Text("Sign in to continue your culinary journey")
                    .foregroundColor(.white.opacity(0.8))
            }
            
            VStack(spacing: 20) {
                CustomTextField(
                    placeholder: "Email",
                    text: $viewModel.loginEmail, // ✅ Lié au ViewModel
                    icon: "envelope"
                )
                
                CustomTextField(
                    placeholder: "Password",
                    text: $viewModel.loginPassword, // ✅ Lié au ViewModel
                    isSecure: true,
                    icon: "lock"
                )
                
                HStack {
                    Spacer()
                    Button("Forgot Password?") {
                        viewModel.showForgotPassword.toggle() // ✅ Action corrigée
                    }
                    .foregroundColor(AppColors.primary) // ✅ Changé de .white à AppColors.primary
                    .font(.subheadline)
                    .fontWeight(.semibold)
                }
            }
            .padding(.horizontal, 40)
            
            // Error Message
            if let error = authViewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 40)
                    .multilineTextAlignment(.center)
            }
            
            // Loading State
            if authViewModel.isLoading {
                ProgressView("Signing in...")
                    .foregroundColor(.white)
                    .padding()
            }
            
            Button("Sign In") {
                viewModel.login(authViewModel: authViewModel) // ✅ Utilise le ViewModel
            }
            .buttonStyle(PrimaryButtonStyle())
            .padding(.horizontal, 40)
            .disabled(!viewModel.isLoginFormValid || authViewModel.isLoading) // ✅ Validation
            .opacity((viewModel.isLoginFormValid && !authViewModel.isLoading) ? 1.0 : 0.6)
            
            Text("or continue with")
                .foregroundColor(.white.opacity(0.7))
                .font(.caption)
            
            HStack(spacing: 20) {
                SocialLoginButton(icon: "applelogo", brand: "Apple") {
                    // Apple Sign-In à implémenter
                    authViewModel.errorMessage = "Apple Sign-In coming soon!"
                }
                SocialLoginButton(icon: "g.circle.fill", brand: "Google") {
                    authViewModel.handleGoogleSignIn()
                }
                SocialLoginButton(icon: "f.circle.fill", brand: "Facebook") {
                    // Facebook Sign-In à implémenter
                    authViewModel.errorMessage = "Facebook Sign-In coming soon!"
                }
            }
            
            HStack {
                Text("Don't have an account?")
                    .foregroundColor(.white.opacity(0.8))
                
                Button("Sign Up") {
                    viewModel.showSignUpView()
                }
                .foregroundColor(AppColors.primary)
                .fontWeight(.semibold)
            }
            .font(.subheadline)
            
            Spacer()
        }
        
        .sheet(isPresented: $viewModel.showForgotPassword) { // ✅ Sheet ajouté
            ForgotPasswordView()
        }
    }
}

// MARK: - ForgotPasswordView (Ajouté)
struct ForgotPasswordView: View {
    @Environment(\.dismiss) var dismiss
    @State private var email = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 30) {
                VStack(spacing: 10) {
                    Text("Reset Password")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundColor(.white)
                    
                    Text("Enter your email to receive reset instructions")
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                }
                .padding(.top, 40)
                
                CustomTextField(
                    placeholder: "Email",
                    text: $email,
                    icon: "envelope"
                )
                .padding(.horizontal, 40)
                
                Button("Send Reset Link") {
                    // Implement password reset
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 40)
                .disabled(email.isEmpty)
                .opacity(email.isEmpty ? 0.6 : 1.0)
                
                Spacer()
            }
            .background(AnimatedGradientBackground())
            .navigationBarItems(
                leading: Button("Cancel") {
                    dismiss()
                }
                .foregroundColor(.white)
            )
        }
    }
}

// MARK: - Supporting Views
struct AnimatedGradientBackground: View {
    @State private var gradientRotation = 0.0
    
    var body: some View {
        AngularGradient(
            gradient: Gradient(colors: [
                AppColors.primary,
                AppColors.accent,
                AppColors.secondary,
                AppColors.primary
            ]),
            center: .center,
            angle: .degrees(gradientRotation)
        )
        .ignoresSafeArea()
        .overlay(Color.black.opacity(0.3))
        .onAppear {
            withAnimation(.linear(duration: 10).repeatForever(autoreverses: false)) {
                gradientRotation = 360
            }
        }
    }
}

struct LottieLikeAnimation: View {
    @State private var scale1 = 1.0
    @State private var scale2 = 1.0
    @State private var scale3 = 1.0
    
    var body: some View {
        HStack(spacing: 20) {
            ForEach(0..<3, id: \.self) { index in
                Circle()
                    .fill(AppColors.primary)
                    .frame(width: 20, height: 20)
                    .scaleEffect([scale1, scale2, scale3][index])
                    .onAppear {
                        withAnimation(
                            .easeInOut(duration: 1.0)
                            .repeatForever(autoreverses: true)
                            .delay(Double(index) * 0.2)
                        ) {
                            switch index {
                            case 0: scale1 = 1.5
                            case 1: scale2 = 1.5
                            case 2: scale3 = 1.5
                            default: break
                            }
                        }
                    }
            }
        }
    }
}


struct SocialLoginButton: View {
    let icon: String
    let brand: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(.white)
            }
            .frame(width: 60, height: 60)
            .background(Color.white.opacity(0.1))
            .cornerRadius(15)
            .overlay(
                RoundedRectangle(cornerRadius: 15)
                    .stroke(Color.white.opacity(0.3), lineWidth: 1)
            )
        }
    }
}

// MARK: - Preview
struct OnboardingView_Previews: PreviewProvider {
    static var previews: some View {
        OnboardingView()
            .environmentObject(AuthViewModel())
    }
}
