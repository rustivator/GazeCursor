import Foundation
import Network

/// Network server that advertises via Bonjour and receives gaze data from Vision Pro
class GazeServer {
    private var listener: NWListener?
    private var connection: NWConnection?
    private let appState: MacAppState
    
    init(appState: MacAppState) {
        self.appState = appState
    }
    
    // MARK: - Server Lifecycle
    
    func start() {
        do {
            let parameters = NWParameters.tcp
            parameters.includePeerToPeer = true
            
            listener = try NWListener(using: parameters, on: NWEndpoint.Port(integerLiteral: NetworkConfig.defaultPort))
            
            // Advertise via Bonjour
            listener?.service = NWListener.Service(
                name: "GazeCursorMac",
                type: NetworkConfig.serviceType,
                domain: NetworkConfig.serviceDomain
            )
            
            listener?.stateUpdateHandler = { [weak self] state in
                self?.handleListenerState(state)
            }
            
            listener?.newConnectionHandler = { [weak self] connection in
                self?.handleNewConnection(connection)
            }
            
            listener?.start(queue: .main)
            print("🟢 GazeServer started on port \(NetworkConfig.defaultPort)")
            
        } catch {
            print("🔴 Failed to start server: \(error)")
        }
    }
    
    func stop() {
        listener?.cancel()
        connection?.cancel()
        print("🔴 GazeServer stopped")
    }
    
    // MARK: - State Handlers
    
    private func handleListenerState(_ state: NWListener.State) {
        switch state {
        case .ready:
            print("🟢 Server ready and advertising")
        case .failed(let error):
            print("🔴 Server failed: \(error)")
        case .cancelled:
            print("⚪ Server cancelled")
        default:
            break
        }
    }
    
    private func handleNewConnection(_ newConnection: NWConnection) {
        // Only allow one connection at a time
        connection?.cancel()
        connection = newConnection
        
        newConnection.stateUpdateHandler = { [weak self] state in
            self?.handleConnectionState(state)
        }
        
        newConnection.start(queue: .main)
    }
    
    private func handleConnectionState(_ state: NWConnection.State) {
        switch state {
        case .ready:
            print("🟢 Vision Pro connected!")
            DispatchQueue.main.async {
                self.appState.isConnected = true
            }
            startReceiving()
            
            // Send screen info
            let response = MacResponse.connected(
                screenWidth: Int(appState.screenSize.width),
                screenHeight: Int(appState.screenSize.height)
            )
            send(response)
            
        case .failed(let error):
            print("🔴 Connection failed: \(error)")
            DispatchQueue.main.async {
                self.appState.isConnected = false
            }
            
        case .cancelled:
            print("⚪ Connection cancelled")
            DispatchQueue.main.async {
                self.appState.isConnected = false
            }
            
        default:
            break
        }
    }
    
    // MARK: - Receiving
    
    private func startReceiving() {
        receiveLength()
    }
    
    private func receiveLength() {
        // First receive the 4-byte length prefix
        connection?.receive(minimumIncompleteLength: 4, maximumLength: 4) { [weak self] data, _, isComplete, error in
            guard let self = self else { return }
            
            if let error = error {
                print("Receive error: \(error)")
                return
            }
            
            if isComplete {
                DispatchQueue.main.async {
                    self.appState.isConnected = false
                }
                return
            }
            
            guard let data = data, data.count == 4 else {
                self.receiveLength()
                return
            }
            
            let length = data.withUnsafeBytes { $0.load(as: UInt32.self).bigEndian }
            self.receiveMessage(length: Int(length))
        }
    }
    
    private func receiveMessage(length: Int) {
        connection?.receive(minimumIncompleteLength: length, maximumLength: length) { [weak self] data, _, isComplete, error in
            guard let self = self else { return }
            
            if let error = error {
                print("Receive error: \(error)")
                return
            }
            
            if let data = data, data.count == length {
                self.handleReceivedData(data)
            }
            
            if !isComplete {
                self.receiveLength()
            }
        }
    }
    
    private func handleReceivedData(_ data: Data) {
        do {
            let message = try GazeMessage.decode(from: data)
            
            DispatchQueue.main.async {
                self.processMessage(message)
            }
        } catch {
            print("Failed to decode message: \(error)")
        }
    }
    
    private func processMessage(_ message: GazeMessage) {
        switch message {
        case .gazeUpdate(let point):
            appState.moveCursor(to: point)
            
        case .click(let point):
            if appState.clickOnPinch {
                appState.performClick(at: point)
            }
            
        case .doubleClick(let point):
            appState.performDoubleClick(at: point)
            
        case .rightClick(let point):
            appState.performRightClick(at: point)
            
        case .startTracking:
            appState.isTracking = true
            
        case .stopTracking:
            appState.isTracking = false
            
        case .ping:
            send(.pong)
        }
    }
    
    // MARK: - Sending
    
    private func send(_ response: MacResponse) {
        guard let connection = connection else { return }
        
        do {
            let data = try response.encode()
            
            connection.send(content: data, completion: .contentProcessed { error in
                if let error = error {
                    print("Send error: \(error)")
                }
            })
        } catch {
            print("Failed to encode response: \(error)")
        }
    }
}
