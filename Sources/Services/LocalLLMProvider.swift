import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

// MARK: - Local AI Backend Selection

public enum AIBackendMode: String, CaseIterable, Identifiable {
    case auto = "Automatic"
    case appleIntelligence = "Apple Intelligence"
    case ollama = "Local Ollama"
    case localNLP = "On-Device NLP"

    public var id: String { rawValue }
}

public enum AIPreferenceKey {
    public static let backendMode = "aiBackendMode"
    public static let ollamaEndpoint = "ollamaEndpoint"
    public static let ollamaModel = "ollamaModel"
}

// MARK: - Multi-Tier Local LLM Provider (Apple Intelligence + Local Ollama + On-Device NLP Fallback)

@MainActor
final class LocalLLMProvider: ObservableObject {
    static let shared = LocalLLMProvider()

    @Published var ollamaReachable: Bool = false
    @Published var ollamaModels: [String] = []
    @Published var lastStatusMessage: String = ""

    var selectedMode: AIBackendMode {
        let raw = UserDefaults.standard.string(forKey: AIPreferenceKey.backendMode) ?? AIBackendMode.auto.rawValue
        return AIBackendMode(rawValue: raw) ?? .auto
    }

    var ollamaEndpoint: String {
        let saved = UserDefaults.standard.string(forKey: AIPreferenceKey.ollamaEndpoint)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (saved?.isEmpty == false) ? saved! : "http://127.0.0.1:11434"
    }

    var ollamaModel: String {
        let saved = UserDefaults.standard.string(forKey: AIPreferenceKey.ollamaModel)?.trimmingCharacters(in: .whitespacesAndNewlines)
        return (saved?.isEmpty == false) ? saved! : "gemma3"
    }

