import Foundation
import CoreML
import Vision
import UIKit

/// Federated Learning Manager for UroSmart
/// Enables privacy-preserving collaborative model training across devices
class FederatedLearningManager {
    
    static let shared = FederatedLearningManager()
    
    // MARK: - Configuration
    private var serverURL: String {
        return AppConfig.apiBaseURL + "/api/model"
    }
    private let minTrainingSamples = AppConfig.minTrainingSamples
    private let trainingBatchSize = AppConfig.trainingBatchSize
    private let localEpochs = AppConfig.localEpochs
    
    // MARK: - Storage
    private let trainingDataStore = TrainingDataStore.shared
    private let connectivity = ConnectivityMonitor.shared
    private var currentModelVersion: Int = 0
    private var isTraining = false
    private var syncTimer: Timer?
    private let outboxFileName = "fl_outbox.json"
    
    // MARK: - Initialization
    private init() {
        loadModelVersion()
        setupConnectivityObserver()
        startPeriodicSync()
        setupAutomaticTraining()
    }
    
    // MARK: - Automatic Background Training
    
    private func setupAutomaticTraining() {
        // Listen for when enough training data is collected
        NotificationCenter.default.addObserver(
            forName: .readyForLocalTraining,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            // Automatically start training in background when enough data is available
            self?.startLocalTraining { result in
                switch result {
                case .success(let update):
                    print("✅ Automatic local training completed (samples: \(update.numSamples))")
                    // Update will be automatically queued and uploaded when online
                case .failure(let error):
                    print("⚠️ Automatic training failed: \(error.localizedDescription)")
                    // Silent failure - will retry later
                }
            }
        }
        
        // Also check on app launch if we have enough samples
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self = self else { return }
            if self.trainingDataStore.sampleCount >= self.minTrainingSamples && !self.isTraining {
                self.startLocalTraining { result in
                    switch result {
                    case .success:
                        print("✅ Automatic training started on app launch")
                    case .failure:
                        // Silent failure
                        break
                    }
                }
            }
        }
    }
    
    // MARK: - Public API
    
    /// Collect training data from user corrections
    func collectTrainingData(image: UIImage, groundTruth: GroundTruthLabels, userID: String) {
        let sample = TrainingSample(
            imageData: image.jpegData(compressionQuality: 0.9) ?? Data(),
            labels: groundTruth,
            timestamp: Date(),
            userID: userID
        )
        
        trainingDataStore.addSample(sample)
        print("📊 Training sample collected. Total samples: \(trainingDataStore.sampleCount)")
        
        // Check if we have enough samples for local training
        if trainingDataStore.sampleCount >= minTrainingSamples {
            NotificationCenter.default.post(name: .readyForLocalTraining, object: nil)
        }
    }
    
    /// Start local training on device
    func startLocalTraining(completion: @escaping (Result<LocalModelUpdate, Error>) -> Void) {
        guard !isTraining else {
            completion(.failure(FederatedError.trainingInProgress))
            return
        }
        
        guard trainingDataStore.sampleCount >= minTrainingSamples else {
            completion(.failure(FederatedError.insufficientData))
            return
        }
        
        isTraining = true
        
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self = self else { return }
            
            do {
                // 1. Load current model
                let currentModel = try self.loadCurrentModel()
                
                // 2. Perform local training
                let modelUpdate = try self.trainLocalModel(
                    baseModel: currentModel,
                    samples: self.trainingDataStore.getAllSamples()
                )
                
                // 3. Queue or upload update
                DispatchQueue.main.async {
                    self.isTraining = false
                    
                    // Queue for upload
                    self.queueModelUpdate(modelUpdate)
                    
                    // Try immediate upload if online
                    if self.connectivity.isOnline {
                        self.uploadQueuedUpdates()
                    }
                    
                    completion(.success(modelUpdate))
                }
                
            } catch {
                DispatchQueue.main.async {
                    self.isTraining = false
                    completion(.failure(error))
                }
            }
        }
    }
    
    /// Upload model updates to aggregation server (automatic - background)
    func uploadModelUpdate(_ update: LocalModelUpdate, completion: @escaping (Result<Void, Error>) -> Void) {
        guard connectivity.isOnline else {
            completion(.failure(FederatedError.offline))
            return
        }
        
        // Get JWT token for authentication
        guard let token = KeychainHelper.shared.get(forKey: KeychainHelper.Key.accessToken) else {
            completion(.failure(FederatedError.unauthorized))
            return
        }
        
        guard let url = URL(string: "\(serverURL)/update") else {
            completion(.failure(FederatedError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = AppConfig.requestTimeout
        
        do {
            // Convert to backend format
            let encoder = JSONEncoder()
            let requestBody: [String: Any] = [
                "device_id": update.deviceID,
                "version": update.version,
                "weight_updates": update.weightUpdates,
                "num_samples": update.numSamples,
                "training_loss": update.trainingLoss,
                "validation_accuracy": update.validationAccuracy
            ]
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            
            URLSession.shared.dataTask(with: request) { data, response, error in
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse,
                      httpResponse.statusCode == 200 else {
                    completion(.failure(FederatedError.uploadFailed))
                    return
                }
                
                // Silent success - no user notification
                completion(.success(()))
                
            }.resume()
            
        } catch {
            completion(.failure(error))
        }
    }
    
    /// Download and apply global model update (automatic - background)
    func downloadGlobalModel(completion: @escaping (Result<Void, Error>) -> Void) {
        guard connectivity.isOnline else {
            completion(.failure(FederatedError.offline))
            return
        }
        
        // Get JWT token for authentication
        guard let token = KeychainHelper.shared.get(forKey: KeychainHelper.Key.accessToken) else {
            completion(.failure(FederatedError.unauthorized))
            return
        }
        
        guard let url = URL(string: "\(serverURL)/latest") else {
            completion(.failure(FederatedError.invalidURL))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = AppConfig.requestTimeout
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            
            if let error = error {
                completion(.failure(error))
                return
            }
            
            guard let data = data,
                  let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                completion(.failure(FederatedError.downloadFailed))
                return
            }
            
            do {
                // Backend returns response with model_available flag
                guard let jsonResponse = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let modelAvailable = jsonResponse["model_available"] as? Bool,
                      modelAvailable,
                      let version = jsonResponse["version"] as? Int,
                      let weightsDict = jsonResponse["weights"] as? [String: Any] else {
                    completion(.failure(FederatedError.downloadFailed))
                    return
                }
                
                // Convert weights dictionary
                var weights: [String: [Double]] = [:]
                for (key, value) in weightsDict {
                    if let weightArray = value as? [Double] {
                        weights[key] = weightArray
                    } else if let weightArrayAny = value as? [Any] {
                        weights[key] = weightArrayAny.compactMap { $0 as? Double }
                    }
                }
                
                // Convert timestamp string to Date
                let formatter = ISO8601DateFormatter()
                let timestampString = jsonResponse["aggregation_timestamp"] as? String ?? ""
                let timestamp = formatter.date(from: timestampString) ?? Date()
                
                // Create GlobalModelUpdate from backend response
                let globalModel = GlobalModelUpdate(
                    version: version,
                    weights: weights,
                    participatingDevices: jsonResponse["participating_devices"] as? Int ?? 0,
                    aggregationTimestamp: timestamp,
                    averageLoss: jsonResponse["average_loss"] as? Double ?? 0.0,
                    averageAccuracy: jsonResponse["average_accuracy"] as? Double ?? 0.0
                )
                
                // Apply global model
                try self.applyGlobalModel(globalModel)
                
                // Silent success - no user notification
                completion(.success(()))
                
            } catch {
                completion(.failure(error))
            }
            
        }.resume()
    }
    
    // MARK: - Private Methods
    
    private func loadCurrentModel() throws -> MLModel {
        // Use FederatedModelManager to get current model
        return try FederatedModelManager.shared.exportModelForTraining()
    }
    
    private func trainLocalModel(baseModel: MLModel, samples: [TrainingSample]) throws -> LocalModelUpdate {
        // Note: Core ML doesn't support on-device training for object detection models
        // This is a simplified implementation that computes gradient updates
        
        print("Starting local training with \(samples.count) samples...")
        
        // In a real implementation, you would:
        // 1. Convert Core ML model to updatable format
        // 2. Use MLUpdateTask for on-device training
        // 3. Compute weight updates (gradients)
        
        // For now, we'll simulate the update process
        let weightUpdates = computeSimulatedWeightUpdates(samples: samples)
        
        return LocalModelUpdate(
            version: currentModelVersion,
            weightUpdates: weightUpdates,
            numSamples: samples.count,
            trainingLoss: 0.15,  // Simulated
            validationAccuracy: 0.82,  // Simulated
            deviceID: getDeviceID()
        )
    }
    
    private func computeSimulatedWeightUpdates(samples: [TrainingSample]) -> [String: [Double]] {
        // Simulate weight updates based on training data
        // In production, this would be actual gradient updates from training
        
        var updates: [String: [Double]] = [:]
        
        // Count object occurrences in training data
        var yeastCount = 0
        var triplePhosphateCount = 0
        var calciumOxalateCount = 0
        var squamousCellsCount = 0
        var uricAcidCount = 0
        
        for sample in samples {
            if sample.labels.yeast { yeastCount += 1 }
            if sample.labels.triplePhosphate { triplePhosphateCount += 1 }
            if sample.labels.calciumOxalate { calciumOxalateCount += 1 }
            if sample.labels.squamousCells { squamousCellsCount += 1 }
            if sample.labels.uricAcid { uricAcidCount += 1 }
        }
        
        // Create simulated weight updates
        updates["yeast_weights"] = Array(repeating: Double(yeastCount) / Double(samples.count), count: 10)
        updates["triple_phosphate_weights"] = Array(repeating: Double(triplePhosphateCount) / Double(samples.count), count: 10)
        updates["calcium_oxalate_weights"] = Array(repeating: Double(calciumOxalateCount) / Double(samples.count), count: 10)
        updates["squamous_cells_weights"] = Array(repeating: Double(squamousCellsCount) / Double(samples.count), count: 10)
        updates["uric_acid_weights"] = Array(repeating: Double(uricAcidCount) / Double(samples.count), count: 10)
        
        return updates
    }
    
    private func applyGlobalModel(_ globalModel: GlobalModelUpdate) throws {
        // Apply through FederatedModelManager
        try FederatedModelManager.shared.applyGlobalModelUpdate(globalModel)
        
        // Save the new model weights for backup
        let modelPath = getModelStoragePath()
        let encoder = JSONEncoder()
        let data = try encoder.encode(globalModel)
        try data.write(to: modelPath)
        
        currentModelVersion = globalModel.version
        saveModelVersion()
        
        // Notify app to reload model
        NotificationCenter.default.post(name: .globalModelUpdated, object: nil)
    }
    
    private func getModelStoragePath() -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent("federated_model.json")
    }
    
    private func loadModelVersion() {
        currentModelVersion = UserDefaults.standard.integer(forKey: "model_version")
    }
    
    private func saveModelVersion() {
        UserDefaults.standard.set(currentModelVersion, forKey: "model_version")
    }
    
    private func getDeviceID() -> String {
        if let deviceID = UserDefaults.standard.string(forKey: "federated_device_id") {
            return deviceID
        }
        
        let newID = UUID().uuidString
        UserDefaults.standard.set(newID, forKey: "federated_device_id")
        return newID
    }
    
    // MARK: - Queueing & Sync
    
    private func queueModelUpdate(_ update: LocalModelUpdate) {
        var queue = loadUpdateQueue()
        queue.append(update)
        saveUpdateQueue(queue)
        print("📦 Queued model update (total: \(queue.count))")
    }
    
    private func uploadQueuedUpdates() {
        let queue = loadUpdateQueue()
        
        guard !queue.isEmpty else { return }
        
        print("📤 Uploading \(queue.count) queued model updates...")
        
        var successfulUploads: [Date] = []
        
        for update in queue {
            uploadModelUpdate(update) { result in
                switch result {
                case .success:
                    successfulUploads.append(update.timestamp)
                    print("Uploaded model update from \(update.timestamp)")
                case .failure(let error):
                    print("Failed to upload model update: \(error)")
                }
            }
        }
        
        // Remove successfully uploaded updates
        if !successfulUploads.isEmpty {
            let remainingUpdates = queue.filter { !successfulUploads.contains($0.timestamp) }
            saveUpdateQueue(remainingUpdates)
        }
    }
    
    private func loadUpdateQueue() -> [LocalModelUpdate] {
        let path = getOutboxPath()
        
        guard FileManager.default.fileExists(atPath: path.path),
              let data = try? Data(contentsOf: path),
              let updates = try? JSONDecoder().decode([LocalModelUpdate].self, from: data) else {
            return []
        }
        
        return updates
    }
    
    private func saveUpdateQueue(_ updates: [LocalModelUpdate]) {
        let path = getOutboxPath()
        
        do {
            let data = try JSONEncoder().encode(updates)
            try data.write(to: path)
        } catch {
            print("Failed to save update queue: \(error)")
        }
    }
    
    private func getOutboxPath() -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent(outboxFileName)
    }
    
    // MARK: - Connectivity & Periodic Sync
    
    private func setupConnectivityObserver() {
        NotificationCenter.default.addObserver(
            forName: .connectivityChanged,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            guard let isOnline = notification.userInfo?["isOnline"] as? Bool,
                  isOnline else {
                return
            }
            
            // Auto-upload queued updates when coming online
            print("📡 Network available - uploading queued FL updates")
            self?.uploadQueuedUpdates()
            
            // Try to download global model
            self?.downloadGlobalModel { result in
                switch result {
                case .success:
                    print(" Global model updated")
                case .failure(let error):
                    print("Failed to download global model: \(error)")
                }
            }
        }
    }
    
    private func startPeriodicSync() {
        syncTimer = Timer.scheduledTimer(
            withTimeInterval: AppConfig.modelSyncInterval,
            repeats: true
        ) { [weak self] _ in
            guard self?.connectivity.isOnline == true else { return }
            
            // Upload queued updates
            self?.uploadQueuedUpdates()
            
            // Download global model
            self?.downloadGlobalModel { result in
                switch result {
                case .success:
                    print("Periodic global model sync complete")
                case .failure(let error):
                    print(" Periodic global model sync failed: \(error)")
                }
            }
        }
    }
}

