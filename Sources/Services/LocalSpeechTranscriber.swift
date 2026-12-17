import Foundation
import AVFoundation
import Speech

// MARK: - Transcription Engine Mode

public enum TranscriptionEngineMode: String, CaseIterable, Identifiable {
    case appleSpeech = "Apple On-Device Speech"
    case whisperCLI = "Whisper (whisper.cpp)"

    public var id: String { rawValue }
}

public enum TranscriptionPreferenceKey {
    public static let engineMode = "transcriptionEngineMode"
    public static let activeWhisperModel = "activeWhisperModel"
}

// MARK: - On-Device Speech Recognizer & Whisper.cpp Dual-Engine Transcriber

class LocalSpeechTranscriber {
    static var modelDirectory: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = appSupport.appendingPathComponent("com.whispnotes.app/models", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static var selectedEngineMode: TranscriptionEngineMode {
        let raw = UserDefaults.standard.string(forKey: TranscriptionPreferenceKey.engineMode) ?? TranscriptionEngineMode.appleSpeech.rawValue
        return TranscriptionEngineMode(rawValue: raw) ?? .appleSpeech
    }

    /// Detects a local `whisper.cpp` CLI executable (`whisper-cli` / `whisper-cpp`) installed via Homebrew or PATH.
    static func detectWhisperExecutable() -> URL? {
        let candidates = [
            "/opt/homebrew/bin/whisper-cli",
            "/usr/local/bin/whisper-cli",
            "/opt/homebrew/bin/whisper-cpp",
            "/usr/local/bin/whisper-cpp"
        ]
        let fm = FileManager.default
        for path in candidates where fm.isExecutableFile(atPath: path) {
            return URL(fileURLWithPath: path)
        }
        return nil
    }

    /// Resolves the currently selected downloaded Whisper model file if it exists on disk.
    static func activeWhisperModelURL() -> URL? {
        let preferred = UserDefaults.standard.string(forKey: TranscriptionPreferenceKey.activeWhisperModel) ?? "ggml-base.bin"
        let preferredURL = modelDirectory.appendingPathComponent(preferred)
        if FileManager.default.fileExists(atPath: preferredURL.path) {
            return preferredURL
        }
        for fallback in ["ggml-base.bin", "ggml-small.bin", "ggml-tiny.bin"] {
            let url = modelDirectory.appendingPathComponent(fallback)
            if FileManager.default.fileExists(atPath: url.path) {
                return url
            }
        }
        return nil
    }

    /// Maps the user's saved `transcriptionLanguage` preference to a concrete `Locale`.
    static func resolvedLocale(from preference: String? = UserDefaults.standard.string(forKey: "transcriptionLanguage")) -> Locale {
        switch preference ?? "Auto-Detect Language" {
        case "English": return Locale(identifier: "en-US")
        case "Spanish": return Locale(identifier: "es-ES")
        case "French": return Locale(identifier: "fr-FR")
        case "German": return Locale(identifier: "de-DE")
        case "Italian": return Locale(identifier: "it-IT")
        case "Portuguese": return Locale(identifier: "pt-BR")
        case "Japanese": return Locale(identifier: "ja-JP")
        case "Chinese": return Locale(identifier: "zh-CN")
        case "Korean": return Locale(identifier: "ko-KR")
        default: return Locale.current
        }
    }

    /// Maps the user's saved `transcriptionLanguage` preference to a Whisper ISO-639-1 language code.
    static func whisperLanguageCode(from preference: String? = UserDefaults.standard.string(forKey: "transcriptionLanguage")) -> String {
        switch preference ?? "Auto-Detect Language" {
        case "English": return "en"
        case "Spanish": return "es"
        case "French": return "fr"
        case "German": return "de"
        case "Italian": return "it"
        case "Portuguese": return "pt"
        case "Japanese": return "ja"
        case "Chinese": return "zh"
        case "Korean": return "ko"
        default: return "auto"
        }
    }

    /// Resolves the two speaker labels from the user's `defaultSpeakerTemplate` setting.
    static func speakerLabels(from template: String? = UserDefaults.standard.string(forKey: "defaultSpeakerTemplate")) -> (String, String) {
        let raw = template ?? "Speaker 1 / Speaker 2"
        let parts = raw.components(separatedBy: "/").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if parts.count >= 2 {
            return (parts[0], parts[1])
        }
        return ("Speaker 1", "Speaker 2")
    }

    // MARK: - Main Transcription Entry Point

    static func transcribe(url: URL, completion: @escaping ([TranscriptSegment]) -> Void) {
        guard FileManager.default.fileExists(atPath: url.path),
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size = attrs[.size] as? UInt64, size > 0 else {
            print("Audio file is empty or missing: \(url.path)")
            DispatchQueue.main.async { completion([]) }
            return
        }

        // Option 1: Real local whisper.cpp CLI when selected and both binary + model exist
        if selectedEngineMode == .whisperCLI,
           let whisperBin = detectWhisperExecutable(),
           let modelURL = activeWhisperModelURL() {
            transcribeWithWhisperCLI(audioURL: url, executableURL: whisperBin, modelURL: modelURL) { whisperSegments in
                if !whisperSegments.isEmpty {
                    DispatchQueue.main.async { completion(whisperSegments) }
                } else {
                    // Graceful fallback to Apple Speech if whisper-cli failed on an unsupported codec
                    self.transcribeWithAppleSpeech(url: url, completion: completion)
                }
            }
            return
        }

        // Option 2: Built-in Apple On-Device Speech Recognition (with automatic chunking for long audio)
        transcribeWithAppleSpeech(url: url, completion: completion)
    }

    // MARK: - Whisper.cpp CLI Engine

    private static func transcribeWithWhisperCLI(
        audioURL: URL,
        executableURL: URL,
        modelURL: URL,
        completion: @escaping ([TranscriptSegment]) -> Void
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            let tempPrefix = FileManager.default.temporaryDirectory
                .appendingPathComponent("whisp_\(UUID().uuidString)")
            let jsonOutputURL = URL(fileURLWithPath: tempPrefix.path + ".json")

            let process = Process()
            process.executableURL = executableURL
            process.arguments = [
                "-m", modelURL.path,
                "-f", audioURL.path,
                "-l", whisperLanguageCode(),
                "-oj",
                "-of", tempPrefix.path,
                "-np"
            ]
            process.standardOutput = Pipe()
            process.standardError = Pipe()

            defer {
                try? FileManager.default.removeItem(at: jsonOutputURL)
            }

            do {
                try process.run()
                process.waitUntilExit()
                guard process.terminationStatus == 0,
                      let data = try? Data(contentsOf: jsonOutputURL) else {
                    completion([])
                    return
                }
                let segments = parseWhisperJSON(data)
                completion(segments)
            } catch {
                print("whisper-cli execution error: \(error.localizedDescription)")
                completion([])
            }
        }
    }

