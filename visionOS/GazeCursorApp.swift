import SwiftUI

@main
struct GazeCursorApp: App {
    @State private var appModel = AppModel()
    
    var body: some Scene {
        // Main control window
        WindowGroup("GazeCursor", id: "main") {
            MainView()
                .environment(appModel)
        }
        .defaultSize(width: 400, height: 300)
        
        // Transparent overlay window - this goes on top of Mac Virtual Display
        WindowGroup("Overlay", id: "overlay") {
            GazeOverlayView()
                .environment(appModel)
        }
        .windowStyle(.plain)  // No window chrome
        .defaultSize(width: 1200, height: 800)  // Approximate MVD size
    }
}
