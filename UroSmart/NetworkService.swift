import Foundation

// MARK: - Network Service
class NetworkService {
    static let shared = NetworkService()
    
    private init() {}
    
    // MARK: - Authentication
    
    // OFFLINE MODE: Works without backend server
    func signup(phoneNumber: String, email: String, password: String) async throws -> User {
        // Save credentials locally for offline use
        UserDefaults.standard.set(email, forKey: "user_email")
        UserDefaults.standard.set(password, forKey: "user_password")
        UserDefaults.standard.set(phoneNumber, forKey: "user_phone")
        
        // Create offline user
        let user = User(
            id: Int.random(in: 1...10000),
            phone_number: phoneNumber,
            email: email,
            created_at: ISO8601DateFormatter().string(from: Date())
        )
        
        // Save user data
        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: "current_user")
        }
        
        return user
    }
    
    // OFFLINE MODE: Works without backend server
    func login(email: String, password: String) async throws -> User {
        // Check stored credentials
        guard let storedEmail = UserDefaults.standard.string(forKey: "user_email"),
              let storedPassword = UserDefaults.standard.string(forKey: "user_password") else {
            throw NetworkError.invalidCredentials
        }
        
        // Validate credentials
        guard email == storedEmail && password == storedPassword else {
            throw NetworkError.invalidCredentials
        }
        
        // Load saved user
        if let userData = UserDefaults.standard.data(forKey: "current_user"),
           let user = try? JSONDecoder().decode(User.self, from: userData) {
            return user
        }
        
        // Fallback: create user from stored data
        let phoneNumber = UserDefaults.standard.string(forKey: "user_phone") ?? ""
        return User(
            id: Int.random(in: 1...10000),
            phone_number: phoneNumber,
            email: storedEmail,
            created_at: ISO8601DateFormatter().string(from: Date())
        )
    }
    
    
    func logout() {
        UserDefaults.standard.removeObject(forKey: "user_email")
        UserDefaults.standard.removeObject(forKey: "user_password")
        UserDefaults.standard.removeObject(forKey: "user_phone")
        UserDefaults.standard.removeObject(forKey: "current_user")
    }
    
}

// MARK: - Models


struct User: Codable {
    let id: Int
    let phone_number: String
    let email: String
    let created_at: String
}


// MARK: - Network Errors

enum NetworkError: LocalizedError {
    case invalidCredentials
    
    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "Invalid email or password"
        }
    }
}
