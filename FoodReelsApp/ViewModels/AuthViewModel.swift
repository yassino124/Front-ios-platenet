import Foundation
import Combine
import UIKit
import AuthenticationServices
import GoogleSignIn

class AuthViewModel: ObservableObject {
    @Published var isOnboardingComplete = false
    @Published var currentUser: User?
    @Published var isAuthenticated = false
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?
    private let authService = AuthService()
    private let googleAuthService = GoogleAuthService.shared
    private var cancellables = Set<AnyCancellable>()
    
    // Storage keys
    private let tokenKey = "authToken"
    private let userKey = "currentUser"
    
    init() {
        checkAuthentication()
        setupGoogleAuthObserver()
    }
    // Fonction pour mettre à jour l'utilisateur courant
    func updateCurrentUser(_ updatedUser: User) {
        print("🔄 Mise à jour de l'utilisateur dans AuthViewModel")
        print("📊 Anciennes données: \(currentUser?.username ?? "nil")")
        print("📊 Nouvelles données: \(updatedUser.username)")
        
        // Mettre à jour l'utilisateur
        self.currentUser = updatedUser
        
        // Sauvegarder dans UserDefaults pour persistance
        saveUserToUserDefaults(updatedUser)
        
        // Notifier tous les observers
        objectWillChange.send()
        
        print("✅ Utilisateur mis à jour avec succès")
    }
    // Sauvegarder dans UserDefaults
    private func saveUserToUserDefaults(_ user: User) {
        if let encoded = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(encoded, forKey: "currentUser")
            print("💾 Utilisateur sauvegardé dans UserDefaults")
        }
    }
    func loadUserFromUserDefaults() {
        if let data = UserDefaults.standard.data(forKey: "currentUser"),
           let user = try? JSONDecoder().decode(User.self, from: data) {
            self.currentUser = user
            self.isAuthenticated = true
            print("✅ Utilisateur chargé depuis UserDefaults")
        }
    }
    // MARK: - Google Authentication
    func handleGoogleSignIn() {
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            errorMessage = "Cannot start Google Sign-In"
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        print("🔄 Starting Google Sign-In...")
        
        // ✅ CORRECTION : Utiliser simpleSignIn avec le view controller
        googleAuthService.simpleSignIn(presenting: rootViewController)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                switch completion {
                case .failure(let error):
                    let errorMessage = self?.parseGoogleErrorMessage(error) ?? "Google sign-in failed"
                    self?.errorMessage = errorMessage
                    print("❌ Google Sign-In error: \(errorMessage)")
                    
                case .finished:
                    print("✅ Google Sign-In process completed")
                }
            } receiveValue: { [weak self] response in
                print("✅ Google Sign-In successful!")
                self?.handleSocialLoginSuccess(response: response)
            }
            .store(in: &cancellables)
    }
    
    // ✅ NOUVELLE METHODE : Restaurer la session Google
    func restoreGoogleSignIn() {
        GoogleAuthService.shared.restorePreviousSignIn()
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    print("ℹ️ No previous Google sign-in: \(error.localizedDescription)")
                }
            } receiveValue: { [weak self] response in
                print("✅ Google session restored!")
                self?.handleSocialLoginSuccess(response: response)
            }
            .store(in: &cancellables)
    }
    
    private func handleSocialLoginSuccess(response: SocialLoginResponse) {
        currentUser = response.data.user
        isOnboardingComplete = true
        saveToken(response.data.access_token)
        saveUserToStorage(response.data.user)
        successMessage = "Welcome, \(response.data.user.username)!"
        
        print("✅ Social login successful: \(response.data.user.username)")
        print("💾 Token saved: \(response.data.access_token.prefix(20))...")
    }
    
    private func parseGoogleErrorMessage(_ error: Error) -> String {
        if let googleError = error as? GoogleAuthError {
            return googleError.errorDescription ?? "Google authentication error"
        }
        
        // ✅ CORRECTION : Gestion simplifiée des erreurs GIDSignIn
        if let signInError = error as? GIDSignInError {
            return parseGIDSignInError(signInError)
        }
        
        return parseErrorMessage(error)
    }
    
    // ✅ NOUVELLE METHODE : Gestion spécifique des erreurs GIDSignIn
    private func parseGIDSignInError(_ error: GIDSignInError) -> String {
        // Vérification de la disponibilité des codes d'erreur
        #if compiler(>=5.5)
        if #available(iOS 15.0, *) {
            switch error.code {
            case .canceled:
                return "Google sign-in was canceled"
            case .hasNoAuthInKeychain:
                return "No previous Google sign-in found"
            default:
                return "Google sign-in error: \(error.localizedDescription)"
            }
        } else {
            // Pour les versions iOS antérieures
            return "Google sign-in error: \(error.localizedDescription)"
        }
        #else
        // Pour les compilateurs plus anciens
        return "Google sign-in error: \(error.localizedDescription)"
        #endif
    }
    
    private func setupGoogleAuthObserver() {
        googleAuthService.$isLoading
            .receive(on: DispatchQueue.main)
            .sink { [weak self] loading in
                self?.isLoading = loading
            }
            .store(in: &cancellables)
        
        googleAuthService.$errorMessage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] error in
                if let error = error {
                    self?.errorMessage = error
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Existing Authentication Methods
    func login(email: String, password: String) {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        print("🔄 Starting login for: \(email)")
        
        authService.login(email: email, password: password)
            .sink { [weak self] completion in
                self?.isLoading = false
                
                switch completion {
                case .failure(let error):
                    let errorMessage = self?.parseErrorMessage(error) ?? "Unknown error occurred"
                    self?.errorMessage = errorMessage
                    print("❌ Login error: \(errorMessage)")
                    
                case .finished:
                    print("✅ Login process completed")
                }
            } receiveValue: { [weak self] response in
                print("✅ Login successful!")
                self?.handleLoginSuccess(response: response)
            }
            .store(in: &cancellables)
    }
    
    func register(username: String, email: String, password: String, fullName: String, role: String, preferredCategories: [String]? = nil) {
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        let request = RegisterRequest(
            username: username,
            email: email,
            password: password,
            fullName: fullName,
            role: role,
            preferredCategories: preferredCategories
        )
        
        print("🔄 Starting registration for: \(email)")
        
        authService.register(request)
            .sink { [weak self] completion in
                self?.isLoading = false
                if case .failure(let error) = completion {
                    let errorMessage = self?.parseErrorMessage(error) ?? "Registration failed"
                    self?.errorMessage = errorMessage
                    print("❌ Registration error: \(errorMessage)")
                }
            } receiveValue: { [weak self] response in
                print("✅ Registration successful!")
                
                // Connexion automatique après inscription
                self?.autoLoginAfterRegister(email: email, password: password)
            }
            .store(in: &cancellables)
    }

    private func autoLoginAfterRegister(email: String, password: String) {
        print("🔄 Auto-login after registration for: \(email)")
        
        authService.login(email: email, password: password)
            .sink { [weak self] completion in
                if case .failure(let error) = completion {
                    let errorMessage = self?.parseErrorMessage(error) ?? "Auto-login failed"
                    self?.errorMessage = errorMessage
                    print("❌ Auto-login error: \(errorMessage)")
                    self?.successMessage = "Account created! Please login manually."
                }
            } receiveValue: { [weak self] response in
                print("✅ Auto-login successful!")
                self?.handleLoginSuccess(response: response)
                self?.successMessage = "Account created and logged in successfully!"
            }
            .store(in: &cancellables)
    }
    
    private func handleLoginSuccess(response: LoginResponse) {
        currentUser = response.data.user
        isOnboardingComplete = true
        saveToken(response.data.access_token)
        saveUserToStorage(response.data.user)
        successMessage = "Welcome back, \(response.data.user.username)!"
        
        print("✅ User authenticated: \(response.data.user.username)")
        print("💾 Token saved: \(response.data.access_token.prefix(20))...")
    }
    
    // MARK: - Storage Methods
    private func checkAuthentication() {
        if let token = getToken(), !token.isEmpty {
            if let userData = UserDefaults.standard.data(forKey: userKey),
               let user = try? JSONDecoder().decode(User.self, from: userData) {
                currentUser = user
                isOnboardingComplete = true
                print("✅ User restored from storage: \(user.username)")
                
                // ✅ RESTAURER LA SESSION GOOGLE SI NÉCESSAIRE
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self.restoreGoogleSignIn()
                }
            } else {
                // Token exists but no user data, refresh from API
                refreshUser()
            }
        } else {
            print("🔐 No authentication token found")
        }
    }
    
    private func saveToken(_ token: String) {
        UserDefaults.standard.set(token, forKey: tokenKey)
    }
    
    func getToken() -> String? {
        return UserDefaults.standard.string(forKey: tokenKey)
    }
    
    private func saveUserToStorage(_ user: User) {
        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: userKey)
        }
    }
    
    func refreshUser() {
        guard let token = getToken() else { return }
        
        authService.getCurrentUser(token: token)
            .sink { completion in
                if case .failure(let error) = completion {
                    print("Error refreshing user: \(error)")
                }
            } receiveValue: { [weak self] response in
                self?.currentUser = response.data
                self?.saveUserToStorage(response.data)
            }
            .store(in: &cancellables)
    }
    
    func logout() {
        // Clear all local storage
        currentUser = nil
        isOnboardingComplete = false
        UserDefaults.standard.removeObject(forKey: tokenKey)
        UserDefaults.standard.removeObject(forKey: userKey)
        errorMessage = nil
        successMessage = "Logged out successfully"
        
        // Google sign out
        GoogleAuthService.shared.signOut()
        
        print("✅ User logged out")
    }
    
    // MARK: - Error Handling
    private func parseErrorMessage(_ error: Error) -> String {
        print("🔍 Error details: \(error)")
        
        if let apiError = error as? APIError {
            return apiError.errorDescription ?? "Unknown API error"
        }
        
        if let decodingError = error as? DecodingError {
            print("📊 Decoding error: \(decodingError)")
            switch decodingError {
            case .dataCorrupted(let context):
                return "Invalid server response format"
            case .keyNotFound(let key, let context):
                return "Missing data in server response"
            case .typeMismatch(let type, let context):
                return "Data type mismatch in server response"
            case .valueNotFound(let type, let context):
                return "Missing value in server response"
            @unknown default:
                return "Server response format error"
            }
        }
        
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet:
                return "No internet connection"
            case .timedOut:
                return "Connection timeout. Please try again."
            case .cannotConnectToHost:
                return "Cannot connect to server. Please check if server is running."
            case .networkConnectionLost:
                return "Network connection lost"
            case .cannotFindHost:
                return "Cannot find server. Please check your connection."
            case .dnsLookupFailed:
                return "DNS lookup failed. Please check your internet connection."
            default:
                return "Network error: \(urlError.localizedDescription)"
            }
        }
        
        // ✅ CORRECTION : Gestion simplifiée des erreurs Google Sign-In
        if let gidError = error as? GIDSignInError {
            return "Google authentication error: \(gidError.localizedDescription)"
        }
        
        return error.localizedDescription
    }
    
    func clearMessages() {
        errorMessage = nil
        successMessage = nil
    }
    
    // ✅ NOUVELLE METHODE : Pour gérer les URLs de callback Google
    func handleGoogleCallbackURL(_ url: URL) -> Bool {
        return GIDSignIn.sharedInstance.handle(url)
    }
}
