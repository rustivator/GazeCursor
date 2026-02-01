import SwiftUI
import RealityKit

struct GazeOverlayView: View {
    @Environment(AppModel.self) private var appModel
    @State private var lastGazeLocation: CGPoint = .zero
    @State private var isHovering: Bool = false
    @State private var tapCount: Int = 0
    @State private var lastTapTime: Date = .distantPast
    
    // Calibration points captured during calibration
    @State private var calibrationPoints: [CGPoint] = []
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Fully transparent background that still receives input
                Color.clear
                    .contentShape(Rectangle())  // Makes entire area tappable
                
                // Debug visualization (optional)
                if appModel.showDebugOverlay {
                    debugOverlay(in: geometry)
                }
                
                // Calibration UI
                if appModel.calibrationStep != .notStarted && 
                   appModel.calibrationStep != .complete {
                    calibrationOverlay(in: geometry)
                }
                
                // Gaze indicator (shows where we detected gaze)
                if isHovering {
                    gazeIndicator
                        .position(lastGazeLocation)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // This is the key: detect hover (gaze) position
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    isHovering = true
                    lastGazeLocation = location
                    
                    // If we're tracking (button held), send gaze updates
                    if appModel.isTracking {
                        let normalized = normalizePoint(location, in: geometry.size)
                        appModel.sendGaze(GazePoint(x: normalized.x, y: normalized.y))
                    }
                    
                case .ended:
                    isHovering = false
                }
            }
            // Detect taps (pinch gestures)
            .onTapGesture {
                handleTap(at: lastGazeLocation, in: geometry.size)
            }
            // For spatial tap gesture with location
            .gesture(
                SpatialTapGesture()
                    .onEnded { value in
                        // value.location gives us the tap location
                        let location = value.location
                        handleTap(at: CGPoint(x: location.x, y: location.y), in: geometry.size)
                    }
            )
        }
        .glassBackgroundEffect()  // Subtle glass effect, mostly transparent
        .opacity(0.01)  // Nearly invisible but still receives input
    }
    
    // MARK: - Gaze Indicator
    
    private var gazeIndicator: some View {
        Circle()
            .stroke(Color.blue, lineWidth: 2)
            .frame(width: 30, height: 30)
            .opacity(appModel.showDebugOverlay ? 0.5 : 0)
    }
    
    // MARK: - Debug Overlay
    
    private func debugOverlay(in geometry: GeometryProxy) -> some View {
        VStack {
            HStack {
                VStack(alignment: .leading) {
                    Text("Overlay Active")
                        .font(.caption.bold())
                    Text("Size: \(Int(geometry.size.width)) × \(Int(geometry.size.height))")
                        .font(.caption2)
                    Text("Gaze: \(Int(lastGazeLocation.x)), \(Int(lastGazeLocation.y))")
                        .font(.caption2.monospaced())
                    Text("Tracking: \(appModel.isTracking ? "YES" : "NO")")
                        .font(.caption2)
                }
                .padding(8)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                
                Spacer()
            }
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Calibration Overlay
    
    private func calibrationOverlay(in geometry: GeometryProxy) -> some View {
        ZStack {
            // Semi-transparent backdrop during calibration
            Color.black.opacity(0.3)
            
            // Corner indicators
            calibrationCornerIndicators(in: geometry)
            
            // Instructions
            VStack {
                Text(appModel.calibrationStep.instruction)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding()
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                
                Text("Pinch to mark this corner")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.top, 8)
            }
        }
    }
    
    private func calibrationCornerIndicators(in geometry: GeometryProxy) -> some View {
        let corners: [(CalibrationCorner, CGPoint)] = [
            (.topLeft, CGPoint(x: 50, y: 50)),
            (.topRight, CGPoint(x: geometry.size.width - 50, y: 50)),
            (.bottomLeft, CGPoint(x: 50, y: geometry.size.height - 50)),
            (.bottomRight, CGPoint(x: geometry.size.width - 50, y: geometry.size.height - 50))
        ]
        
        return ForEach(corners, id: \.0) { corner, position in
            cornerMarker(for: corner)
                .position(position)
        }
    }
    
    private func cornerMarker(for corner: CalibrationCorner) -> some View {
        let isActive = corner.matchesStep(appModel.calibrationStep)
        let isCompleted = corner.isCompletedIn(appModel.calibrationStep)
        
        return ZStack {
            // Crosshair
            Image(systemName: "plus")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(isActive ? .yellow : (isCompleted ? .green : .white.opacity(0.5)))
            
            // Pulsing ring for active corner
            if isActive {
                Circle()
                    .stroke(Color.yellow, lineWidth: 3)
                    .frame(width: 60, height: 60)
                    .opacity(0.8)
            }
            
            // Checkmark for completed
            if isCompleted {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.green)
                    .offset(x: 25, y: -25)
            }
        }
    }
    
    // MARK: - Input Handling
    
    private func handleTap(at location: CGPoint, in size: CGSize) {
        // During calibration, record the corner position
        if appModel.calibrationStep != .notStarted && 
           appModel.calibrationStep != .complete {
            recordCalibrationPoint(at: location, in: size)
            return
        }
        
        // Normal operation: send click to Mac
        if appModel.isCalibrated && appModel.isConnected {
            let normalized = normalizePoint(location, in: size)
            appModel.sendClick(GazePoint(x: normalized.x, y: normalized.y))
        }
    }
    
    private func recordCalibrationPoint(at location: CGPoint, in size: CGSize) {
        calibrationPoints.append(location)
        
        // Move to next calibration step
        appModel.calibrationStep = appModel.calibrationStep.next
        
        // If calibration complete, build calibration data
        if appModel.calibrationStep == .complete && calibrationPoints.count >= 4 {
            // Store calibration bounds for coordinate normalization
            appModel.isCalibrated = true
            
            // In a full implementation, we'd convert these to 3D coordinates
            // For now, we'll use the 2D bounds
            appModel.calibrationData = CalibrationData(
                topLeft: SIMD3<Float>(Float(calibrationPoints[0].x), Float(calibrationPoints[0].y), 0),
                topRight: SIMD3<Float>(Float(calibrationPoints[1].x), Float(calibrationPoints[1].y), 0),
                bottomLeft: SIMD3<Float>(Float(calibrationPoints[2].x), Float(calibrationPoints[2].y), 0),
                bottomRight: SIMD3<Float>(Float(calibrationPoints[3].x), Float(calibrationPoints[3].y), 0)
            )
            
            calibrationPoints.removeAll()
        }
    }
    
    private func normalizePoint(_ point: CGPoint, in size: CGSize) -> CGPoint {
        // If we have calibration data, use the calibrated bounds
        if let cal = appModel.calibrationData {
            let minX = CGFloat(min(cal.topLeft.x, cal.bottomLeft.x))
            let maxX = CGFloat(max(cal.topRight.x, cal.bottomRight.x))
            let minY = CGFloat(min(cal.topLeft.y, cal.topRight.y))
            let maxY = CGFloat(max(cal.bottomLeft.y, cal.bottomRight.y))
            
            let normalizedX = (point.x - minX) / (maxX - minX)
            let normalizedY = (point.y - minY) / (maxY - minY)
            
            return CGPoint(
                x: max(0, min(1, normalizedX)),
                y: max(0, min(1, normalizedY))
            )
        }
        
        // Fallback: normalize to view bounds
        return CGPoint(
            x: max(0, min(1, point.x / size.width)),
            y: max(0, min(1, point.y / size.height))
        )
    }
}

// MARK: - Calibration Corner Helper

enum CalibrationCorner: Hashable {
    case topLeft, topRight, bottomLeft, bottomRight
    
    func matchesStep(_ step: AppModel.CalibrationStep) -> Bool {
        switch (self, step) {
        case (.topLeft, .topLeft): return true
        case (.topRight, .topRight): return true
        case (.bottomLeft, .bottomLeft): return true
        case (.bottomRight, .bottomRight): return true
        default: return false
        }
    }
    
    func isCompletedIn(_ step: AppModel.CalibrationStep) -> Bool {
        let order: [CalibrationCorner] = [.topLeft, .topRight, .bottomLeft, .bottomRight]
        let steps: [AppModel.CalibrationStep] = [.topLeft, .topRight, .bottomLeft, .bottomRight, .complete]
        
        guard let cornerIndex = order.firstIndex(of: self),
              let stepIndex = steps.firstIndex(of: step) else {
            return false
        }
        
        return cornerIndex < stepIndex
    }
}

#Preview {
    GazeOverlayView()
        .environment(AppModel())
}