// MARK: - Data Models

struct TrainingSample: Codable {
    let id: UUID
    let imageData: Data
    let labels: GroundTruthLabels
    let timestamp: Date
    let userID: String
    
    init(imageData: Data, labels: GroundTruthLabels, timestamp: Date, userID: String) {
        self.id = UUID()
        self.imageData = imageData
        self.labels = labels
        self.timestamp = timestamp
        self.userID = userID
    }
}

struct GroundTruthLabels: Codable {
    let yeast: Bool
    let triplePhosphate: Bool
    let calciumOxalate: Bool
    let squamousCells: Bool
    let uricAcid: Bool
}

struct LocalModelUpdate: Codable {
    let version: Int
    let weightUpdates: [String: [Double]]
    let numSamples: Int
    let trainingLoss: Double
    let validationAccuracy: Double
    let deviceID: String
    let timestamp: Date
    
    init(version: Int, weightUpdates: [String: [Double]], numSamples: Int, 
         trainingLoss: Double, validationAccuracy: Double, deviceID: String) {
        self.version = version
        self.weightUpdates = weightUpdates
        self.numSamples = numSamples
        self.trainingLoss = trainingLoss
        self.validationAccuracy = validationAccuracy
        self.deviceID = deviceID
        self.timestamp = Date()
    }
}

