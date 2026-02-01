import SwiftUI

struct MenuBarView: View {
    @Environment(MacAppState.self) private var appState
    @Environment(\.openSettings) private var openSettings
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Status
            HStack {
                Circle()
                    .fill(appState.isConnected ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(appState.isConnected ? "Vision Pro Connected" : "Waiting for Connection...")
                    .font(.headline)
            }
            .padding(.horizontal)
            .padding(.top, 8)
            
            Divider()
            
            // Stats when connected
            if appState.isConnected {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Screen:")
                        Spacer()
                        Text("\(Int(appState.screenSize.width)) × \(Int(appState.screenSize.height))")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Gaze updates:")
                        Spacer()
                        Text("\(String(format: "%.1f", appState.gazeUpdatesPerSecond)) Hz")
                            .foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Cursor:")
                        Spacer()
                        Text("(\(Int(appState.currentCursorPosition.x)), \(Int(appState.currentCursorPosition.y)))")
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    
                    if let gaze = appState.lastGazePoint {
                        HStack {
                            Text("Gaze (normalized):")
                            Spacer()
                            Text("(\(String(format: "%.2f", gaze.x)), \(String(format: "%.2f", gaze.y)))")
                                .font(.system(.body, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal)
                .font(.callout)
                
                Divider()
            }
            
            // Permission warning
            if appState.needsAccessibilityPermission {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                    Text("Accessibility permission required")
                        .font(.callout)
                }
                .padding(.horizontal)
                
                Button("Open System Settings") {
                    openAccessibilitySettings()
                }
                .padding(.horizontal)
                
                Divider()
            }
            
            // Quick Settings
            VStack(alignment: .leading, spacing: 4) {
                Toggle("Click on Pinch", isOn: Bindable(appState).clickOnPinch)
                    .toggleStyle(.checkbox)
                
                HStack {
                    Text("Smoothing:")
                    Slider(value: Bindable(appState).cursorSmoothing, in: 0...0.9)
                        .frame(width: 100)
                    Text("\(Int(appState.cursorSmoothing * 100))%")
                        .frame(width: 35, alignment: .trailing)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal)
            .font(.callout)
            
            Divider()
            
            // Actions
            Button("Settings...") {
                openSettings()
            }
            .keyboardShortcut(",", modifiers: .command)
            .padding(.horizontal)
            
            Button("Quit GazeCursor") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .frame(width: 280)
    }
    
    private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}

struct SettingsView: View {
    @Environment(MacAppState.self) private var appState
    
    var body: some View {
        Form {
            Section("Cursor Control") {
                Toggle("Click on Pinch Gesture", isOn: Bindable(appState).clickOnPinch)
                
                LabeledContent("Cursor Smoothing") {
                    HStack {
                        Slider(value: Bindable(appState).cursorSmoothing, in: 0...0.9)
                        Text("\(Int(appState.cursorSmoothing * 100))%")
                            .frame(width: 40)
                            .monospacedDigit()
                    }
                }
                
                Text("Higher smoothing reduces jitter but adds slight lag.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Section("Network") {
                LabeledContent("Status") {
                    HStack {
                        Circle()
                            .fill(appState.isConnected ? Color.green : Color.gray)
                            .frame(width: 8, height: 8)
                        Text(appState.isConnected ? "Connected" : "Waiting")
                    }
                }
                
                LabeledContent("Service Name") {
                    Text("GazeCursorMac")
                        .foregroundStyle(.secondary)
                }
                
                LabeledContent("Port") {
                    Text("\(NetworkConfig.defaultPort)")
                        .foregroundStyle(.secondary)
                }
            }
            
            Section("Permissions") {
                LabeledContent("Accessibility") {
                    if appState.needsAccessibilityPermission {
                        Button("Grant Permission") {
                            let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
                            NSWorkspace.shared.open(url)
                        }
                    } else {
                        Label("Granted", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                }
            }
            
            Section("Statistics") {
                LabeledContent("Total Gaze Updates") {
                    Text("\(appState.totalGazeUpdates)")
                        .monospacedDigit()
                }
                
                LabeledContent("Update Rate") {
                    Text("\(String(format: "%.1f", appState.gazeUpdatesPerSecond)) Hz")
                        .monospacedDigit()
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 400)
    }
}

#Preview("Menu Bar") {
    MenuBarView()
        .environment(MacAppState())
}

#Preview("Settings") {
    SettingsView()
        .environment(MacAppState())
}
