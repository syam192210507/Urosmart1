import Foundation
import Network

/// Monitors network connectivity and publishes online/offline status
class ConnectivityMonitor: ObservableObject {
    static let shared = ConnectivityMonitor()
    
    @Published private(set) var isOnline: Bool = false
    @Published private(set) var connectionType: ConnectionType = .none
    
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "com.urosmart.connectivity")
    
    enum ConnectionType {
        case wifi
        case cellular
        case ethernet
        case none
    }
    
    private init() {
        startMonitoring()
    }
    
    private func startMonitoring() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isOnline = path.status == .satisfied
                
                if path.usesInterfaceType(.wifi) {
                    self?.connectionType = .wifi
                } else if path.usesInterfaceType(.cellular) {
                    self?.connectionType = .cellular
                } else if path.usesInterfaceType(.wiredEthernet) {
                    self?.connectionType = .ethernet
                } else {
                    self?.connectionType = .none
                }
                
                // Post notification for services to react
                NotificationCenter.default.post(
                    name: .connectivityChanged,
                    object: nil,
                    userInfo: ["isOnline": self?.isOnline ?? false]
                )
                
                print("📡 Connectivity: \(self?.isOnline == true ? "Online" : "Offline") (\(self?.connectionType.description ?? ""))")
            }
        }
        
        monitor.start(queue: queue)
    }
    
    deinit {
        monitor.cancel()
    }
}

extension ConnectivityMonitor.ConnectionType: CustomStringConvertible {
    var description: String {
        switch self {
        case .wifi: return "WiFi"
        case .cellular: return "Cellular"
        case .ethernet: return "Ethernet"
        case .none: return "None"
        }
    }
}

extension Notification.Name {
    static let connectivityChanged = Notification.Name("connectivityChanged")
}
