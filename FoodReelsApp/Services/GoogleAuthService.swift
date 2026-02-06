import Foundation
import Combine
import UIKit
import GoogleSignIn
import AuthenticationServices

class GoogleAuthService: NSObject, ObservableObject {
    private let apiService = APIService.shared
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    static let shared = GoogleAuthService()
    
    // ✅ VOTRE CLIENT ID iOS (sans Firebase)
    private let clientID = "392208742095-belmq3aaf40fdaadoad0iogjc47gdlc3.apps.googleusercontent.com"
    
    private override init() {
        super.init()
        configureGoogleSignIn()
    }
    
    private func configureGoogleSignIn() {
        // ✅ CONFIGURATION SANS FIREBASE
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
    }
    
    // ✅ METHODE PRINCIPALE : Google Sign-In natif
    func signIn(presenting: UIViewController) -> AnyPublisher<SocialLoginResponse, Error> {
        return Future<SocialLoginResponse, Error> { [weak self] promise in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = true
                self.errorMessage = nil
                
                print("🚀 Starting Native Google Sign-In...")
                
                // ✅ CONFIGURATION SANS FIREBASE
                let config = GIDConfiguration(clientID: self.clientID)
                GIDSignIn.sharedInstance.configuration = config
                
                // Lancer la connexion Google
                GIDSignIn.sharedInstance.signIn(withPresenting: presenting) { result, error in
                    if let error = error {
                        self.isLoading = false
                        print("❌ Google Sign-In error: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    guard let user = result?.user,
                          let idToken = user.idToken?.tokenString else {
                        self.isLoading = false
                        promise(.failure(GoogleAuthError.invalidUserData))
                        return
                    }
                    
                    let accessToken = user.accessToken.tokenString
                    let email = user.profile?.email ?? ""
                    let name = user.profile?.name ?? ""
                    let profilePicture = user.profile?.imageURL(withDimension: 120)?.absoluteString
                    
                    print("✅ Google Sign-In successful: \(email)")
                    
                    // Envoyer les données au backend
                    self.sendToBackend(
                        idToken: idToken,
                        accessToken: accessToken,
                        email: email,
                        name: name,
                        profilePicture: profilePicture,
                        promise: promise
                    )
                }
            }
        }
        .eraseToAnyPublisher()
    }
    
    private func sendToBackend(
        idToken: String,
        accessToken: String,
        email: String,
        name: String,
        profilePicture: String?,
        promise: @escaping (Result<SocialLoginResponse, Error>) -> Void
    ) {
        let socialLoginRequest = SocialLoginRequest(
            provider: "google",
            token: idToken, // Utiliser idToken pour la validation
            email: email,
            name: name
        )
        
        guard let body = try? JSONEncoder().encode(socialLoginRequest) else {
            self.isLoading = false
            promise(.failure(GoogleAuthError.encodingError))
            return
        }
        
        print("📧 Sending Google user to backend: \(email)")
        
        self.apiService.request("/auth/social/login", method: "POST", body: body)
            .sink { completion in
                self.isLoading = false
                if case .failure(let error) = completion {
                    let errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
                    print("❌ Backend error: \(errorMessage)")
                    promise(.failure(error))
                }
            } receiveValue: { (response: SocialLoginResponse) in
                print("✅ Backend authentication successful!")
                print("👤 Welcome: \(response.data.user.username)")
                promise(.success(response))
            }
            .store(in: &self.cancellables)
    }
    
    // ✅ METHODE SIMPLIFIÉE : Pour développement
    func simpleSignIn(presenting: UIViewController) -> AnyPublisher<SocialLoginResponse, Error> {
        return Future<SocialLoginResponse, Error> { [weak self] promise in
            guard let self = self else { return }
            
            DispatchQueue.main.async {
                self.isLoading = true
                self.errorMessage = nil
                
                print("🚀 Simple Google Sign-In...")
                
                // Configuration Google Sign-In
                let config = GIDConfiguration(clientID: self.clientID)
                GIDSignIn.sharedInstance.configuration = config
                
                GIDSignIn.sharedInstance.signIn(withPresenting: presenting) { result, error in
                    if let error = error {
                        self.isLoading = false
                        print("❌ Google Sign-In error: \(error.localizedDescription)")
                        promise(.failure(error))
                        return
                    }
                    
                    guard let user = result?.user,
                          let idToken = user.idToken?.tokenString else {
                        self.isLoading = false
                        promise(.failure(GoogleAuthError.invalidUserData))
                        return
                    }
                    
                    let email = user.profile?.email ?? "user_\(UUID().uuidString.prefix(8))@gmail.com"
                    let name = user.profile?.name ?? "Google User"
                    
                    print("✅ Google Sign-In successful: \(email)")
                    
                    // Envoyer au backend
                    let socialLoginRequest = SocialLoginRequest(
                        provider: "google",
                        token: idToken,
                        email: email,
                        name: name
                    )
                    
                    guard let body = try? JSONEncoder().encode(socialLoginRequest) else {
                        self.isLoading = false
                        promise(.failure(GoogleAuthError.encodingError))
                        return
                    }
                    
                    self.apiService.request("/auth/social/login", method: "POST", body: body)
                        .sink { completion in
                            self.isLoading = false
                            if case .failure(let error) = completion {
                                let errorMessage = (error as? APIError)?.errorDescription ?? error.localizedDescription
                                print("❌ Backend error: \(errorMessage)")
                                promise(.failure(error))
                            }
                        } receiveValue: { response in
                            print("✅ Authentication successful!")
                            promise(.success(response))
                        }
                        .store(in: &self.cancellables)
                }
            }
        }
        .eraseToAnyPublisher()
    }
    
    // ✅ RESTAURER LA SESSION EXISTANTE
    func restorePreviousSignIn() -> AnyPublisher<SocialLoginResponse, Error> {
        return Future<SocialLoginResponse, Error> { [weak self] promise in
            guard let self = self else { return }
            
            GIDSignIn.sharedInstance.restorePreviousSignIn { user, error in
                if let error = error {
                    promise(.failure(error))
                    return
                }
                
                guard let user = user,
                      let idToken = user.idToken?.tokenString else {
                    promise(.failure(GoogleAuthError.noPreviousSignIn))
                    return
                }
                
                let email = user.profile?.email ?? ""
                let name = user.profile?.name ?? ""
                
                print("🔁 Restoring previous Google Sign-In: \(email)")
                
                let socialLoginRequest = SocialLoginRequest(
                    provider: "google",
                    token: idToken,
                    email: email,
                    name: name
                )
                
                guard let body = try? JSONEncoder().encode(socialLoginRequest) else {
                    promise(.failure(GoogleAuthError.encodingError))
                    return
                }
                
                self.apiService.request("/auth/social/login", method: "POST", body: body)
                    .sink { completion in
                        if case .failure(let error) = completion {
                            promise(.failure(error))
                        }
                    } receiveValue: { response in
                        print("✅ Session restored successfully!")
                        promise(.success(response))
                    }
                    .store(in: &self.cancellables)
            }
        }
        .eraseToAnyPublisher()
    }
    
    func signOut() {
        GIDSignIn.sharedInstance.signOut()
        print("✅ Google Sign-Out successful")
    }
    
    private var cancellables = Set<AnyCancellable>()
}

// MARK: - Error Types
enum GoogleAuthError: Error, LocalizedError {
    case configurationError
    case invalidUserData
    case encodingError
    case noPreviousSignIn
    case networkError
    
    var errorDescription: String? {
        switch self {
        case .configurationError:
            return "Google Sign-In configuration error"
        case .invalidUserData:
            return "Invalid user data from Google"
        case .encodingError:
            return "Failed to encode request"
        case .noPreviousSignIn:
            return "No previous Google sign-in found"
        case .networkError:
            return "Network error occurred"
        }
    }
}
