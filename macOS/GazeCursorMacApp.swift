import SwiftUI

@main
struct GazeCursorMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        // Menu bar app - no main window
        MenuBarExtra("GazeCursor", systemImage: "eye.circle") {
            MenuBarView()
                .environment(appDelegate.appState)
        }
        
        // Settings window
        Settings {
            SettingsView()
                .environment(appDelegate.appState)
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = MacAppState()
    var server: GazeServer?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Start the network server
        server = GazeServer(appState: appState)
        server?.start()
        
        // Request accessibility permissions (needed for cursor control)
        requestAccessibilityPermissions()
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        server?.stop()
    }
    
    private func requestAccessibilityPermissions() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true]
        let trusted = AXIsProcessTrustedWithOptions(options as CFDictionary)
        
        if !trusted {
            print("⚠️ Accessibility permissions required for cursor control")
            appState.needsAccessibilityPermission = true
        }
    }
}
