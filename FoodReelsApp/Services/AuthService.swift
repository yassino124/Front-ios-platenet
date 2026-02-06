import Foundation
import Combine

class AuthService: ObservableObject {
    private let apiService = APIService.shared
    
    // MARK: - Authentication Methods
    func login(email: String, password: String) -> AnyPublisher<LoginResponse, Error> {
        let loginRequest = LoginRequest(email: email, password: password)
        
        guard let body = try? JSONEncoder().encode(loginRequest) else {
            return Fail(error: APIError.decodingError)
                .eraseToAnyPublisher()
        }
        
        return apiService.request("/auth/login", method: "POST", body: body)
    }
    
    func register(_ request: RegisterRequest) -> AnyPublisher<RegisterResponse, Error> {
        guard let body = try? JSONEncoder().encode(request) else {
            return Fail(error: APIError.decodingError)
                .eraseToAnyPublisher()
        }
        
        return apiService.request("/auth/register", method: "POST", body: body)
    }
    
    func getCurrentUser(token: String) -> AnyPublisher<UserResponse, Error> {
        return apiService.request("/users/profile", token: token)
    }
    
    func updateProfile(_ request: UpdateProfileRequest, token: String) -> AnyPublisher<UserResponse, Error> {
        guard let body = try? JSONEncoder().encode(request) else {
            return Fail(error: APIError.decodingError)
                .eraseToAnyPublisher()
        }
        
        return apiService.request("/users/profile", method: "PUT", body: body, token: token)
    }
    
    func changePassword(_ request: ChangePasswordRequest, token: String) -> AnyPublisher<MessageResponse, Error> {
        guard let body = try? JSONEncoder().encode(request) else {
            return Fail(error: APIError.decodingError)
                .eraseToAnyPublisher()
        }
        
        return apiService.request("/users/change-password", method: "PATCH", body: body, token: token)
    }
    
    func suspendAccount(token: String) -> AnyPublisher<MessageResponse, Error> {
        return apiService.request("/users/suspend", method: "PATCH", token: token)
    }
    
    func reactivateAccount(token: String) -> AnyPublisher<MessageResponse, Error> {
        return apiService.request("/users/reactivate", method: "PATCH", token: token)
    }
    
    func requestAccountDeletion(_ request: DeleteAccountRequest, token: String) -> AnyPublisher<MessageResponse, Error> {
        guard let body = try? JSONEncoder().encode(request) else {
            return Fail(error: APIError.decodingError)
                .eraseToAnyPublisher()
        }
        
        return apiService.request("/users/delete", method: "DELETE", body: body, token: token)
    }
    
    func recoverAccount(token: String) -> AnyPublisher<MessageResponse, Error> {
        return apiService.request("/users/recover", method: "PATCH", token: token)
    }
}

// MARK: - Request Models
struct LoginRequest: Codable {
    let email: String
    let password: String
}

// Dans AuthService.swift - MODIFIEZ RegisterRequest
struct RegisterRequest: Codable {
    let username: String
    let email: String
    let password: String
    let full_name: String
    let role: String
    let preferred_categories: [String]?
    let profile_picture: String? // ✅ Ajout du champ photo de profil
    
    init(username: String, email: String, password: String, fullName: String, role: String, preferredCategories: [String]? = nil, profilePicture: String? = nil) {
        self.username = username
        self.email = email
        self.password = password
        self.full_name = fullName
        self.role = role
        self.preferred_categories = preferredCategories
        self.profile_picture = profilePicture // ✅ Initialisation
    }
}

struct UpdateProfileRequest: Codable {
    let username: String?
    let full_name: String?
    let bio: String?
    let profile_picture: String?
    let preferred_categories: [String]?
}

struct ChangePasswordRequest: Codable {
    let current_password: String
    let new_password: String
}

struct DeleteAccountRequest: Codable {
    let password: String
}

// MARK: - Response Models
struct LoginResponse: Codable {
    let statusCode: Int
    let message: String
    let data: LoginData
}

struct LoginData: Codable {
    let access_token: String
    let token_type: String
    let expires_in: String
    let user: User
}

struct RegisterResponse: Codable {
    let statusCode: Int
    let message: String
    let data: User
}

struct UserResponse: Codable {
    let statusCode: Int
    let message: String
    let data: User
}