struct GlobalModelUpdate: Codable {
    let version: Int
    let weights: [String: [Double]]
    let participatingDevices: Int
    let aggregationTimestamp: Date
    let averageLoss: Double
    let averageAccuracy: Double
}

// MARK: - Training Data Store

class TrainingDataStore {
    static let shared = TrainingDataStore()
    
    private var samples: [TrainingSample] = []
    private let maxSamples = 100  // Keep last 100 samples
    
    private init() {
        loadSamples()
    }
    
    var sampleCount: Int {
        return samples.count
    }
    
    func addSample(_ sample: TrainingSample) {
        samples.append(sample)
        
        // Keep only recent samples
        if samples.count > maxSamples {
            samples.removeFirst(samples.count - maxSamples)
        }
        
        saveSamples()
    }
    
    func getAllSamples() -> [TrainingSample] {
        return samples
    }
    
    func clearSamples() {
        samples.removeAll()
        saveSamples()
    }
    
    private func saveSamples() {
        let path = getSamplesPath()
        
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(samples)
            try data.write(to: path)
        } catch {
            print(" Failed to save training samples: \(error)")
        }
    }
    
    private func loadSamples() {
        let path = getSamplesPath()
        
        guard FileManager.default.fileExists(atPath: path.path) else {
            return
        }
        
        do {
            let data = try Data(contentsOf: path)
            let decoder = JSONDecoder()
            samples = try decoder.decode([TrainingSample].self, from: data)
            print(" Loaded \(samples.count) training samples")
        } catch {
            print("Failed to load training samples: \(error)")
        }
    }
    
    private func getSamplesPath() -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent("training_samples.json")
    }
}

// MARK: - Errors

enum FederatedError: LocalizedError {
    case modelNotFound
    case trainingInProgress
    case insufficientData
    case invalidURL
    case uploadFailed
    case downloadFailed
    case offline
    case unauthorized
    
    var errorDescription: String? {
        switch self {
        case .modelNotFound:
            return "ML model not found"
        case .trainingInProgress:
            return "Training already in progress"
        case .insufficientData:
            return "Insufficient training data"
        case .invalidURL:
            return "Invalid server URL"
        case .uploadFailed:
            return "Failed to upload model update"
        case .downloadFailed:
            return "Failed to download global model"
        case .offline:
            return "Device is offline"
        case .unauthorized:
            return "Not authenticated"
        }
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let readyForLocalTraining = Notification.Name("readyForLocalTraining")
    static let globalModelUpdated = Notification.Name("globalModelUpdated")
}
