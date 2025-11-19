import SwiftUI

/// View for users to correct detection labels and contribute to federated learning
struct LabelCorrectionView: View {
    let image: UIImage
    let detectionResult: AnalysisResult
    let onSave: (GroundTruthLabels) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var yeastPresent: Bool
    @State private var triplePhosphatePresent: Bool
    @State private var calciumOxalatePresent: Bool
    @State private var squamousCellsPresent: Bool
    @State private var uricAcidPresent: Bool
    
    @State private var showSaveConfirmation = false
    
    init(image: UIImage, detectionResult: AnalysisResult, onSave: @escaping (GroundTruthLabels) -> Void) {
        self.image = image
        self.detectionResult = detectionResult
        self.onSave = onSave
        
        // Initialize with current detection results
        _yeastPresent = State(initialValue: detectionResult.yeast.present)
        _triplePhosphatePresent = State(initialValue: detectionResult.triplePhosphate.present)
        _calciumOxalatePresent = State(initialValue: detectionResult.calciumOxalate.present)
        _squamousCellsPresent = State(initialValue: detectionResult.squamousCells.present)
        _uricAcidPresent = State(initialValue: detectionResult.uricAcid.present)
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // Image Preview
                    imagePreview
                    
                    // Instructions
                    instructionsSection
                    
                    // Correction Form
                    correctionForm
                    
                    // Save Button
                    saveButton
                }
                .padding()
            }
            .navigationTitle("Correct Labels")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .alert("Saved!", isPresented: $showSaveConfirmation) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("Your corrections have been saved and will help improve the model.")
            }
        }
    }
    
    private var imagePreview: some View {
        Image(uiImage: image)
            .resizable()
            .scaledToFit()
            .frame(maxHeight: 200)
            .cornerRadius(12)
            .shadow(radius: 4)
    }
    
    private var instructionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "info.circle.fill")
                    .foregroundColor(.blue)
                Text("Help Improve Detection")
                    .font(.headline)
            }
            
            Text("Review the AI's predictions and correct any mistakes. Your input helps train the model for everyone.")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(12)
    }
    
    private var correctionForm: some View {
        VStack(spacing: 20) {
            // Yeast
            objectCorrectionRow(
                name: "Yeast",
                icon: "circle.fill",
                isPresent: $yeastPresent,
                aiDetected: detectionResult.yeast.present
            )
            
            Divider()
            
            // Triple Phosphate
            objectCorrectionRow(
                name: "Triple Phosphate",
                icon: "triangle.fill",
                isPresent: $triplePhosphatePresent,
                aiDetected: detectionResult.triplePhosphate.present
            )
            
            Divider()
            
            // Calcium Oxalate
            objectCorrectionRow(
                name: "Calcium Oxalate",
                icon: "diamond.fill",
                isPresent: $calciumOxalatePresent,
                aiDetected: detectionResult.calciumOxalate.present
            )
            
            Divider()
            
            // Squamous Cells
            objectCorrectionRow(
                name: "Squamous Cells",
                icon: "square.fill",
                isPresent: $squamousCellsPresent,
                aiDetected: detectionResult.squamousCells.present
            )
            
            Divider()
            
            // Uric Acid
            objectCorrectionRow(
                name: "Uric Acid",
                icon: "hexagon.fill",
                isPresent: $uricAcidPresent,
                aiDetected: detectionResult.uricAcid.present
            )
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func objectCorrectionRow(
        name: String,
        icon: String,
        isPresent: Binding<Bool>,
        aiDetected: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.blue)
                Text(name)
                    .font(.headline)
                
                Spacer()
                
                // AI Prediction Badge
                if aiDetected {
                    Text("AI: Present")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.blue.opacity(0.2))
                        .cornerRadius(8)
                } else {
                    Text("AI: Absent")
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.2))
                        .cornerRadius(8)
                }
            }
            
            // Present/Absent Toggle
            Toggle("Present in sample", isOn: isPresent)
                .tint(.blue)
        }
    }
    
    private var saveButton: some View {
        Button(action: saveCorrections) {
            HStack {
                Image(systemName: "checkmark.circle.fill")
                Text("Save Corrections")
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(Color.green)
            .foregroundColor(.white)
            .cornerRadius(12)
        }
    }
    
    private func saveCorrections() {
        let labels = GroundTruthLabels(
            yeast: yeastPresent,
            triplePhosphate: triplePhosphatePresent,
            calciumOxalate: calciumOxalatePresent,
            squamousCells: squamousCellsPresent,
            uricAcid: uricAcidPresent
        )
        
        onSave(labels)
        showSaveConfirmation = true
    }
}

#Preview {
    LabelCorrectionView(
        image: UIImage(systemName: "photo")!,
        detectionResult: AnalysisResult(
            yeast: ObjectDetection(name: "Yeast", present: true, confidence: 0.85),
            triplePhosphate: ObjectDetection(name: "Triple Phosphate", present: false, confidence: 0.0),
            calciumOxalate: ObjectDetection(name: "Calcium Oxalate", present: true, confidence: 0.72),
            squamousCells: ObjectDetection(name: "Squamous Cells", present: false, confidence: 0.0),
            uricAcid: ObjectDetection(name: "Uric Acid", present: false, confidence: 0.0)
        ),
        onSave: { _ in }
    )
}
