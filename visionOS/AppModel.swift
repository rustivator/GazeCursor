import SwiftUI
import Observation

@Observable
final class AppModel {
    // MARK: - Connection State
    var isConnected: Bool = false
    var macScreenSize: CGSize = .zero
    var connectionError: String?
    
    // MARK: - Calibration State
    var isCalibrated: Bool = false
    var calibrationStep: CalibrationStep = .notStarted
    var calibrationData: CalibrationData?
    
    // MARK: - Tracking State
    var isTracking: Bool = false
    var currentGazePoint: GazePoint?
    var gazeUpdateRate: Double = 0  // Updates per second
    
    // MARK: - Settings
    var macHostname: String = ""  // Will be discovered via Bonjour
    var showDebugOverlay: Bool = true
    
    // MARK: - Network
    var networkClient: NetworkClient?
    
    enum CalibrationStep: Equatable {
        case notStarted
        case topLeft
        case topRight
        case bottomLeft
        case bottomRight
        case complete
        
        var instruction: String {
            switch self {
            case .notStarted: return "Tap 'Start Calibration' to begin"
            case .topLeft: return "Look at the TOP-LEFT corner of Mac Virtual Display and PINCH"
            case .topRight: return "Look at the TOP-RIGHT corner and PINCH"
            case .bottomLeft: return "Look at the BOTTOM-LEFT corner and PINCH"
            case .bottomRight: return "Look at the BOTTOM-RIGHT corner and PINCH"
            case .complete: return "Calibration complete!"
            }
        }
        
        var next: CalibrationStep {
            switch self {
            case .notStarted: return .topLeft
            case .topLeft: return .topRight
            case .topRight: return .bottomLeft
            case .bottomLeft: return .bottomRight
            case .bottomRight: return .complete
            case .complete: return .complete
            }
        }
    }
    
    // MARK: - Methods
    
    func startCalibration() {
        calibrationStep = .topLeft
        isCalibrated = false
        calibrationData = nil
    }
    
    func resetCalibration() {
        calibrationStep = .notStarted
        isCalibrated = false
        calibrationData = nil
    }
    
    func connect() async {
        networkClient = NetworkClient()
        networkClient?.onConnected = { [weak self] screenSize in
            Task { @MainActor in
                self?.isConnected = true
                self?.macScreenSize = screenSize
                self?.connectionError = nil
            }
        }
        networkClient?.onDisconnected = { [weak self] in
            Task { @MainActor in
                self?.isConnected = false
            }
        }
        networkClient?.onError = { [weak self] error in
            Task { @MainActor in
                self?.connectionError = error
            }
        }
        
        await networkClient?.startDiscovery()
    }
    
    func disconnect() {
        networkClient?.disconnect()
        isConnected = false
    }
    
    func sendGaze(_ point: GazePoint) {
        guard isConnected else { return }
        networkClient?.send(.gazeUpdate(point))
        currentGazePoint = point
    }
    
    func sendClick(_ point: GazePoint) {
        guard isConnected else { return }
        networkClient?.send(.click(point))
    }
}
