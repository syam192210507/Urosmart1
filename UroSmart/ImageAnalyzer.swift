import Foundation
import UIKit
import Vision
import CoreML

// Object detection results for specific urine microscopy objects
struct ObjectDetection: Codable {
    let name: String
    let present: Bool
    let confidence: Double
}

struct AnalysisResult: Codable {
    let yeast: ObjectDetection
    let triplePhosphate: ObjectDetection
    let calciumOxalate: ObjectDetection
    let squamousCells: ObjectDetection
    let uricAcid: ObjectDetection
    
    // Legacy compatibility
    var present: Bool {
        yeast.present || triplePhosphate.present || calciumOxalate.present || squamousCells.present || uricAcid.present
    }
    
    var confidence: Double {
        let detections = [yeast, triplePhosphate, calciumOxalate, squamousCells, uricAcid]
        let presentDetections = detections.filter { $0.present }
        guard !presentDetections.isEmpty else { return 0.0 }
        return presentDetections.map { $0.confidence }.reduce(0, +) / Double(presentDetections.count)
    }
}

final class ImageAnalyzer {
    private let modelManager = FederatedModelManager.shared
    
    init() {
        // Model is managed by FederatedModelManager
        // It handles both base model and federated updates
        NotificationCenter.default.addObserver(
            forName: .modelShouldReload,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.onModelUpdated()
        }
    }
    
    private func onModelUpdated() {
        // Called when federated learning updates the model
        print(" Model updated via federated learning")
    }
    
    func analyze(_ uiImage: UIImage) -> AnalysisResult {
        // Synchronous version - tries Core ML model
        print("🔬 Starting detection analysis...")
        
        // Check if Core ML model is available as fallback
        if let model = modelManager.getCurrentModel() {
            print("📱 Using on-device Core ML model for detection")
            // Preprocess image for better detection
            let preprocessed = preprocessImage(uiImage)
            return analyzeWithCoreML(preprocessed, model: model)
        }
        
        print("⚠️ No Core ML model available")
        // Return empty result if no model available
        return emptyResult()
    }
    
    // Async version for backend detection
    func analyzeAsync(_ uiImage: UIImage) async -> AnalysisResult {
        // Try backend YOLO model first
        if let backendResult = await tryBackendDetectionAsync(uiImage) {
            print("✅ Using backend YOLO model for detection")
            return backendResult
        }
        
        // Fallback to synchronous Core ML
        return analyze(uiImage)
    }
    
    // MARK: - Backend Detection (Async)
    
    private func tryBackendDetectionAsync(_ image: UIImage) async -> AnalysisResult? {
        // Try to use backend YOLO model if backend is reachable
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            print("⚠️ Failed to convert image to JPEG")
            return nil
        }
        
        // Check if we can reach the backend
        guard let statusURL = URL(string: "\(AppConfig.apiBaseURL)/api/detect/status") else {
            print("⚠️ Invalid status URL")
            return nil
        }
        
        do {
            // Check backend availability
            var statusRequest = URLRequest(url: statusURL)
            statusRequest.httpMethod = "GET"
            statusRequest.timeoutInterval = 3.0
            
            let (_, statusResponse) = try await URLSession.shared.data(for: statusRequest)
            
            guard let httpResponse = statusResponse as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("⚠️ Backend not available (status: \((statusResponse as? HTTPURLResponse)?.statusCode ?? -1))")
                return nil
            }
            
            print("✅ Backend is available, performing detection...")
            
