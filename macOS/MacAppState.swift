import SwiftUI
import Observation
import CoreGraphics

@Observable
final class MacAppState {
    // MARK: - Connection
    var isConnected: Bool = false
    var clientName: String = ""
    
    // MARK: - Screen Info
    var screenSize: CGSize {
        guard let screen = NSScreen.main else {
            return CGSize(width: 1920, height: 1080)
        }
        return screen.frame.size
    }
    
    // MARK: - Cursor State
    var currentCursorPosition: CGPoint = .zero
    var lastGazePoint: GazePoint?
    var isTracking: Bool = false
    
    // MARK: - Stats
    var gazeUpdatesPerSecond: Double = 0
    var totalGazeUpdates: Int = 0
    private var updateTimestamps: [Date] = []
    
    // MARK: - Permissions
    var needsAccessibilityPermission: Bool = false
    
    // MARK: - Settings
    var cursorSmoothing: Double = 0.3  // 0 = no smoothing, 1 = max smoothing
    var clickOnPinch: Bool = true
    
    // MARK: - Methods
    
    func recordGazeUpdate() {
        totalGazeUpdates += 1
        let now = Date()
        updateTimestamps.append(now)
        
        // Keep only last second of timestamps
        updateTimestamps = updateTimestamps.filter { now.timeIntervalSince($0) < 1.0 }
        gazeUpdatesPerSecond = Double(updateTimestamps.count)
    }
    
    func moveCursor(to point: GazePoint) {
        lastGazePoint = point
        recordGazeUpdate()
        
        // Convert normalized coordinates to screen coordinates
        let screenX = point.x * screenSize.width
        let screenY = point.y * screenSize.height
        
        // Apply smoothing
        let targetPosition = CGPoint(x: screenX, y: screenY)
        let smoothedPosition: CGPoint
        
        if cursorSmoothing > 0 && currentCursorPosition != .zero {
            let alpha = 1.0 - cursorSmoothing
            smoothedPosition = CGPoint(
                x: currentCursorPosition.x + (targetPosition.x - currentCursorPosition.x) * alpha,
                y: currentCursorPosition.y + (targetPosition.y - currentCursorPosition.y) * alpha
            )
        } else {
            smoothedPosition = targetPosition
        }
        
        currentCursorPosition = smoothedPosition
        
        // Actually move the cursor
        CursorController.moveCursor(to: smoothedPosition)
    }
    
    func performClick(at point: GazePoint) {
        let screenX = point.x * screenSize.width
        let screenY = point.y * screenSize.height
        let position = CGPoint(x: screenX, y: screenY)
        
        CursorController.click(at: position)
    }
    
    func performDoubleClick(at point: GazePoint) {
        let screenX = point.x * screenSize.width
        let screenY = point.y * screenSize.height
        let position = CGPoint(x: screenX, y: screenY)
        
        CursorController.doubleClick(at: position)
    }
    
    func performRightClick(at point: GazePoint) {
        let screenX = point.x * screenSize.width
        let screenY = point.y * screenSize.height
        let position = CGPoint(x: screenX, y: screenY)
        
        CursorController.rightClick(at: position)
    }
}

// MARK: - Cursor Controller

enum CursorController {
    
    static func moveCursor(to point: CGPoint) {
        CGWarpMouseCursorPosition(point)
    }
    
    static func click(at point: CGPoint) {
        // Move cursor first
        moveCursor(to: point)
        
        // Create mouse down event
        guard let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown, 
                                       mouseCursorPosition: point, mouseButton: .left) else { return }
        
        // Create mouse up event
        guard let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp,
                                     mouseCursorPosition: point, mouseButton: .left) else { return }
        
        // Post events
        mouseDown.post(tap: .cghidEventTap)
        mouseUp.post(tap: .cghidEventTap)
    }
    
    static func doubleClick(at point: CGPoint) {
        moveCursor(to: point)
        
        guard let mouseDown1 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown,
                                        mouseCursorPosition: point, mouseButton: .left),
              let mouseUp1 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp,
                                      mouseCursorPosition: point, mouseButton: .left),
              let mouseDown2 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown,
                                        mouseCursorPosition: point, mouseButton: .left),
              let mouseUp2 = CGEvent(mouseEventSource: nil, mouseType: .leftMouseUp,
                                      mouseCursorPosition: point, mouseButton: .left) else { return }
        
        mouseDown1.setIntegerValueField(.mouseEventClickState, value: 1)
        mouseUp1.setIntegerValueField(.mouseEventClickState, value: 1)
        mouseDown2.setIntegerValueField(.mouseEventClickState, value: 2)
        mouseUp2.setIntegerValueField(.mouseEventClickState, value: 2)
        
        mouseDown1.post(tap: .cghidEventTap)
        mouseUp1.post(tap: .cghidEventTap)
        mouseDown2.post(tap: .cghidEventTap)
        mouseUp2.post(tap: .cghidEventTap)
    }
    
    static func rightClick(at point: CGPoint) {
        moveCursor(to: point)
        
        guard let mouseDown = CGEvent(mouseEventSource: nil, mouseType: .rightMouseDown,
                                       mouseCursorPosition: point, mouseButton: .right),
              let mouseUp = CGEvent(mouseEventSource: nil, mouseType: .rightMouseUp,
                                     mouseCursorPosition: point, mouseButton: .right) else { return }
        
        mouseDown.post(tap: .cghidEventTap)
        mouseUp.post(tap: .cghidEventTap)
    }
}
