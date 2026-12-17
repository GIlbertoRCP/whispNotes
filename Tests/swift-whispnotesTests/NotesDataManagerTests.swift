import XCTest
@testable import WhispNotesLibrary

final class NotesDataManagerTests: XCTestCase {
    
    func testWordAndCharCountCalculation() {
        let text = "Hello world! This is WhispNotes.\nSecond line with words."
        let (words, chars) = calculateWordAndCharCount(text)
        
        XCTAssertEqual(words, 9)
        XCTAssertGreaterThan(chars, 30)
    }
    
    func testEmptyTextWordCount() {
        let (words, chars) = calculateWordAndCharCount("   \n  ")
        XCTAssertEqual(words, 0)
        XCTAssertEqual(chars, 0)
    }
    
    func testFormatTimeHelper() {
        XCTAssertEqual(formatTime(0.0), "00:00")
        XCTAssertEqual(formatTime(65.0), "01:05")
        XCTAssertEqual(formatTime(3605.0), "60:05")
    }

    func testNoteItemPDFAndAttachmentEncodingDecoding() throws {
        let noteId = UUID()
        let attachment = NoteAttachment(
            fileName: "lecture_slides.pdf",
            relativePath: "\(noteId.uuidString.prefix(8))_lecture_slides.pdf",
            fileType: "pdf",
            fileSize: 102400
        )
        let note = NoteItem(
            id: noteId,
            title: "Calculus Lecture 1",
            folder: "Math",
            content: "# Calculus\n\nIntegrals and Derivatives",
            timestamp: Date(),
            audioPath: "audio_1.m4a",
            transcript: [],
            isStandalone: true,
            bookmarks: [],
            pdfPath: attachment.relativePath,
            attachments: [attachment]
        )
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(note)
        
        let decoder = JSONDecoder()
        let decodedNote = try decoder.decode(NoteItem.self, from: data)
        
        XCTAssertEqual(decodedNote.id, noteId)
        XCTAssertEqual(decodedNote.title, "Calculus Lecture 1")
        XCTAssertEqual(decodedNote.pdfPath, attachment.relativePath)
        XCTAssertEqual(decodedNote.attachments.count, 1)
        XCTAssertEqual(decodedNote.attachments.first?.fileName, "lecture_slides.pdf")
    }

    func testNotesDataManagerAttachmentResolution() {
        let manager = NotesDataManager.shared
        let dummyName = "test_non_existent_\(UUID().uuidString).pdf"
        let resolved = manager.resolveAttachmentURL(dummyName)
        XCTAssertNil(resolved)
    }

    func testCleanupOrphanedAttachments() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("whisp_orphan_test_\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let keptAudio = tempDir.appendingPathComponent("kept_audio.wav")
        let keptImage = tempDir.appendingPathComponent("kept_image.png")
        let orphanFile = tempDir.appendingPathComponent("orphan_old.pdf")

        try Data("a".utf8).write(to: keptAudio)
        try Data("i".utf8).write(to: keptImage)
        try Data("o".utf8).write(to: orphanFile)

        let note = NoteItem(
            title: "Active Note",
            folder: "General",
            content: "Here is an image ![img](attachment:kept_image.png)",
            timestamp: Date(),
            audioPath: "kept_audio.wav",
            transcript: [],
            isStandalone: false
        )

        let removed = NotesDataManager.shared.cleanupOrphanedAttachments(keeping: [note], in: tempDir)
        XCTAssertEqual(removed, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: keptAudio.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: keptImage.path))
        XCTAssertFalse(FileManager.default.fileExists(atPath: orphanFile.path))
    }
}