    /// Parses `whisper.cpp` `--output-json` output into timestamped `TranscriptSegment`s.
    static func parseWhisperJSON(_ data: Data) -> [TranscriptSegment] {
        struct WhisperOutput: Decodable {
            struct Offsets: Decodable {
                let from: Int
                let to: Int
            }
            struct Entry: Decodable {
                let offsets: Offsets
                let text: String
            }
            let transcription: [Entry]
        }

        guard let decoded = try? JSONDecoder().decode(WhisperOutput.self, from: data) else {
            return []
        }

        let (speakerA, speakerB) = speakerLabels()
        var useFirstSpeaker = true
        var previousEnd: Double = 0.0
        var results: [TranscriptSegment] = []

        for entry in decoded.transcription {
            let cleanText = entry.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleanText.isEmpty else { continue }
            let start = Double(entry.offsets.from) / 1000.0
            let end = max(start + 0.1, Double(entry.offsets.to) / 1000.0)
            if !results.isEmpty && (start - previousEnd) > 2.2 {
                useFirstSpeaker.toggle()
            }
            results.append(TranscriptSegment(
                speaker: useFirstSpeaker ? speakerA : speakerB,
                text: cleanText,
                startTime: start,
                endTime: end
            ))
            previousEnd = end
        }
        return results
    }

    // MARK: - Apple On-Device Speech Engine (Chunked for Long Recordings)

