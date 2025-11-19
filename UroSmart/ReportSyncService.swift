import Foundation
import UIKit

/// Bidirectional sync service for medical reports
class ReportSyncService: ObservableObject {
    static let shared = ReportSyncService()
    
    @Published private(set) var isSyncing = false
    @Published private(set) var lastSyncDate: Date?
    @Published private(set) var pendingUploads = 0
    
    private let connectivity = ConnectivityMonitor.shared
    private let reportStore = ReportStore.shared
    private let keychain = KeychainHelper.shared
    
    private var syncTimer: Timer?
    private let outboxFileName = "reports_outbox.json"
    
    private init() {
        loadOutbox()
        setupConnectivityObserver()
        startPeriodicSync()
    }
    
    // MARK: - Public API
    
    /// Add report to sync queue (called after local save)
    func queueReportForUpload(_ report: StoredReport) {
        var outbox = loadOutboxReports()
        outbox.append(report)
        saveOutbox(outbox)
        
        pendingUploads = outbox.count
        
        // Try immediate sync if online
        if connectivity.isOnline {
            Task {
                await syncReports()
            }
        }
    }
    
    /// Manually trigger sync
    func syncNow() async {
        await syncReports()
    }
    
    // MARK: - Sync Logic
    
    private func syncReports() async {
        guard connectivity.isOnline else {
            print(" Offline - skipping sync")
            return
        }
        
        guard !isSyncing else {
            print("Sync already in progress")
            return
        }
        
        await MainActor.run {
            isSyncing = true
        }
        
        print(" Starting report sync...")
        
        // 1. Upload pending reports
        await uploadPendingReports()
        
        // 2. Download remote reports
        await downloadRemoteReports()
        
        await MainActor.run {
            isSyncing = false
            lastSyncDate = Date()
        }
        
        print(" Report sync complete")
    }
    
    private func uploadPendingReports() async {
        let outbox = loadOutboxReports()
        
        guard !outbox.isEmpty else {
            print(" No pending reports to upload")
            return
        }
        
        print("Uploading \(outbox.count) pending reports...")
        
        var successfulUploads: [String] = []
        
        for report in outbox {
            do {
                try await uploadReport(report)
                successfulUploads.append(report.id)
                print(" Uploaded report: \(report.caseNumber)")
            } catch {
                print(" Failed to upload report \(report.caseNumber): \(error)")
            }
        }
        
        // Remove successfully uploaded reports from outbox
        if !successfulUploads.isEmpty {
            var remainingReports = outbox.filter { !successfulUploads.contains($0.id) }
            saveOutbox(remainingReports)
            
            await MainActor.run {
                pendingUploads = remainingReports.count
            }
        }
    }
    
    private func uploadReport(_ report: StoredReport) async throws {
        guard let url = URL(string: AppConfig.reportsURL) else {
            throw SyncError.invalidURL
        }
        
        guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
            throw SyncError.notAuthenticated
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = AppConfig.requestTimeout
        
        let body: [String: Any] = [
            "case_number": report.caseNumber,
            "report_date": ISO8601DateFormatter().string(from: report.date),
            "results": [
                "yeast": [
                    "present": report.analysis.yeast.present,
                    "confidence": report.analysis.yeast.confidence
                ],
                "triple_phosphate": [
                    "present": report.analysis.triplePhosphate.present,
                    "confidence": report.analysis.triplePhosphate.confidence
                ],
                "calcium_oxalate": [
                    "present": report.analysis.calciumOxalate.present,
                    "confidence": report.analysis.calciumOxalate.confidence
                ],
                "squamous_cells": [
                    "present": report.analysis.squamousCells.present,
                    "confidence": report.analysis.squamousCells.confidence
                ],
                "uric_acid": [
                    "present": report.analysis.uricAcid.present,
                    "confidence": report.analysis.uricAcid.confidence
                ]
            ]
        ]
        
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        
        let (_, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw SyncError.uploadFailed
        }
    }
    
    private func downloadRemoteReports() async {
        do {
            guard let url = URL(string: AppConfig.reportsURL) else {
                throw SyncError.invalidURL
            }
            
            guard let token = keychain.get(forKey: KeychainHelper.Key.accessToken) else {
                print(" No auth token - skipping remote report download")
                return
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            request.timeoutInterval = AppConfig.requestTimeout
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse,
                  httpResponse.statusCode == 200 else {
                print("Failed to fetch remote reports")
                return
            }
            
            // Parse and merge with local store
            // For now, we keep local as source of truth
            // In production, implement proper conflict resolution
            
            print(" Remote reports fetched (merge not yet implemented)")
            
        } catch {
            print(" Failed to download remote reports: \(error)")
        }
    }
    
    // MARK: - Outbox Management
    
    private func loadOutboxReports() -> [StoredReport] {
        let path = getOutboxPath()
        
        guard FileManager.default.fileExists(atPath: path.path),
              let data = try? Data(contentsOf: path),
              let reports = try? JSONDecoder().decode([StoredReport].self, from: data) else {
            return []
        }
        
        return reports
    }
    
    private func saveOutbox(_ reports: [StoredReport]) {
        let path = getOutboxPath()
        
        do {
            let data = try JSONEncoder().encode(reports)
            try data.write(to: path)
        } catch {
            print(" Failed to save outbox: \(error)")
        }
    }
    
    private func loadOutbox() {
        let reports = loadOutboxReports()
        pendingUploads = reports.count
        
        if reports.count > 0 {
            print(" Loaded \(reports.count) pending reports from outbox")
        }
    }
    
    private func getOutboxPath() -> URL {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return documentsPath.appendingPathComponent(outboxFileName)
    }
    
    // MARK: - Connectivity Observer
    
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
            
            // Auto-sync when coming online
            print(" Network available - triggering sync")
            Task {
                await self?.syncReports()
            }
        }
    }
    
    // MARK: - Periodic Sync
    
    private func startPeriodicSync() {
        syncTimer = Timer.scheduledTimer(
            withTimeInterval: AppConfig.reportSyncInterval,
            repeats: true
        ) { [weak self] _ in
            guard self?.connectivity.isOnline == true else { return }
            
            Task {
                await self?.syncReports()
            }
        }
    }
    
    deinit {
        syncTimer?.invalidate()
    }
}

// MARK: - Errors

enum SyncError: LocalizedError {
    case invalidURL
    case notAuthenticated
    case uploadFailed
    case downloadFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid server URL"
        case .notAuthenticated:
            return "Not authenticated"
        case .uploadFailed:
            return "Failed to upload report"
        case .downloadFailed:
            return "Failed to download reports"
        }
    }
}
