import XCTest
@testable import WhispNotesLibrary

final class TranscriptTests: XCTestCase {
    
    func testTranscriptSegmentCreation() {
        let segment = TranscriptSegment(
            speaker: "Speaker 1",
            text: "Welcome to class.",
            startTime: 0.0,
            endTime: 2.4
        )
        
        XCTAssertEqual(segment.speaker, "Speaker 1")
        XCTAssertEqual(segment.text, "Welcome to class.")
        XCTAssertEqual(segment.startTime, 0.0)
        XCTAssertEqual(segment.endTime, 2.4)
    }
    
    func testMarkdownBlockParsing() {
        let markdown = """
        # Header Line
        Normal paragraph
        
        | Col 1 | Col 2 |
        | --- | --- |
        | Val 1 | Val 2 |
        
        ```swift
        print("hello")
        ```
        """
        
        let blocks = parseMarkdownBlocks(markdown)
        XCTAssertGreaterThanOrEqual(blocks.count, 4)
        
        var foundCode = false
        var foundTable = false
        
        for block in blocks {
            switch block {
            case .code(let lang, let str):
                XCTAssertEqual(lang, "swift")
                XCTAssertTrue(str.contains("print(\"hello\")"))
                foundCode = true
            case .table(let lines):
                XCTAssertEqual(lines.count, 3)
                foundTable = true
            default:
                break
            }
        }
        
        XCTAssertTrue(foundCode)
        XCTAssertTrue(foundTable)
    }

    func testSpeechTranscriberLocaleAndSpeakerTemplateResolution() {
        XCTAssertEqual(LocalSpeechTranscriber.resolvedLocale(from: "Spanish").identifier, "es-ES")
        XCTAssertEqual(LocalSpeechTranscriber.resolvedLocale(from: "Japanese").identifier, "ja-JP")
        XCTAssertEqual(LocalSpeechTranscriber.resolvedLocale(from: "English").identifier, "en-US")

        let (a, b) = LocalSpeechTranscriber.speakerLabels(from: "Professor / Student")
        XCTAssertEqual(a, "Professor")
        XCTAssertEqual(b, "Student")

        let (fallbackA, fallbackB) = LocalSpeechTranscriber.speakerLabels(from: "Invalid")
        XCTAssertEqual(fallbackA, "Speaker 1")
        XCTAssertEqual(fallbackB, "Speaker 2")

        XCTAssertEqual(LocalSpeechTranscriber.whisperLanguageCode(from: "Auto-Detect Language"), "auto")
        XCTAssertEqual(LocalSpeechTranscriber.whisperLanguageCode(from: "French"), "fr")
        XCTAssertEqual(LocalSpeechTranscriber.whisperLanguageCode(from: "Korean"), "ko")
    }

    func testWhisperJSONParsing() {
        let sampleJSON = """
        {
          "transcription": [
            { "offsets": { "from": 0, "to": 1800 }, "text": " Hello everyone." },
            { "offsets": { "from": 5000, "to": 7200 }, "text": " Welcome to the lecture." }
          ]
        }
        """.data(using: .utf8)!

        let segments = LocalSpeechTranscriber.parseWhisperJSON(sampleJSON)
        XCTAssertEqual(segments.count, 2)
        XCTAssertEqual(segments[0].text, "Hello everyone.")
        XCTAssertEqual(segments[0].startTime, 0.0, accuracy: 0.01)
        XCTAssertEqual(segments[0].endTime, 1.8, accuracy: 0.01)
        XCTAssertEqual(segments[1].text, "Welcome to the lecture.")
        XCTAssertEqual(segments[1].startTime, 5.0, accuracy: 0.01)
        XCTAssertNotEqual(segments[0].speaker, segments[1].speaker)
    }
}
