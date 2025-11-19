import Foundation
import UIKit

final class PDFReportGenerator {
    func generate(caseNumber: String,
                  date: Date,
                  images: [UIImage],
                  analysis: AnalysisResult,
                  saveURL: URL) throws {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 595, height: 842)) // A4 @72dpi
        let data = renderer.pdfData { ctx in
            ctx.beginPage()

            let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
            let margin: CGFloat = 24
            let title = "Urine Microscopy Report"

            // Title
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 22)
            ]
            let titleSize = (title as NSString).size(withAttributes: titleAttrs)
            (title as NSString).draw(at: CGPoint(x: margin, y: margin), withAttributes: titleAttrs)

            // Meta
            let formatter = DateFormatter()
            formatter.dateStyle = .medium
            let meta = "Case: \(caseNumber)\nDate: \(formatter.string(from: date))"
            let metaAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 14)
            ]
            (meta as NSString).draw(in: CGRect(x: margin, y: margin + titleSize.height + 8, width: pageRect.width - margin*2, height: 60), withAttributes: metaAttrs)

            // Analysis Summary - Detailed per-object results
            let summaryY = margin + titleSize.height + 72
            let summaryTitle = "Analysis Results:"
            (summaryTitle as NSString).draw(at: CGPoint(x: margin, y: summaryY), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 16)
            ])
            
            let detections = [
                ("Yeast", analysis.yeast),
                ("Triple Phosphate", analysis.triplePhosphate),
                ("Calcium Oxalate", analysis.calciumOxalate),
                ("Squamous Cells", analysis.squamousCells),
                ("Uric Acid", analysis.uricAcid)
            ]
            
            var yOffset = summaryY + 24
            for (name, detection) in detections {
                let status = detection.present ? "Present" : "Absent"
                let statusColor = detection.present ? UIColor.systemRed : UIColor.systemGreen
                let line = "• \(name): \(status)"
                
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 13),
                    .foregroundColor: statusColor
                ]
                (line as NSString).draw(at: CGPoint(x: margin + 8, y: yOffset), withAttributes: attrs)
                yOffset += 22
            }
            
            // Overall summary
            let overallY = yOffset + 10
            let overall = analysis.present ? "Overall: Objects Detected" : "Overall: No Objects Detected"
            let overallColor = analysis.present ? UIColor.systemRed : UIColor.systemGreen
            (overall as NSString).draw(at: CGPoint(x: margin, y: overallY), withAttributes: [
                .font: UIFont.boldSystemFont(ofSize: 12),
                .foregroundColor: overallColor
            ])

            // Images grid (up to 2)
            let imageY = margin + titleSize.height + 220
            let imageWidth = (pageRect.width - margin*3) / 2
            let imageHeight = imageWidth
            for (index, img) in images.prefix(2).enumerated() {
                let x = margin + CGFloat(index) * (imageWidth + margin)
                let rect = CGRect(x: x, y: imageY, width: imageWidth, height: imageHeight)
                img.draw(in: rect)
            }

            // Footer
            let foot = "Generated offline on-device"
            let footSize = (foot as NSString).size(withAttributes: [.font: UIFont.systemFont(ofSize: 10)])
            (foot as NSString).draw(at: CGPoint(x: pageRect.width - margin - footSize.width, y: pageRect.height - margin - footSize.height), withAttributes: [.font: UIFont.systemFont(ofSize: 10)])
        }
        try data.write(to: saveURL)
    }
}
