import Foundation

// MARK: - Gaze Data Protocol
// Shared between visionOS and macOS apps

/// Represents a normalized gaze position within the calibrated area
/// Values range from 0.0 to 1.0, where (0,0) is top-left and (1,1) is bottom-right
struct GazePoint: Codable, Sendable {
    let x: Double  // 0.0 = left edge, 1.0 = right edge
    let y: Double  // 0.0 = top edge, 1.0 = bottom edge
    let timestamp: Date
    
    init(x: Double, y: Double) {
        self.x = x
        self.y = y
        self.timestamp = Date()
    }
}

/// Messages sent from visionOS to macOS
enum GazeMessage: Codable, Sendable {
    case gazeUpdate(GazePoint)      // Continuous gaze position while button held
    case click(GazePoint)            // Single click at position
    case doubleClick(GazePoint)      // Double click at position
    case rightClick(GazePoint)       // Right click at position
    case startTracking               // User started holding track button
    case stopTracking                // User released track button
    case ping                        // Keep-alive
}

/// Messages sent from macOS to visionOS
enum MacResponse: Codable, Sendable {
    case connected(screenWidth: Int, screenHeight: Int)
    case pong
    case error(String)
}

/// Configuration for the overlay calibration
struct CalibrationData: Codable, Sendable {
    let topLeft: SIMD3<Float>      // 3D position of top-left corner
    let topRight: SIMD3<Float>     // 3D position of top-right corner
    let bottomLeft: SIMD3<Float>   // 3D position of bottom-left corner
    let bottomRight: SIMD3<Float>  // 3D position of bottom-right corner
    let timestamp: Date
    
    init(topLeft: SIMD3<Float>, topRight: SIMD3<Float>, 
         bottomLeft: SIMD3<Float>, bottomRight: SIMD3<Float>) {
        self.topLeft = topLeft
        self.topRight = topRight
        self.bottomLeft = bottomLeft
        self.bottomRight = bottomRight
        self.timestamp = Date()
    }
}

// MARK: - Network Configuration

enum NetworkConfig {
    static let serviceName = "_gazecursor._tcp"
    static let serviceType = "_gazecursor._tcp."
    static let serviceDomain = "local."
    static let defaultPort: UInt16 = 9847
}

// MARK: - Encoding Helpers

extension GazeMessage {
    func encode() throws -> Data {
        let encoder = JSONEncoder()
        return try encoder.encode(self)
    }
    
    static func decode(from data: Data) throws -> GazeMessage {
        let decoder = JSONDecoder()
        return try decoder.decode(GazeMessage.self, from: data)
    }
}

extension MacResponse {
    func encode() throws -> Data {
        let encoder = JSONEncoder()
        return try encoder.encode(self)
    }
    
    static func decode(from data: Data) throws -> MacResponse {
        let decoder = JSONDecoder()
        return try decoder.decode(MacResponse.self, from: data)
    }
}
