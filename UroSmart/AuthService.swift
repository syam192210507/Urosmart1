import Foundation

/// Authentication service with offline/online support
class AuthService {
    static let shared = AuthService()
    
    private let keychain = KeychainHelper.shared
    private let connectivity = ConnectivityMonitor.shared
    
    private init() {}
    
    // MARK: - Signup
    
    func signup(phoneNumber: String, email: String, password: String) async throws -> User {
        if connectivity.isOnline {
            // Try backend signup
            do {
                return try await signupOnline(phoneNumber: phoneNumber, email: email, password: password)
            } catch {
                print(" Backend signup failed, falling back to offline: \(error)")
                // Fall through to offline signup
            }
        }
        
        // Offline signup
        return try signupOffline(phoneNumber: phoneNumber, email: email, password: password)
    }
    
    private func signupOnline(phoneNumber: String, email: String, password: String) async throws -> User {
        guard let url = URL(string: AppConfig.authSignupURL) else {
            throw AuthError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = AppConfig.requestTimeout
        
        let body: [String: String] = [
            "phone_number": phoneNumber,
            "email": email,
            "password": password
        ]
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        guard httpResponse.statusCode == 201 else {
            if let errorResponse = try? JSONDecoder().decode([String: String].self, from: data),
               let errorMessage = errorResponse["error"] {
                throw AuthError.serverError(errorMessage)
            }
            throw AuthError.serverError("Signup failed with status \(httpResponse.statusCode)")
        }
        
        let signupResponse = try JSONDecoder().decode(SignupResponse.self, from: data)
        
        // Save credentials securely
        _ = keychain.save(email, forKey: KeychainHelper.Key.email)
        _ = keychain.save(password, forKey: KeychainHelper.Key.password)
        _ = keychain.save(phoneNumber, forKey: KeychainHelper.Key.phoneNumber)
        
        if let token = signupResponse.access_token {
            _ = keychain.save(token, forKey: KeychainHelper.Key.accessToken)
        }
        
        // Cache user data
        cacheUser(signupResponse.user)
        
        print("✅ Online signup successful")
        return signupResponse.user
    }
    
    private func signupOffline(phoneNumber: String, email: String, password: String) throws -> User {
        // Check if user already exists
        if keychain.get(forKey: KeychainHelper.Key.email) != nil {
            throw AuthError.emailAlreadyExists
        }
        
        // Save credentials securely
        _ = keychain.save(email, forKey: KeychainHelper.Key.email)
        _ = keychain.save(password, forKey: KeychainHelper.Key.password)
        _ = keychain.save(phoneNumber, forKey: KeychainHelper.Key.phoneNumber)
        
        // Create offline user
        let user = User(
            id: Int.random(in: 1...10000),
            phone_number: phoneNumber,
            email: email,
            created_at: ISO8601DateFormatter().string(from: Date())
        )
        
        cacheUser(user)
        
        print("✅ Offline signup successful")
        return user
    }
    
    // MARK: - Login
    
    func login(email: String, password: String) async throws -> User {
        if connectivity.isOnline {
            // Try backend login
            do {
                return try await loginOnline(email: email, password: password)
            } catch {
                print("⚠️ Backend login failed, falling back to offline: \(error)")
                // Fall through to offline login
            }
        }
        
        // Offline login
        return try loginOffline(email: email, password: password)
    }
    
    private func loginOnline(email: String, password: String) async throws -> User {
        guard let url = URL(string: AppConfig.authLoginURL) else {
            throw AuthError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = AppConfig.requestTimeout
        
        let body: [String: String] = [
            "email": email,
            "password": password
        ]
        
        request.httpBody = try JSONEncoder().encode(body)
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw AuthError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            throw AuthError.invalidCredentials
        }
        
        let loginResponse = try JSONDecoder().decode(LoginResponse.self, from: data)
        
        // Update stored credentials
        _ = keychain.save(email, forKey: KeychainHelper.Key.email)
        _ = keychain.save(password, forKey: KeychainHelper.Key.password)
        
        if let token = loginResponse.access_token {
            _ = keychain.save(token, forKey: KeychainHelper.Key.accessToken)
        }
        
        // Cache user data
        cacheUser(loginResponse.user)
        
        print("✅ Online login successful")
        return loginResponse.user
    }
    
    private func loginOffline(email: String, password: String) throws -> User {
        // Check stored credentials
        guard let storedEmail = keychain.get(forKey: KeychainHelper.Key.email),
              let storedPassword = keychain.get(forKey: KeychainHelper.Key.password) else {
            throw AuthError.invalidCredentials
        }
        
        // Validate credentials
        guard email == storedEmail && password == storedPassword else {
            throw AuthError.invalidCredentials
        }
        
        // Load cached user
        guard let user = getCachedUser() else {
            throw AuthError.userNotFound
        }
        
        print("✅ Offline login successful")
        return user
    }
    
    // MARK: - Logout
    
    func logout() {
        _ = keychain.delete(forKey: KeychainHelper.Key.email)
        _ = keychain.delete(forKey: KeychainHelper.Key.password)
        _ = keychain.delete(forKey: KeychainHelper.Key.phoneNumber)
        _ = keychain.delete(forKey: KeychainHelper.Key.accessToken)
        
        UserDefaults.standard.removeObject(forKey: "cached_user")
        
        print("✅ Logout successful")
    }
    
    // MARK: - Current User
    
    func getCurrentUser() -> User? {
        return getCachedUser()
    }
    
    func isLoggedIn() -> Bool {
        return getCachedUser() != nil
    }
    
    // MARK: - Private Helpers
    
    private func cacheUser(_ user: User) {
        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: "cached_user")
        }
    }
    
    private func getCachedUser() -> User? {
        guard let userData = UserDefaults.standard.data(forKey: "cached_user"),
              let user = try? JSONDecoder().decode(User.self, from: userData) else {
            return nil
        }
        return user
    }
}

// MARK: - Response Models

struct SignupResponse: Codable {
    let message: String
    let user: User
    let access_token: String?
}

struct LoginResponse: Codable {
    let message: String
    let user: User
    let access_token: String?
}

// MARK: - Errors

enum AuthError: LocalizedError {
    case invalidURL
    case invalidResponse
    case invalidCredentials
    case emailAlreadyExists
    case userNotFound
    case serverError(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL"
        case .invalidResponse:
            return "Invalid server response"
        case .invalidCredentials:
            return "Invalid email or password"
        case .emailAlreadyExists:
            return "Email already registered"
        case .userNotFound:
            return "User not found"
        case .serverError(let message):
            return message
        }
    }
}
