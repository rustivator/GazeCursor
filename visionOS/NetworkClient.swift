import Foundation
import Network

/// Network client that discovers and connects to the Mac companion app
actor NetworkClient {
    private var browser: NWBrowser?
    private var connection: NWConnection?
    private var isRunning = false
    
    // Callbacks (set from main actor)
    nonisolated var onConnected: ((CGSize) -> Void)?
    nonisolated var onDisconnected: (() -> Void)?
    nonisolated var onError: ((String) -> Void)?
    
    // MARK: - Discovery
    
    func startDiscovery() async {
        guard !isRunning else { return }
        isRunning = true
        
        let parameters = NWParameters()
        parameters.includePeerToPeer = true
        
        let browser = NWBrowser(for: .bonjour(type: NetworkConfig.serviceType, domain: NetworkConfig.serviceDomain), using: parameters)
        self.browser = browser
        
        browser.stateUpdateHandler = { [weak self] state in
            Task {
                await self?.handleBrowserState(state)
            }
        }
        
        browser.browseResultsChangedHandler = { [weak self] results, changes in
            Task {
                await self?.handleBrowseResults(results)
            }
        }
        
        browser.start(queue: .main)
    }
    
    private func handleBrowserState(_ state: NWBrowser.State) {
        switch state {
        case .ready:
            print("Browser ready, looking for Mac...")
        case .failed(let error):
            onError?("Browser failed: \(error.localizedDescription)")
        case .cancelled:
            print("Browser cancelled")
        default:
            break
        }
    }
    
    private func handleBrowseResults(_ results: Set<NWBrowser.Result>) {
        // Connect to the first available service
        guard let result = results.first else { return }
        
        switch result.endpoint {
        case .service(let name, let type, let domain, _):
            print("Found service: \(name) (\(type) in \(domain))")
            connect(to: result.endpoint)
        default:
            break
        }
    }
    
    // MARK: - Connection
    
    private func connect(to endpoint: NWEndpoint) {
        // Stop browsing once we find a service
        browser?.cancel()
        browser = nil
        
        let parameters = NWParameters.tcp
        parameters.includePeerToPeer = true
        
        let connection = NWConnection(to: endpoint, using: parameters)
        self.connection = connection
        
        connection.stateUpdateHandler = { [weak self] state in
            Task {
                await self?.handleConnectionState(state)
            }
        }
        
        connection.start(queue: .main)
    }
    
    private func handleConnectionState(_ state: NWConnection.State) {
        switch state {
        case .ready:
            print("Connected to Mac!")
            startReceiving()
            // Send initial ping to get screen size
            send(.ping)
            
        case .failed(let error):
            onError?("Connection failed: \(error.localizedDescription)")
            onDisconnected?()
            
        case .cancelled:
            onDisconnected?()
            
        default:
            break
        }
    }
    
    // MARK: - Receiving
    
    private func startReceiving() {
        connection?.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, isComplete, error in
            Task {
                if let data = data, !data.isEmpty {
                    await self?.handleReceivedData(data)
                }
                
                if let error = error {
                    self?.onError?("Receive error: \(error.localizedDescription)")
                    return
                }
                
                if isComplete {
                    self?.onDisconnected?()
                    return
                }
                
                // Continue receiving
                await self?.startReceiving()
            }
        }
    }
    
    private func handleReceivedData(_ data: Data) {
        do {
            let response = try MacResponse.decode(from: data)
            
            switch response {
            case .connected(let width, let height):
                let size = CGSize(width: width, height: height)
                onConnected?(size)
                
            case .pong:
                // Connection alive
                break
                
            case .error(let message):
                onError?(message)
            }
        } catch {
            onError?("Failed to decode response: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Sending
    
    nonisolated func send(_ message: GazeMessage) {
        Task {
            await sendAsync(message)
        }
    }
    
    private func sendAsync(_ message: GazeMessage) {
        guard let connection = connection else { return }
        
        do {
            let data = try message.encode()
            
            // Add length prefix for message framing
            var length = UInt32(data.count).bigEndian
            var framedData = Data(bytes: &length, count: 4)
            framedData.append(data)
            
            connection.send(content: framedData, completion: .contentProcessed { error in
                if let error = error {
                    print("Send error: \(error)")
                }
            })
        } catch {
            print("Failed to encode message: \(error)")
        }
    }
    
    // MARK: - Disconnect
    
    func disconnect() {
        browser?.cancel()
        browser = nil
        connection?.cancel()
        connection = nil
        isRunning = false
    }
}
