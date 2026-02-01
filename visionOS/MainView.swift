import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var appModel
    @Environment(\.openWindow) private var openWindow
    @Environment(\.dismissWindow) private var dismissWindow
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                // Connection Status
                connectionSection
                
                Divider()
                
                // Calibration Section
                calibrationSection
                
                Divider()
                
                // Overlay Control
                overlaySection
                
                Spacer()
                
                // Debug Info
                if appModel.showDebugOverlay {
                    debugSection
                }
            }
            .padding()
            .navigationTitle("GazeCursor")
        }
    }
    
    // MARK: - Connection Section
    
    private var connectionSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(appModel.isConnected ? Color.green : Color.red)
                    .frame(width: 12, height: 12)
                
                Text(appModel.isConnected ? "Connected to Mac" : "Not Connected")
                    .font(.headline)
                
                Spacer()
                
                if appModel.isConnected {
                    Button("Disconnect") {
                        appModel.disconnect()
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button("Connect") {
                        Task {
                            await appModel.connect()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            
            if appModel.isConnected {
                Text("Mac screen: \(Int(appModel.macScreenSize.width)) × \(Int(appModel.macScreenSize.height))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            if let error = appModel.connectionError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }
    
    // MARK: - Calibration Section
    
    private var calibrationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: appModel.isCalibrated ? "checkmark.circle.fill" : "scope")
                    .foregroundStyle(appModel.isCalibrated ? .green : .secondary)
                
                Text("Calibration")
                    .font(.headline)
                
                Spacer()
            }
            
            Text(appModel.calibrationStep.instruction)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            
            HStack {
                if appModel.calibrationStep == .notStarted || appModel.calibrationStep == .complete {
                    Button(appModel.isCalibrated ? "Recalibrate" : "Start Calibration") {
                        appModel.startCalibration()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!appModel.isConnected)
                } else {
                    Button("Cancel") {
                        appModel.resetCalibration()
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }
    
    // MARK: - Overlay Section
    
    private var overlaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "rectangle.dashed")
                
                Text("Transparent Overlay")
                    .font(.headline)
                
                Spacer()
            }
            
            HStack {
                Button("Open Overlay") {
                    openWindow(id: "overlay")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!appModel.isCalibrated)
                
                Button("Close Overlay") {
                    dismissWindow(id: "overlay")
                }
                .buttonStyle(.bordered)
            }
            
            if !appModel.isCalibrated {
                Text("Complete calibration first to open the overlay")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    // MARK: - Debug Section
    
    private var debugSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Debug Info")
                .font(.caption.bold())
            
            if let gaze = appModel.currentGazePoint {
                Text("Gaze: (\(String(format: "%.3f", gaze.x)), \(String(format: "%.3f", gaze.y)))")
                    .font(.caption.monospaced())
            }
            
            Text("Update rate: \(String(format: "%.1f", appModel.gazeUpdateRate)) Hz")
                .font(.caption.monospaced())
            
            Toggle("Show Debug", isOn: Bindable(appModel).showDebugOverlay)
                .font(.caption)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}

#Preview {
    MainView()
        .environment(AppModel())
}