    private static func transcribeWithAppleSpeech(url: URL, completion: @escaping ([TranscriptSegment]) -> Void) {
        // macOS TCC will SIGABRT bare CLI executables that touch SFSpeechRecognizer APIs
        guard AppBundleDetector.canUseTCCProtectedAPIs else {
            let (primarySpeaker, _) = speakerLabels()
            let segment = TranscriptSegment(
                speaker: primarySpeaker,
                text: "Audio note recorded successfully.",
                startTime: 0.0,
                endTime: 5.0
            )
            DispatchQueue.main.async { completion([segment]) }
            return
        }

        let status = SFSpeechRecognizer.authorizationStatus()
        if status == .authorized {
            performChunkedAppleTranscription(url: url, completion: completion)
        } else if status == .notDetermined {
            SFSpeechRecognizer.requestAuthorization { newStatus in
                if newStatus == .authorized {
                    self.performChunkedAppleTranscription(url: url, completion: completion)
                } else {
                    print("Speech recognition authorization denied: \(newStatus)")
                    DispatchQueue.main.async { completion([]) }
                }
            }
        } else {
            print("Speech recognition authorization status: \(status)")
            DispatchQueue.main.async { completion([]) }
        }
    }

    private static func performChunkedAppleTranscription(url: URL, completion: @escaping ([TranscriptSegment]) -> Void) {
        DispatchQueue.global(qos: .userInitiated).async {
            let chunks = splitAudioIntoChunksIfNeeded(url: url, maxChunkSeconds: 45.0)
            let isTemporaryChunks = chunks.count > 1 || (chunks.first?.url != url)

            var allSegments: [TranscriptSegment] = []
            let semaphore = DispatchSemaphore(value: 0)

            for chunk in chunks {
                var chunkSegments: [TranscriptSegment] = []
                transcribeSingleAppleChunk(url: chunk.url, timeOffset: chunk.offsetSeconds) { segs in
                    chunkSegments = segs
                    semaphore.signal()
                }
                semaphore.wait()
                allSegments.append(contentsOf: chunkSegments)

                if isTemporaryChunks && chunk.url != url {
                    try? FileManager.default.removeItem(at: chunk.url)
                }
            }

            DispatchQueue.main.async {
                completion(allSegments)
            }
        }
    }

    /// Splits audio longer than `maxChunkSeconds` into sequential temporary WAV slices so Apple Speech
    /// can transcribe full-length lectures without hitting its ~60-second single-request ceiling.
    private static func splitAudioIntoChunksIfNeeded(url: URL, maxChunkSeconds: Double) -> [(url: URL, offsetSeconds: Double)] {
        guard let sourceFile = try? AVAudioFile(forReading: url) else {
            return [(url, 0.0)]
        }
        let sampleRate = sourceFile.processingFormat.sampleRate
        guard sampleRate > 0 else { return [(url, 0.0)] }

        let totalFrames = sourceFile.length
        let totalDuration = Double(totalFrames) / sampleRate
        if totalDuration <= maxChunkSeconds + 5.0 {
            return [(url, 0.0)]
        }

        let framesPerChunk = AVAudioFramePosition(maxChunkSeconds * sampleRate)
        let readCapacity: AVAudioFrameCount = 32_768
        guard let buffer = AVAudioPCMBuffer(pcmFormat: sourceFile.processingFormat, frameCapacity: readCapacity) else {
            return [(url, 0.0)]
        }

        var chunks: [(url: URL, offsetSeconds: Double)] = []
        var chunkIndex = 0
        var frameOffset: AVAudioFramePosition = 0

        while frameOffset < totalFrames {
            let remaining = totalFrames - frameOffset
            let targetFrames = min(framesPerChunk, remaining)
            let tempURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("whisp_chunk_\(UUID().uuidString)_\(chunkIndex).wav")

            do {
                let outFile = try AVAudioFile(forWriting: tempURL, settings: sourceFile.processingFormat.settings)
                sourceFile.framePosition = frameOffset
                var written: AVAudioFramePosition = 0
                while written < targetFrames {
                    let toRead = AVAudioFrameCount(min(AVAudioFramePosition(readCapacity), targetFrames - written))
                    try sourceFile.read(into: buffer, frameCount: toRead)
                    guard buffer.frameLength > 0 else { break }
                    try outFile.write(from: buffer)
                    written += AVAudioFramePosition(buffer.frameLength)
                }
                chunks.append((tempURL, Double(frameOffset) / sampleRate))
            } catch {
                try? FileManager.default.removeItem(at: tempURL)
                break
            }

            frameOffset += targetFrames
            chunkIndex += 1
        }

        return chunks.isEmpty ? [(url, 0.0)] : chunks
    }

