import SwiftUI

struct ScanSubmissionView: View {
    @State private var caseNumber: String = ""
    @State private var firstImage: UIImage?
    @State private var secondImage: UIImage?
    @State private var showingImagePicker = false
    @State private var activeImagePicker: ImagePickerType?
    @Binding var isPresented: Bool
    @State private var isProcessing: Bool = false
    @State private var alertMessage: String?
    @State private var showReportPreview: Bool = false
    @State private var generatedReport: StoredReport?
    
    enum ImagePickerType {
        case first, second
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Gradient background
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.25, green: 0.45, blue: 1.0),
                        Color(red: 0.0, green: 0.75, blue: 0.6)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Button(action: {
                            isPresented = false
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 16))
                                Text("Back to Dashboard")
                                    .font(.system(size: 14))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(20)
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    
                    // Main content card
                    VStack(spacing: 0) {
                        // Header section
                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "doc.text")
                                    .font(.system(size: 20))
                                    .foregroundColor(.black)
                                
                                Text("New Scan Submission")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.black)
                                
                                Spacer()
                            }
                            
                            Text("Upload two medical scans for analysis. Ensure images are clear and properly oriented.")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.leading)
                            
                            // Case Number field
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text("Case No.")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.black)
                                    
                                    Text("*")
                                        .foregroundColor(.red)
                                        .font(.system(size: 14))
                                }
                                
                                TextField("Input case no. for easy identification", text: $caseNumber)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 12)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                    .font(.system(size: 14))
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 24)
                        .padding(.bottom, 20)
                        
                        // Images section
                        VStack(spacing: 20) {
                            // First Medical Image
                            VStack(alignment: .leading, spacing: 8) {
                                Text("First Medical Image")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                
                                Button(action: {
                                    activeImagePicker = .first
                                    showingImagePicker = true
                                }) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.gray.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [8]))
                                            .frame(height: 120)
                                            .background(Color(.systemGray6))
                                            .cornerRadius(12)
                                        
                                        if let firstImage = firstImage {
                                            Image(uiImage: firstImage)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(height: 120)
                                                .clipped()
                                                .cornerRadius(12)
                                        } else {
                                            VStack(spacing: 8) {
                                                Image(systemName: "photo")
                                                    .font(.system(size: 30))
                                                    .foregroundColor(.gray)
                                                
                                                VStack(spacing: 2) {
                                                    Text("Drop image here or click to browse")
                                                        .font(.system(size: 12))
                                                        .foregroundColor(.gray)
                                                    
                                                    Text("PNG, JPG, GIF up to 5MB")
                                                        .font(.system(size: 10))
                                                        .foregroundColor(.gray.opacity(0.7))
                                                }
                                            }
                                        }
                                    }
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                            
                            // Second Medical Image
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Second Medical Image")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                
                                Button(action: {
                                    activeImagePicker = .second
                                    showingImagePicker = true
                                }) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.gray.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [8]))
                                            .frame(height: 120)
                                            .background(Color(.systemGray6))
                                            .cornerRadius(12)
                                        
                                        if let secondImage = secondImage {
                                            Image(uiImage: secondImage)
                                                .resizable()
                                                .aspectRatio(contentMode: .fill)
                                                .frame(height: 120)
                                                .clipped()
                                                .cornerRadius(12)
                                        } else {
                                            VStack(spacing: 8) {
                                                Image(systemName: "photo")
                                                    .font(.system(size: 30))
                                                    .foregroundColor(.gray)
                                                
                                                VStack(spacing: 2) {
                                                    Text("Drop image here or click to browse")
                                                        .font(.system(size: 12))
                                                        .foregroundColor(.gray)
                                                    
                                                    Text("PNG, JPG, GIF up to 5MB")
                                                        .font(.system(size: 10))
                                                        .foregroundColor(.gray.opacity(0.7))
                                                }
                                            }
                                        }
                                    }
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 30)
                        
                        // Buttons
                        HStack(spacing: 12) {
                            Button(action: {
                                submitScan()
                            }) {
                                Text("Submit Scan")
                                    .font(.system(size: 16, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(isProcessing ? Color.gray : Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                            }
                            .disabled(isProcessing)
                            
                            Button(action: {
                                isPresented = false
                            }) {
                                Text("Cancel")
                                    .font(.system(size: 16, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.clear)
                                    .foregroundColor(.gray)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                                    )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                    .background(Color.white)
                    .cornerRadius(20)
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                    
                    Spacer()
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showingImagePicker) {
            ImagePicker(selectedImage: activeImagePicker == .first ? $firstImage : $secondImage)
        }
        .overlay(
            Group {
                if isProcessing {
                    ZStack {
                        Color.black.opacity(0.2).ignoresSafeArea()
                        ProgressView("Analyzing...")
                            .padding(16)
                            .background(Color.white)
                            .cornerRadius(12)
                    }
                }
            }
        )
        .alert(item: Binding(get: {
            alertMessage.map { AlertItem(message: $0) }
        }, set: { newValue in
            alertMessage = newValue?.message
        })) { item in
            Alert(title: Text("Submission"), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
        .fullScreenCover(isPresented: $showReportPreview) {
            if let report = generatedReport {
                ReportPreviewView(report: report, isPresented: $showReportPreview)
            }
        }
    }
}

private struct AlertItem: Identifiable {
    let id = UUID()
    let message: String
}

// MARK: - Processing
extension ScanSubmissionView {
    private func submitScan() {
        guard !caseNumber.trimmingCharacters(in: .whitespaces).isEmpty else {
            alertMessage = "Please enter a Case No."
            return
        }
        guard let img1 = firstImage ?? secondImage else {
            alertMessage = "Please select at least one image."
            return
        }

        isProcessing = true

        // Use async/await for detection
        Task {
            do {
                // Try backend YOLO detection first, fallback to Core ML
                var analysis: AnalysisResult
                
                print("🔬 Starting detection...")
                let analyzer = ImageAnalyzer()
                
                // Try async backend detection first
                analysis = await analyzer.analyzeAsync(img1)

                // Prepare save URL for PDF
                let reportId = UUID().uuidString
                let pdfName = "\(reportId).pdf"
                let saveURL = ReportStore.shared.reportsDirectory.appendingPathComponent(pdfName)

                let generator = PDFReportGenerator()
                var imgs: [UIImage] = []
                if let i1 = firstImage { imgs.append(i1) }
                if let i2 = secondImage { imgs.append(i2) }
                
                try generator.generate(
                    caseNumber: caseNumber,
                    date: Date(),
                    images: imgs,
                    analysis: analysis,
                    saveURL: saveURL
                )

                let stored = StoredReport(
                    id: reportId,
                    caseNumber: caseNumber,
                    date: Date(),
                    analysis: analysis,
                    pdfFileName: pdfName
                )
                
                await MainActor.run {
                    // Add to local store
                    ReportStore.shared.add(report: stored)
                    
                    // Queue for sync when online
                    ReportSyncService.shared.queueReportForUpload(stored)
                    
                    isProcessing = false
                    
                    // Show report preview instead of alert
                    generatedReport = stored
                    showReportPreview = true
                }
                
            } catch {
                await MainActor.run {
                    isProcessing = false
                    alertMessage = "Failed to generate report: \(error.localizedDescription)"
                }
            }
        }
    }
}

// Image Picker for photo selection
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.presentationMode) var presentationMode
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.presentationMode.wrappedValue.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.presentationMode.wrappedValue.dismiss()
        }
    }
}

struct ScanSubmissionView_Previews: PreviewProvider {
    static var previews: some View {
        ScanSubmissionView(isPresented: .constant(true))
    }
}
