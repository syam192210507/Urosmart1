import Foundation

/// Centralized app configuration
struct AppConfig {
    
    // MARK: - API Configuration
    
    /// Base URL for backend API
    /// Can be overridden via Info.plist key "API_BASE_URL"
    static var apiBaseURL: String {
        if let urlString = Bundle.main.object(forInfoDictionaryKey: "API_BASE_URL") as? String,
           !urlString.isEmpty {
            return urlString
        }
        
        #if DEBUG
        return "http://localhost:5000"  // Main backend API
        #else
        return "https://api.urosmart.com" // Replace with production URL
        #endif
    }
    
    /// Federated learning server endpoint
    static var federatedServerURL: String {
        return "\(apiBaseURL)/api/federated"
    }
    
    /// Auth endpoints
    static var authSignupURL: String {
        return "\(apiBaseURL)/api/auth/signup"
    }
    
    static var authLoginURL: String {
        return "\(apiBaseURL)/api/auth/login"
    }
    
    static var authMeURL: String {
        return "\(apiBaseURL)/api/auth/me"
    }
    
    /// Reports endpoints
    static var reportsURL: String {
        return "\(apiBaseURL)/api/reports"
    }
    
    // MARK: - Sync Configuration
    
    /// How often to sync reports when online (seconds)
    static let reportSyncInterval: TimeInterval = 300 // 5 minutes
    
    /// How often to check for global model updates (seconds)
    static let modelSyncInterval: TimeInterval = 21600 // 6 hours
    
    /// Maximum number of reports to keep in outbox before warning
    static let maxOutboxReports = 50
    
    /// Request timeout for API calls (seconds)
    static let requestTimeout: TimeInterval = 30
    
    // MARK: - Federated Learning Configuration
    
    /// Minimum samples before local training
    static let minTrainingSamples = 10
    
    /// Maximum training samples to keep
    static let maxTrainingSamples = 100
    
    /// Local training epochs
    static let localEpochs = 3
    
    /// Training batch size
    static let trainingBatchSize = 8
}
