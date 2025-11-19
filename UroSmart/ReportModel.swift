import Foundation
import UIKit

struct StoredReport: Identifiable, Codable {
    let id: String
    let caseNumber: String
    let date: Date
    let analysis: AnalysisResult
    let pdfFileName: String
    // Optionally store thumbnails for quick UI, but not required here
}

extension StoredReport {
    var pdfURL: URL {
        ReportStore.shared.reportsDirectory.appendingPathComponent(pdfFileName)
    }
}