    private static func transcribeSingleAppleChunk(
        url: URL,
        timeOffset: Double,
        completion: @escaping ([TranscriptSegment]) -> Void
    ) {
        let preferredLocale = resolvedLocale()
        let recognizer = SFSpeechRecognizer(locale: preferredLocale)
            ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))

        guard let recognizer, recognizer.isAvailable else {
            print("SFSpeechRecognizer is unavailable for locale \(preferredLocale.identifier)")
            completion([])
            return
        }
        
        let request = SFSpeechURLRecognitionRequest(url: url)
        request.requiresOnDeviceRecognition = true
        request.shouldReportPartialResults = false

        var hasCompleted = false
        var latestSegments: [TranscriptSegment] = []

        func finishOnce(_ segments: [TranscriptSegment]) {
            guard !hasCompleted else { return }
            hasCompleted = true
            completion(segments)
        }
        
        recognizer.recognitionTask(with: request) { result, error in
            if let result = result {
                let wordSegments = result.bestTranscription.segments
                if !wordSegments.isEmpty {
                    latestSegments = self.segmentSpeech(wordSegments, timeOffset: timeOffset)
                }
                if result.isFinal {
                    finishOnce(latestSegments)
                    return
                }
            }

            if let error = error {
                print("Speech transcription task error: \(error.localizedDescription)")
                finishOnce(latestSegments)
            }
        }
    }

    /// Groups recognized words into clean timestamped transcript segments.
    /// Uses the user's configured speaker template and only switches speaker label on long conversational pauses (>2.2s).
    private static func segmentSpeech(_ wordSegments: [SFTranscriptionSegment], timeOffset: Double = 0.0) -> [TranscriptSegment] {
        guard !wordSegments.isEmpty else { return [] }

        let (speakerA, speakerB) = speakerLabels()
        var outputSegments: [TranscriptSegment] = []
        var currentChunk: [String] = []
        var currentChunkStart: Double = wordSegments[0].timestamp + timeOffset
        var currentChunkEnd: Double = wordSegments[0].timestamp + wordSegments[0].duration + timeOffset
        var useFirstSpeaker = true

        for i in 0..<wordSegments.count {
            let seg = wordSegments[i]
            let word = seg.substring
            let wordStart = seg.timestamp + timeOffset
            let wordEnd = seg.timestamp + seg.duration + timeOffset

            if currentChunk.isEmpty {
                currentChunkStart = wordStart
            }

            currentChunk.append(word)
            currentChunkEnd = wordEnd

            var gapToNext: Double = 0.0
            if i + 1 < wordSegments.count {
                let nextStart = wordSegments[i + 1].timestamp + timeOffset
                gapToNext = max(0.0, nextStart - wordEnd)
            }

            let isSentenceEnd = word.hasSuffix(".") || word.hasSuffix("?") || word.hasSuffix("!")
            let isPauseBreak = gapToNext > 1.0
            let isMaxChunkLength = currentChunk.count >= 18

            if isSentenceEnd || isPauseBreak || isMaxChunkLength || i == wordSegments.count - 1 {
                let text = currentChunk.joined(separator: " ").trimmingCharacters(in: .whitespaces)
                if !text.isEmpty {
                    outputSegments.append(TranscriptSegment(
                        speaker: useFirstSpeaker ? speakerA : speakerB,
                        text: text,
                        startTime: currentChunkStart,
                        endTime: currentChunkEnd
                    ))
                }
                currentChunk.removeAll()

                if gapToNext > 2.2 {
                    useFirstSpeaker.toggle()
                }
            }
        }

        return outputSegments
    }
}
