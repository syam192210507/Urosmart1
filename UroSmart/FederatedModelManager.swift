import Foundation
import CoreML
import Vision

/// Manages ML model lifecycle with federated learning integration
class FederatedModelManager {
    
    static let shared = FederatedModelManager()
    
    // MARK: - Properties
    private var currentModel: VNCoreMLModel?
    private var modelVersion: Int = 0

    // Name of your YOLO CoreML model without extension
    private let modelName = "best"
    
    // MARK: - Initialization
    private init() {
        loadModel()
        setupModelUpdateNotifications()
    }
    
    // MARK: - Model Loading
    
    /// Load the current ML model (either base or federated-updated version)
    func loadModel() {
        // 1. Try to load federated-updated model first
        if let federatedModel = loadFederatedModel() {
            currentModel = federatedModel
            print(" Loaded federated-updated model (version \(modelVersion))")
            return
        }
        
        // 2. Fallback to base model from bundle
        if let baseModel = loadBaseModel() {
            currentModel = baseModel
            print(" Loaded base ML model from bundle")
            return
        }
        
        print("CRITICAL: No ML model available!")
    }
    
    /// Load base model from app bundle (best.mlpackage)
    private func loadBaseModel() -> VNCoreMLModel? {
        // Try to load from root of bundle first
        var modelURL = Bundle.main.url(
            forResource: modelName,
            withExtension: "mlpackage"
        )
        
        // If not found, also try common subdirectory used in this project
        if modelURL == nil {
            modelURL = Bundle.main.url(
                forResource: modelName,
                withExtension: "mlpackage",
                subdirectory: "ml_training"
            )
        }
        
        guard let finalURL = modelURL else {
            print("❌ Base model not found: \(modelName).mlpackage (tried bundle root and ml_training/)")
            return nil
        }
        
        do {
            let mlModel = try MLModel(contentsOf: finalURL)
            let visionModel = try VNCoreMLModel(for: mlModel)
            return visionModel
        } catch {
            print("❌ Failed to load CoreML model from \(finalURL): \(error)")
            return nil
        }
    }
    
    /// Load federated-updated model from documents directory
    private func loadFederatedModel() -> VNCoreMLModel? {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let federatedModelPath = documentsPath.appendingPathComponent("federated_model.mlmodelc")
        
        guard FileManager.default.fileExists(atPath: federatedModelPath.path) else {
            return nil
        }
        
        do {
            let mlModel = try MLModel(contentsOf: federatedModelPath)
            let visionModel = try VNCoreMLModel(for: mlModel)
            
            // Load version info
            if let versionData = UserDefaults.standard.data(forKey: "federated_model_version"),
               let version = try? JSONDecoder().decode(Int.self, from: versionData) {
                modelVersion = version
            }
            
            return visionModel
        } catch {
            print("Failed to load federated model: \(error)")
            return nil
        }
    }
    
    // MARK: - Model Access
    
    /// Get current model for inference
    func getCurrentModel() -> VNCoreMLModel? {
        return currentModel
    }
    
    /// Get current model version
    func getModelVersion() -> Int {
        return modelVersion
    }
    
    // MARK: - Federated Learning Integration
    
    /// Apply global model update from federated learning
    func applyGlobalModelUpdate(_ update: GlobalModelUpdate) throws {
        print(" Applying global model update (version \(update.version))...")
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let updatePath = documentsPath.appendingPathComponent("federated_update.json")
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(update)
        try data.write(to: updatePath)
        
        // Save version
        modelVersion = update.version
        let versionData = try encoder.encode(modelVersion)
        UserDefaults.standard.set(versionData, forKey: "federated_model_version")
        
        print(" Global model update applied (version \(modelVersion))")
        
        // Notify for reload
        NotificationCenter.default.post(name: .modelShouldReload, object: nil)
    }
    
    /// Export current base model for federated training
    func exportModelForTraining() throws -> MLModel {
        // Reuse the same lookup logic as loadBaseModel
        var modelURL = Bundle.main.url(
            forResource: modelName,
            withExtension: "mlpackage"
        )
        
        if modelURL == nil {
            modelURL = Bundle.main.url(
                forResource: modelName,
                withExtension: "mlpackage",
                subdirectory: "ml_training"
            )
        }
        
        guard let finalURL = modelURL else {
            throw NSError(
                domain: "ModelError",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Model file not found"]
            )
        }
        
        let mlModel = try MLModel(contentsOf: finalURL)
        print("✅ CoreML model exported for training")
        return mlModel
    }
    
    // MARK: - Notifications
    
    private func setupModelUpdateNotifications() {
        NotificationCenter.default.addObserver(
            forName: .globalModelUpdated,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.loadModel()
        }
        
        NotificationCenter.default.addObserver(
            forName: .modelShouldReload,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.loadModel()
        }
    }
    
    // MARK: - Information
    
    func getModelInfo() -> ModelInfo {
        return ModelInfo(
            name: modelName,
            version: modelVersion,
            isLoaded: currentModel != nil,
            isFederatedUpdated: modelVersion > 0,
            lastUpdateDate: UserDefaults.standard.object(forKey: "last_model_update") as? Date
        )
    }
}

// MARK: - Model Info Structure

struct ModelInfo {
    let name: String
    let version: Int
    let isLoaded: Bool
    let isFederatedUpdated: Bool
    let lastUpdateDate: Date?
    
    var description: String {
        var desc = "Model: \(name)\n"
        desc += "Version: \(version)\n"
        desc += "Status: \(isLoaded ? "Loaded" : "Not Loaded")\n"
        desc += "Federated: \(isFederatedUpdated ? "Yes" : "Base Model")\n"
        
        if let date = lastUpdateDate {
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            formatter.timeStyle = .short
            desc += "Last Update: \(formatter.string(from: date))\n"
        }
        
        return desc
    }
}

// MARK: - Notifications

extension Notification.Name {
    static let modelShouldReload = Notification.Name("modelShouldReload")

}
