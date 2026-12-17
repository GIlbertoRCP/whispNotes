# Contributing to WhispNotes

Thank you for your interest in contributing to **WhispNotes**! We welcome bug reports, feature requests, documentation improvements, and code contributions.

---

## Technical Stack & Requirements

- **Platform**: macOS 14.0 (Sonoma) or higher
- **Language**: Swift 5.9+ / Xcode 15.4+
- **UI Framework**: SwiftUI & AppKit
- **Package Manager**: Swift Package Manager (`Package.swift`)
- **Frameworks**: AVFoundation, Speech, PDFKit, NaturalLanguage, FoundationModels (macOS 26+)

---

## Development Setup

1. **Clone the Repository**:
   ```bash
   git clone https://github.com/GIlbertoRCP/whispNotes.git
   cd whispNotes
   ```

2. **Build the Debug Binary**:
   ```bash
   swift build
   ```

3. **Run Unit Tests**:
   ```bash
   swift test
   ```

4. **Run the App Locally**:
   ```bash
   swift run
   ```

5. **Package macOS `.app` Bundle & `.dmg` Installer**:
   ```bash
   ./scripts/build_app.sh
   ```
   *(Automatically reads the version from `Info.plist` and generates `AppIcon.icns` from `assets/AppIcon-1024.png`. Pass a version argument like `./scripts/build_app.sh 1.8.0` to override, or `--no-dmg` to skip DMG creation.)*

---

## Code Conventions & Architecture

- **100% Local & Privacy-First**: All note storage, transcription, and AI inference remain local on-device. Do not introduce cloud telemetry or external API dependencies.
- **Zero External SPM Dependencies**: Keep `Package.swift` dependency-free using native Apple frameworks (with optional local CLI integrations such as `whisper-cli` and Ollama).
- **Project Structure**:
  - `Sources/App/`: Application lifecycle, window management, and menu commands (`WhispNotesApp.swift`).
  - `Sources/Models/`: Data structures (`NoteItem`, `TranscriptSegment`, `ThemeDefinition`, `DesignTokens`, `GraphModels`).
  - `Sources/Services/`: Persistence (`NotesDataManager`), transcription (`LocalSpeechTranscriber`), local AI (`LocalLLMProvider`, `GemmaLocalEngine`), editor helpers (`EditorBridge`, `MarkdownSyntaxHighlighter`), and exporters (`NoteExporter`).
  - `Sources/ViewModels/`: Reactive audio recorder and player view models.
  - `Sources/Views/`: Modular SwiftUI & AppKit components.
  - `Tests/swift-whispnotesTests/`: Automated unit test suite.

---

## Pull Request Guidelines

1. Fork the repository and create a feature branch (`git checkout -b feature/your-feature-name`).
2. Add or update unit tests in `Tests/swift-whispnotesTests/` for new models, parsers, or services.
3. Verify a clean, warning-free build and test pass:
   ```bash
   swift test && swift build -c release
   ```
4. Open a Pull Request targeting `main` with a clear summary of your changes.