            // Backend is available, perform detection
            return await performBackendDetectionAsync(imageData: imageData)
            
        } catch {
            print("⚠️ Backend check failed: \(error.localizedDescription)")
            return nil
        }
    }
    
    private func performBackendDetectionAsync(imageData: Data) async -> AnalysisResult? {
        guard let url = URL(string: "\(AppConfig.apiBaseURL)/api/detect") else {
            print("⚠️ Invalid detect URL")
            return nil
        }
        
        // Get auth token if available (optional since we removed @jwt_required)
        let token = KeychainHelper.shared.get(forKey: KeychainHelper.Key.accessToken)
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 15.0
        
        // Set auth header if token exists (optional)
        if let token = token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        // Create multipart form data
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"image.jpg\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        body.append(imageData)
        body.append("\r\n".data(using: .utf8)!)
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"confidence\"\r\n\r\n".data(using: .utf8)!)
        body.append("0.25\r\n".data(using: .utf8)!)
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        
        request.httpBody = body
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                print("⚠️ Invalid HTTP response")
                return nil
            }
            
            guard httpResponse.statusCode == 200 else {
                print("⚠️ Detection failed with status: \(httpResponse.statusCode)")
                if let errorString = String(data: data, encoding: .utf8) {
                    print("   Error: \(errorString)")
                }
                return nil
            }
            
            // Parse response
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                print("⚠️ Failed to parse JSON response")
                return nil
            }
            
            print("📦 Response JSON: \(json.keys)")
            
            guard let detectionResults = json["detection_results"] as? [String: Any],
                  let results = detectionResults["results"] as? [String: [String: Any]] else {
                print("⚠️ Invalid response structure")
                print("   Available keys: \(json.keys)")
                if let msg = json["message"] as? String {
                    print("   Message: \(msg)")
                }
                return nil
            }
            
            let result = parseBackendResults(results)
            print("✅ Backend detection successful")
            print("   Detected: yeast=\(result.yeast.present), triple_phosphate=\(result.triplePhosphate.present), etc.")
            return result
            
        } catch {
            print("⚠️ Backend detection error: \(error.localizedDescription)")
            return nil
        }
    }
    
    private func parseBackendResults(_ results: [String: [String: Any]]) -> AnalysisResult {
        func parseDetection(_ key: String, _ name: String) -> ObjectDetection {
            guard let data = results[key],
                  let present = data["present"] as? Bool,
                  let confidence = data["confidence"] as? Double else {
                return ObjectDetection(name: name, present: false, confidence: 0.0)
            }
            return ObjectDetection(name: name, present: present, confidence: confidence)
        }
        
        return AnalysisResult(
            yeast: parseDetection("yeast", "Yeast"),
            triplePhosphate: parseDetection("triple_phosphate", "Triple Phosphate"),
            calciumOxalate: parseDetection("calcium_oxalate", "Calcium Oxalate"),
            squamousCells: parseDetection("squamous_cells", "Squamous Cells"),
            uricAcid: parseDetection("uric_acid", "Uric Acid")
        )
    }
    
    // MARK: - Image Preprocessing
    private func preprocessImage(_ image: UIImage) -> UIImage {
        // Ensure image has valid CGImage
        guard image.cgImage != nil else { return image }
        
        // Check if image needs rotation based on orientation
        if image.imageOrientation != .up {
            UIGraphicsBeginImageContextWithOptions(image.size, false, image.scale)
            image.draw(in: CGRect(origin: .zero, size: image.size))
            let normalizedImage = UIGraphicsGetImageFromCurrentImageContext()
            UIGraphicsEndImageContext()
            
            if let normalized = normalizedImage {
                return normalized
            }
        }
        
        return image
    }
    
    // MARK: - Core ML Analysis
    private func analyzeWithCoreML(_ image: UIImage, model: VNCoreMLModel) -> AnalysisResult {
        guard let cgImage = image.cgImage else {
            return emptyResult()
        }
        
        var detectionResults: [String: (present: Bool, confidence: Double)] = [
            "yeast": (false, 0.0),
            "triple_phosphate": (false, 0.0),
            "calcium_oxalate": (false, 0.0),
            "squamous_cells": (false, 0.0),
            "uric_acid": (false, 0.0)
        ]
        
        // Create the Core ML request
        let request = VNCoreMLRequest(model: model) { request, error in
            if let error = error {
                print("Vision error: \(error.localizedDescription)")
                return
            }
            
            guard let results = request.results as? [VNRecognizedObjectObservation] else {
                return
            }
            
            for observation in results {
                guard let topLabel = observation.labels.first else { continue }
                
                // Confidence threshold for detection
                guard topLabel.confidence > 0.15 else {
                    continue
                }
                
                let identifier = topLabel.identifier.lowercased()
                let confidence = Double(topLabel.confidence)
                
                // Map model labels to our object types - mark as present if detected
                if identifier.contains("yeast") {
                    let current = detectionResults["yeast"]!
                    detectionResults["yeast"] = (true, max(current.confidence, confidence))
                } 
                
                if identifier.contains("triple") || identifier.contains("phosphate") {
                    let current = detectionResults["triple_phosphate"]!
                    detectionResults["triple_phosphate"] = (true, max(current.confidence, confidence))
                } 
                
                if identifier.contains("calcium") || identifier.contains("oxalate") {
                    let current = detectionResults["calcium_oxalate"]!
                    detectionResults["calcium_oxalate"] = (true, max(current.confidence, confidence))
                } 
                
                if identifier.contains("squamous") || identifier.contains("cell") {
                    let current = detectionResults["squamous_cells"]!
                    detectionResults["squamous_cells"] = (true, max(current.confidence, confidence))
                }
                
                if identifier.contains("uric") || identifier.contains("acid") {
                    let current = detectionResults["uric_acid"]!
                    detectionResults["uric_acid"] = (true, max(current.confidence, confidence))
                }
            }
        }
        
        // Use centerCrop to preserve aspect ratio and focus on center
        // This is better for medical images than scaleFill which distorts
        request.imageCropAndScaleOption = .centerCrop
        
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try handler.perform([request])
        } catch {
            print(" Vision request failed: \(error.localizedDescription)")
        }
        
        return buildResult(from: detectionResults)
    }
    
    // MARK: - Helper Methods
    private func buildResult(from results: [String: (present: Bool, confidence: Double)]) -> AnalysisResult {
        func makeDetection(key: String, name: String) -> ObjectDetection {
            let result = results[key]!
            return ObjectDetection(name: name, present: result.present, confidence: result.confidence)
        }
        
        return AnalysisResult(
            yeast: makeDetection(key: "yeast", name: "Yeast"),
            triplePhosphate: makeDetection(key: "triple_phosphate", name: "Triple Phosphate"),
            calciumOxalate: makeDetection(key: "calcium_oxalate", name: "Calcium Oxalate"),
            squamousCells: makeDetection(key: "squamous_cells", name: "Squamous Cells"),
            uricAcid: makeDetection(key: "uric_acid", name: "Uric Acid")
        )
    }
    
    private func emptyResult() -> AnalysisResult {
        return AnalysisResult(
            yeast: ObjectDetection(name: "Yeast", present: false, confidence: 0.0),
            triplePhosphate: ObjectDetection(name: "Triple Phosphate", present: false, confidence: 0.0),
            calciumOxalate: ObjectDetection(name: "Calcium Oxalate", present: false, confidence: 0.0),
            squamousCells: ObjectDetection(name: "Squamous Cells", present: false, confidence: 0.0),
            uricAcid: ObjectDetection(name: "Uric Acid", present: false, confidence: 0.0)
        )
    }
    
}
