import Foundation
import Combine

class APIService: ObservableObject {
    //private let baseURL = "http://localhost:3000"
    //private let baseURL = "https://platenet-api-mlm5.onrender.com"
    
    private let baseURL = "https://platenet-api-rsqj.onrender.com"
    //private let timeoutInterval: TimeInterval = 30
    
    static let shared = APIService()
    private init() {}
    
    // MARK: - Generic Request Method
    func request<T: Decodable>(
        _ endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        token: String? = nil
    ) -> AnyPublisher<T, Error> {
        
        let fullURL = "\(baseURL)\(endpoint)"
        print("🌐 API Request: \(method) \(fullURL)")
        
        guard let url = URL(string: fullURL) else {
            return Fail(error: APIError.invalidURL)
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        //request.timeoutInterval = timeoutInterval
        
        if let token = token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            print("🔐 Token: \(token.prefix(20))...")
        }
        
        if let body = body {
            request.httpBody = body
            if let jsonString = String(data: body, encoding: .utf8) {
                print("📦 Request Body: \(jsonString)")
            }
        }
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw APIError.invalidResponse
                }
                
                print("📡 Response Status: \(httpResponse.statusCode)")
                
                // ✅ CRITIQUE: Toujours afficher la réponse complète pour debug
                if let responseString = String(data: data, encoding: .utf8) {
                    print("📡 FULL Response Body:")
                    //print("=" * 50)
                    print(responseString)
                    //print("=" * 50)
                }
                
                if !(200...299).contains(httpResponse.statusCode) {
                    if let errorResponse = try? JSONDecoder().decode(NestJSErrorResponse.self, from: data) {
                        throw APIError.serverError(
                            statusCode: httpResponse.statusCode,
                            message: errorResponse.message ?? "Unknown server error"
                        )
                    } else {
                        let errorBody = String(data: data, encoding: .utf8) ?? "No error message"
                        throw APIError.serverError(
                            statusCode: httpResponse.statusCode,
                            message: errorBody
                        )
                    }
                }
                
                return data
            }
        // Dans APIService.swift - modifiez la partie .decode
        .decode(type: T.self, decoder: JSONDecoder())
        .catch { error -> AnyPublisher<T, Error> in
            print("❌ DECODING ERROR - Détails complets:")
            print("❌ Error type: \(type(of: error))")
            print("❌ Error description: \(error.localizedDescription)")
            
            if let decodingError = error as? DecodingError {
                switch decodingError {
                case .dataCorrupted(let context):
                    print("❌ Data corrupted:")
                    print("   - Context: \(context.debugDescription)")
                    print("   - Coding path: \(context.codingPath)")
                case .keyNotFound(let key, let context):
                    print("❌ Key not found: '\(key.stringValue)'")
                    print("   - Context: \(context.debugDescription)")
                    print("   - Coding path: \(context.codingPath)")
                case .typeMismatch(let type, let context):
                    print("❌ Type mismatch for type: \(type)")
                    print("   - Context: \(context.debugDescription)")
                    print("   - Coding path: \(context.codingPath)")
                case .valueNotFound(let type, let context):
                    print("❌ Value not found for type: \(type)")
                    print("   - Context: \(context.debugDescription)")
                    print("   - Coding path: \(context.codingPath)")
                @unknown default:
                    print("❌ Unknown decoding error")
                }
            }
            
            // Afficher les données brutes pour debug
            if let urlRequest = request as? URLRequest,
               let url = urlRequest.url {
                print("❌ URL: \(url.absoluteString)")
            }
            
            return Fail(error: error).eraseToAnyPublisher()
        }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - API Request with /api prefix
    func apiRequest<T: Decodable>(
        _ endpoint: String,
        method: String = "GET",
        body: Data? = nil,
        token: String? = nil
    ) -> AnyPublisher<T, Error> {
        
        let apiEndpoint = "/api\(endpoint)"
        return request(apiEndpoint, method: method, body: body, token: token)
    }
    
    // MARK: - Upload Video
    func uploadVideo(_ videoData: Data, fileName: String, token: String) -> AnyPublisher<UploadResponse, Error> {
        let endpoint = "/api/upload/video"
        
        let fullURL = "\(baseURL)\(endpoint)"
        print("📤 Uploading to: \(fullURL)")
        
        guard let url = URL(string: fullURL) else {
            return Fail(error: APIError.invalidURL)
                .eraseToAnyPublisher()
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 60
        
        var body = Data()
        
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(fileName)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: video/mp4\r\n\r\n".data(using: .utf8)!)
        body.append(videoData)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        print("📤 Uploading video: \(fileName) - \(videoData.count) bytes")
        
        return URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { data, response in
                guard let httpResponse = response as? HTTPURLResponse else {
                    throw APIError.invalidResponse
                }
                
                print("📡 Upload Response Status: \(httpResponse.statusCode)")
                
                if let responseString = String(data: data, encoding: .utf8) {
                    print("📥 Upload response:")
                    print(responseString)
                }
                
                if !(200...299).contains(httpResponse.statusCode) {
                    if let errorResponse = try? JSONDecoder().decode(NestJSErrorResponse.self, from: data) {
                        throw APIError.serverError(
                            statusCode: httpResponse.statusCode,
                            message: errorResponse.message ?? "Upload failed with status \(httpResponse.statusCode)"
                        )
                    } else {
                        let errorBody = String(data: data, encoding: .utf8) ?? "No error details"
                        throw APIError.serverError(
                            statusCode: httpResponse.statusCode,
                            message: "Upload failed: \(errorBody)"
                        )
                    }
                }
                
                return data
            }
            .decode(type: UploadResponse.self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }
    
    // MARK: - Test Connection
    func testConnection() -> AnyPublisher<String, Error> {
        return request("/api/auth/login", method: "GET")
    }
}

// MARK: - Error Handling
enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(statusCode: Int, message: String)
    case decodingError
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .serverError(let statusCode, let message):
            return "\(message) (Error \(statusCode))"
        case .decodingError:
            return "Failed to process server response"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}

struct NestJSErrorResponse: Codable {
    let statusCode: Int?
    let message: String?
    let error: String?
}

// MARK: - Social Login Models
struct SocialLoginRequest: Codable {
    let provider: String
    let token: String
    let email: String
    let name: String
}

struct SocialLoginResponse: Codable {
    let statusCode: Int?
    let message: String?
    let data: SocialLoginData
}

struct SocialLoginData: Codable {
    let access_token: String
    let token_type: String
    let expires_in: String
    let user: User
}