    /// True when macOS 26+ Apple Intelligence on-device FoundationModels is available on this Mac.
    var isAppleIntelligenceAvailable: Bool {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            return SystemLanguageModel.default.isAvailable
        }
        #endif
        return false
    }

    /// Human-readable badge showing the engine that will actually answer queries right now.
    var activeBackendBadge: String {
        switch selectedMode {
        case .appleIntelligence:
            return isAppleIntelligenceAvailable ? "Apple Intelligence" : "On-Device NLP"
        case .ollama:
            return ollamaReachable ? "Ollama · \(ollamaModel)" : "Ollama (Offline)"
        case .localNLP:
            return "On-Device NLP"
        case .auto:
            if isAppleIntelligenceAvailable { return "Apple Intelligence" }
            if ollamaReachable { return "Ollama · \(ollamaModel)" }
            return "On-Device NLP"
        }
    }

    // MARK: - Single-Shot Generation

    /// Attempts real local LLM generation using the configured backend; returns `nil` to trigger NLP fallback.
    func generate(systemPrompt: String, userPrompt: String) async -> String? {
        switch selectedMode {
        case .localNLP:
            return nil
        case .appleIntelligence:
            return await generateWithAppleIntelligence(systemPrompt: systemPrompt, userPrompt: userPrompt)
        case .ollama:
            return await generateWithOllama(systemPrompt: systemPrompt, userPrompt: userPrompt)
        case .auto:
            if isAppleIntelligenceAvailable,
               let reply = await generateWithAppleIntelligence(systemPrompt: systemPrompt, userPrompt: userPrompt) {
                return reply
            }
            if ollamaReachable,
               let reply = await generateWithOllama(systemPrompt: systemPrompt, userPrompt: userPrompt) {
                return reply
            }
            return nil
        }
    }

    // MARK: - Real Streaming Generation

    /// Streams real tokens from Apple Intelligence or local Ollama; returns `nil` if unavailable so caller can fall back.
    func stream(
        systemPrompt: String,
        userPrompt: String,
        onDelta: @escaping (String) -> Void
    ) async -> String? {
        switch selectedMode {
        case .localNLP:
            return nil
        case .appleIntelligence:
            return await streamWithAppleIntelligence(systemPrompt: systemPrompt, userPrompt: userPrompt, onDelta: onDelta)
        case .ollama:
            return await streamWithOllama(systemPrompt: systemPrompt, userPrompt: userPrompt, onDelta: onDelta)
        case .auto:
            if isAppleIntelligenceAvailable,
               let reply = await streamWithAppleIntelligence(systemPrompt: systemPrompt, userPrompt: userPrompt, onDelta: onDelta) {
                return reply
            }
            if ollamaReachable,
               let reply = await streamWithOllama(systemPrompt: systemPrompt, userPrompt: userPrompt, onDelta: onDelta) {
                return reply
            }
            return nil
        }
    }

    // MARK: - Apple Intelligence (macOS 26+ FoundationModels)

    private func generateWithAppleIntelligence(systemPrompt: String, userPrompt: String) async -> String? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            guard SystemLanguageModel.default.isAvailable else { return nil }
            do {
                let session = LanguageModelSession(instructions: systemPrompt)
                let response = try await session.respond(to: userPrompt)
                let text = response.content.trimmingCharacters(in: .whitespacesAndNewlines)
                return text.isEmpty ? nil : text
            } catch {
                lastStatusMessage = "Apple Intelligence error: \(error.localizedDescription)"
                return nil
            }
        }
        #endif
        return nil
    }

    private func streamWithAppleIntelligence(
        systemPrompt: String,
        userPrompt: String,
        onDelta: @escaping (String) -> Void
    ) async -> String? {
        #if canImport(FoundationModels)
        if #available(macOS 26.0, *) {
            guard SystemLanguageModel.default.isAvailable else { return nil }
            do {
                let session = LanguageModelSession(instructions: systemPrompt)
                let stream = session.streamResponse(to: userPrompt)
                var previous = ""
                for try await partial in stream {
                    let current = partial.content
                    if current.count > previous.count, current.hasPrefix(previous) {
                        let delta = String(current.dropFirst(previous.count))
                        onDelta(delta)
                    } else if current != previous {
                        // Snapshot diverged slightly; emit remaining suffix if any
                        onDelta(current)
                    }
                    previous = current
                }
                let trimmed = previous.trimmingCharacters(in: .whitespacesAndNewlines)
                return trimmed.isEmpty ? nil : trimmed
            } catch {
                lastStatusMessage = "Apple Intelligence stream error: \(error.localizedDescription)"
                return nil
            }
        }
        #endif
        return nil
    }

    // MARK: - Local Ollama Client (http://127.0.0.1:11434)

    /// Probes the local Ollama daemon (`GET /api/tags`) and refreshes available installed models.
    @discardableResult
    func refreshOllamaStatus() async -> Bool {
        guard let url = URL(string: "\(ollamaEndpoint)/api/tags") else {
            ollamaReachable = false
            ollamaModels = []
            return false
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 2.0

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                ollamaReachable = false
                ollamaModels = []
                return false
            }
            struct TagsResponse: Decodable {
                struct Model: Decodable { let name: String }
                let models: [Model]
            }
            let decoded = try JSONDecoder().decode(TagsResponse.self, from: data)
            let names = decoded.models.map(\.name)
            ollamaReachable = true
            ollamaModels = names
            lastStatusMessage = names.isEmpty ? "Connected (no models pulled)" : "Connected (\(names.count) local models)"
            return true
        } catch {
            ollamaReachable = false
            ollamaModels = []
            lastStatusMessage = "Ollama not running at \(ollamaEndpoint)"
            return false
        }
    }

    private func generateWithOllama(systemPrompt: String, userPrompt: String) async -> String? {
        guard let url = URL(string: "\(ollamaEndpoint)/api/chat") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60.0

        let payload: [String: Any] = [
            "model": ollamaModel,
            "stream": false,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            struct ChatResponse: Decodable {
                struct Message: Decodable { let content: String }
                let message: Message?
            }
            let decoded = try JSONDecoder().decode(ChatResponse.self, from: data)
            let text = decoded.message?.content.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return text.isEmpty ? nil : text
        } catch {
            lastStatusMessage = "Ollama error: \(error.localizedDescription)"
            return nil
        }
    }

    private func streamWithOllama(
        systemPrompt: String,
        userPrompt: String,
        onDelta: @escaping (String) -> Void
    ) async -> String? {
        guard let url = URL(string: "\(ollamaEndpoint)/api/chat") else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 90.0

        let payload: [String: Any] = [
            "model": ollamaModel,
            "stream": true,
            "messages": [
                ["role": "system", "content": systemPrompt],
                ["role": "user", "content": userPrompt]
            ]
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }
        request.httpBody = body

        do {
            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }

            struct StreamChunk: Decodable {
                struct Message: Decodable { let content: String }
                let message: Message?
                let done: Bool?
            }

            var accumulated = ""
            for try await line in bytes.lines {
                guard let lineData = line.data(using: .utf8),
                      let chunk = try? JSONDecoder().decode(StreamChunk.self, from: lineData) else { continue }
                if let content = chunk.message?.content, !content.isEmpty {
                    accumulated += content
                    onDelta(content)
                }
                if chunk.done == true { break }
            }
            let trimmed = accumulated.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        } catch {
            lastStatusMessage = "Ollama stream error: \(error.localizedDescription)"
            return nil
        }
    }
}
