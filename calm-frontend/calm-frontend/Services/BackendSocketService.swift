import Foundation
import Combine

/// Manages the WebSocket connection to the Python FastAPI backend.
/// Sends audio chunks and publishes received intervention messages.
final class BackendSocketService: NSObject, ObservableObject {
    @Published var currentIntervention: InterventionType = .none
    @Published var anxietyScore: Double = 0.0
    @Published var isConnected: Bool = false

    // Change to your Mac's local IP when testing on a physical device
    private let backendURL = URL(string: "ws://localhost:8000/ws/audio")!

    private var webSocketTask: URLSessionWebSocketTask?
    private var urlSession: URLSession!

    override init() {
        super.init()
        urlSession = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
    }

    func connect() {
        webSocketTask = urlSession.webSocketTask(with: backendURL)
        webSocketTask?.resume()
        receiveLoop()
    }

    func disconnect() {
        webSocketTask?.cancel(with: .goingAway, reason: nil)
        webSocketTask = nil
        isConnected = false
    }

    func sendAudioChunk(_ data: Data, sampleRate: Int = 16000) {
        let b64 = data.base64EncodedString()
        let payload: [String: Any] = [
            "type": "audio_chunk",
            "data": b64,
            "sample_rate": sampleRate,
            "channels": 1
        ]
        guard let json = try? JSONSerialization.data(withJSONObject: payload),
              let jsonString = String(data: json, encoding: .utf8) else { return }

        webSocketTask?.send(.string(jsonString)) { error in
            if let error { print("[BackendSocket] Send error: \(error)") }
        }
    }

    // MARK: - Private

    private func receiveLoop() {
        webSocketTask?.receive { [weak self] result in
            guard let self else { return }
            switch result {
            case .success(let message):
                self.handle(message)
                self.receiveLoop()
            case .failure(let error):
                print("[BackendSocket] Receive error: \(error)")
                DispatchQueue.main.async { self.isConnected = false }
            }
        }
    }

    private func handle(_ message: URLSessionWebSocketTask.Message) {
        guard case .string(let text) = message,
              let data = text.data(using: .utf8) else { return }

        let decoder = JSONDecoder()
        guard let msg = try? decoder.decode(InterventionMessage.self, from: data) else { return }

        DispatchQueue.main.async {
            self.anxietyScore = msg.anxietyScore
            self.currentIntervention = msg.intervention
        }
    }
}

extension BackendSocketService: URLSessionWebSocketDelegate {
    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask,
                    didOpenWithProtocol protocol: String?) {
        DispatchQueue.main.async { self.isConnected = true }
    }

    func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask,
                    didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
        DispatchQueue.main.async { self.isConnected = false }
    }
}
