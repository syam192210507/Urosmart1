import SwiftUI
import PDFKit

struct ReportPreviewView: View {
    let report: StoredReport
    @Binding var isPresented: Bool
    @State private var showShareSheet = false
    @State private var pdfURL: URL?
    @State private var isDownloading = false
    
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
                                Image(systemName: "xmark")
                                    .font(.system(size: 16))
                                Text("Close")
                                    .font(.system(size: 14))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(20)
                        }
                        
                        Spacer()
                        
                        Text("Report Generated")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        // Placeholder for symmetry
                        Color.clear
                            .frame(width: 80)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 16)
                    
                    // Main content card
                    VStack(spacing: 0) {
                        ScrollView {
                            VStack(spacing: 20) {
                                // Success icon
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.green)
                                    .padding(.top, 20)
                                
                                Text("Report Successfully Generated!")
                                    .font(.system(size: 20, weight: .bold))
                                    .foregroundColor(.black)
                                
                                // Report details card
                                VStack(alignment: .leading, spacing: 16) {
                                    HStack {
                                        Image(systemName: "doc.text.fill")
                                            .foregroundColor(.blue)
                                        Text("Report Details")
                                            .font(.system(size: 16, weight: .semibold))
                                        Spacer()
                                    }
                                    
                                    Divider()
                                    
                                    // Case number
                                    HStack {
                                        Text("Case No:")
                                            .font(.system(size: 14))
                                            .foregroundColor(.gray)
                                        Spacer()
                                        Text(report.caseNumber)
                                            .font(.system(size: 14, weight: .medium))
                                    }
                                    
                                    // Date
                                    HStack {
                                        Text("Date:")
                                            .font(.system(size: 14))
                                            .foregroundColor(.gray)
                                        Spacer()
                                        Text(report.date, style: .date)
                                            .font(.system(size: 14, weight: .medium))
                                    }
                                    
                                    // Detection status
                                    HStack {
                                        Text("Status:")
                                            .font(.system(size: 14))
                                            .foregroundColor(.gray)
                                        Spacer()
                                        Text(report.analysis.present ? "Objects Detected" : "No Objects Detected")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(report.analysis.present ? .red : .green)
                                    }
                                }
                                .padding(16)
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                                
                                // Detection results
                                VStack(alignment: .leading, spacing: 16) {
                                    HStack {
                                        Image(systemName: "chart.bar.fill")
                                            .foregroundColor(.purple)
                                        Text("Detection Results")
                                            .font(.system(size: 16, weight: .semibold))
                                        Spacer()
                                    }
                                    
                                    Divider()
                                    
                                    DetectionRow(
                                        name: "Yeast",
                                        detection: report.analysis.yeast,
                                        icon: "circle.fill",
                                        color: .orange
                                    )
                                    
                                    DetectionRow(
                                        name: "Triple Phosphate",
                                        detection: report.analysis.triplePhosphate,
                                        icon: "triangle.fill",
                                        color: .blue
                                    )
                                    
                                    DetectionRow(
                                        name: "Calcium Oxalate",
                                        detection: report.analysis.calciumOxalate,
                                        icon: "diamond.fill",
                                        color: .red
                                    )
                                    
                                    DetectionRow(
                                        name: "Squamous Cells",
                                        detection: report.analysis.squamousCells,
                                        icon: "square.fill",
                                        color: .green
                                    )
                                    
                                    DetectionRow(
                                        name: "Uric Acid",
                                        detection: report.analysis.uricAcid,
                                        icon: "hexagon.fill",
                                        color: .purple
                                    )
                                }
                                .padding(16)
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                                
                                // Action buttons
                                VStack(spacing: 12) {
                                    // Download button
                                    Button(action: {
                                        downloadReport()
                                    }) {
                                        HStack {
                                            Image(systemName: "arrow.down.circle.fill")
                                                .font(.system(size: 20))
                                            Text("Download PDF Report")
                                                .font(.system(size: 16, weight: .semibold))
                                        }
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                        .background(
                                            LinearGradient(
                                                gradient: Gradient(colors: [
                                                    Color(red: 0.25, green: 0.45, blue: 1.0),
                                                    Color(red: 0.0, green: 0.75, blue: 0.6)
                                                ]),
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .cornerRadius(12)
                                    }
                                    .disabled(isDownloading)
                                    
                                    // Share button
                                    Button(action: {
                                        shareReport()
                                    }) {
                                        HStack {
                                            Image(systemName: "square.and.arrow.up")
                                                .font(.system(size: 18))
                                            Text("Share Report")
                                                .font(.system(size: 16, weight: .medium))
                                        }
                                        .foregroundColor(.blue)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 16)
                                        .background(Color.white)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(Color.blue, lineWidth: 2)
                                        )
                                        .cornerRadius(12)
                                    }
                                    
                                    // View all reports button
                                    Button(action: {
                                        isPresented = false
                                    }) {
                                        Text("View All Reports")
                                            .font(.system(size: 14))
                                            .foregroundColor(.gray)
                                            .underline()
                                    }
                                }
                                .padding(.bottom, 20)
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(24, corners: [.topLeft, .topRight])
                }
            }
            // Loading overlay for download
            if isDownloading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView("Preparing PDF...")
                    .padding(24)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(radius: 10)
            }
        }
        .sheet(isPresented: $showShareSheet) {
            if let url = pdfURL {
                ShareSheet(activityItems: [url])
            }
        }
    }
    
    private func downloadReport() {
        let pdfPath = ReportStore.shared.reportsDirectory.appendingPathComponent(report.pdfFileName)
        
        guard FileManager.default.fileExists(atPath: pdfPath.path) else {
            print("❌ PDF file not found at: \(pdfPath)")
            return
        }
        
        isDownloading = true
        
        // Perform file operations off the main thread to avoid UI lag
        DispatchQueue.global(qos: .userInitiated).async {
            // Save to Files app / Downloads
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let destinationPath = documentsPath.appendingPathComponent("UroSmart_\(report.caseNumber)_\(report.id).pdf")
            
            do {
                // Remove existing file if present
                if FileManager.default.fileExists(atPath: destinationPath.path) {
                    try FileManager.default.removeItem(at: destinationPath)
                }
                
                // Copy to documents directory
                try FileManager.default.copyItem(at: pdfPath, to: destinationPath)
                
                DispatchQueue.main.async {
                    print("✅ PDF saved to: \(destinationPath)")
                    pdfURL = destinationPath
                    showShareSheet = true
                    isDownloading = false
                }
            } catch {
                DispatchQueue.main.async {
                    print("❌ Error saving PDF: \(error)")
                    isDownloading = false
                }
            }
        }
    }
    
    private func shareReport() {
        let pdfPath = ReportStore.shared.reportsDirectory.appendingPathComponent(report.pdfFileName)
        
        guard FileManager.default.fileExists(atPath: pdfPath.path) else {
            print("❌ PDF file not found")
            return
        }
        
        pdfURL = pdfPath
        showShareSheet = true
    }
}

// Detection row component
struct DetectionRow: View {
    let name: String
    let detection: ObjectDetection
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.system(size: 14, weight: .medium))
                
                Text(detection.present ? "Detected" : "Not detected")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Status badge
            Text(detection.present ? "Present" : "Absent")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(detection.present ? Color.red : Color.green)
                .cornerRadius(12)
        }
    }
}

// Corner radius extension
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}

struct ReportPreviewView_Previews: PreviewProvider {
    static var previews: some View {
        ReportPreviewView(
            report: StoredReport(
                id: "preview",
                caseNumber: "TEST-001",
                date: Date(),
                analysis: AnalysisResult(
                    yeast: ObjectDetection(name: "Yeast", present: true, confidence: 0.85),
                    triplePhosphate: ObjectDetection(name: "Triple Phosphate", present: false, confidence: 0.0),
                    calciumOxalate: ObjectDetection(name: "Calcium Oxalate", present: true, confidence: 0.72),
                    squamousCells: ObjectDetection(name: "Squamous Cells", present: true, confidence: 0.68),
                    uricAcid: ObjectDetection(name: "Uric Acid", present: false, confidence: 0.0)
                ),
                pdfFileName: "test.pdf"
            ),
            isPresented: .constant(true)
        )
    }
}
