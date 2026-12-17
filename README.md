# WhispNotes

[![Platform](https://img.shields.io/badge/platform-macOS%2014.0%2B-blue.svg)](https://apple.com)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange.svg)](https://swift.org)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
[![CI](https://github.com/GIlbertoRCP/whispNotes/actions/workflows/ci.yml/badge.svg)](https://github.com/GIlbertoRCP/whispNotes/actions/workflows/ci.yml)

**WhispNotes** is a pure native macOS application for Markdown note-taking with integrated on-device audio transcription and local AI study tools. Designed for privacy and offline usage, all note data, speech processing, and AI generation remain 100% local to your machine with **zero cloud uploads**.

---

## Quick Download & Direct Installation (No Terminal Required)

1. Download **`WhispNotes-1.8.0.dmg`** from the latest [GitHub Releases](https://github.com/GIlbertoRCP/whispNotes/releases).
2. Double-click **`WhispNotes-1.8.0.dmg`** to open the installer.
3. Drag **`WhispNotes.app`** into your **`Applications`** folder.
4. Launch **WhispNotes** directly from Applications or Spotlight (`⌘Space`)!

> **Zero terminal setup required.** Built-in Apple Speech transcription and On-Device NLP work out of the box; optional `whisper.cpp` GGML models can be managed in **Settings**, and Apple Intelligence (macOS 26+) or a local Ollama runtime are detected automatically.

---

## Interface Preview

### Main Interface: Split Editor, Time-Synced Transcript & Audio Player
![WhispNotes Main Interface](assets/main_interface.webp)

### Spotlight Command Palette (⌘K)
![WhispNotes Command Palette](assets/command_palette.webp)

### Interactive Knowledge Graph Canvas (⌘G)
![WhispNotes Knowledge Graph](assets/knowledge_graph.webp)

---

## Key Features

- **Intelligent Paste Formatting & Structure Reconstruction**:
  - Automatically parses rich web copies and HTML tables into GitHub-flavored Markdown tables.
  - Converts KaTeX math elements into standard `$math$` syntax notation.
  - Plain-text heuristic formatting: unglues concatenated headings, restores bullet hierarchies, and converts flattened text into clean pipe tables.
  - Native shortcuts: `⌘V` (Smart Paste with toast notification), `⌥⇧⌘V` (Raw Plain Text Paste), and `⌥⌘F` (Format & Beautify Note) with full Undo (`⌘Z`) support.
- **Obsidian-Style Global GUI Zoom**:
  - Seamless proportional UI scaling from `0.70x` to `1.80x` (10% increments) with `⌘+` / `⌘=` (Zoom In), `⌘-` (Zoom Out), and `⌘0` (Reset to 100%).
  - Floating glassmorphic HUD pill displaying active zoom percentage, with persistent state across app launches.
- **Three-Pane Split View & Typography**:
  - Navigate notes via the hierarchical folder & tag sidebar, write in the live-rendered Markdown editor with word-level multiline wrapping, and view time-synced transcripts in the right panel.
  - Beautiful zebra-striped Markdown tables, inline math formulas (`$formula$`), wiki-links, and syntax highlighting.
- **Interactive Knowledge Graph Canvas (`⌘G`)**:
  - Force-directed visual node graph of note connections with draggable node physics, blueprint grid canvas, zoom/pan controls, and search filtering.
- **Quick Record from Anywhere**:
  - Start or stop a recording with the global shortcut `⌃⌥⌘R` or the menu bar icon, without leaving your call. The icon shows the elapsed time while recording.
  - Recordings always land in the note they were started in, even if you switch notes mid-meeting.
- **Editor Preferences**:
  - Choose the default view (Edit, Split or Preview) and the reading width (Narrow, Standard, Wide or Full Width) in Settings › Editor.
- **On-Device Speech-to-Text (Apple Speech + `whisper.cpp`)**:
  - Built-in 100% offline Apple Speech Recognition with automatic 45-second chunking for full-length lectures and configurable language/speaker templates.
  - Optional local `whisper.cpp` (`whisper-cli`) engine with one-click GGML model management in Settings.
  - Time-synced transcript panel with speaker renaming, active auto-scrolling, and cursor-aware blockquote insertion (`> "quote" [01:23](play://83)`).
- **Interactive 88-Bar Audio Waveform Seeker**:
  - Compact 54pt player bar with high-resolution waveform, live hover-scrub timestamp preview, timeline flags, and playback speeds (`1×`, `1.25×`, `1.5×`, `2×`).
- **Native PowerPoint (`.pptx`) & PDF Presentation Support**:
  - Zero external dependencies: native OpenXML slide parsing and presenter notes extraction.
  - Interactive 16:9 widescreen presentation canvas with slide navigation, slide counter, jump-to-slide popover, and one-click slide citations.
- **Multi-Tier Local AI Study Assistant**:
  - Runs 100% locally via **Apple Intelligence (`FoundationModels` on macOS 26+)**, an optional **Local Ollama** runtime (`gemma3`, `llama3.2`, etc.), or the instant built-in **On-Device NLP** engine (0 MB download).
  - Extract key takeaways, detect action items, generate study flashcards, and run streaming Q&A grounded in your note, transcript, and attached PDF/slides.
- **Command Palette & Quick Switcher (`⌘K`)**:
  - Instant search across notes, folders, transcripts, and built-in workspace commands (`>`).
- **Real-Time Release & Update Status**:
  - Live version checks in Settings displaying update availability, release notes, and direct DMG download links.
- **Multi-Format Note Export Suite**:
  - Export notes with customizable typography and formatting to Markdown, HTML, PDF, and Plain Text.
- **Curated Editorial Theme Engine**:
  - Switch between 4 deeply crafted Dark & Light macOS atmospheres — **Editorial**, **Studio**, **Botanical**, and **Nocturne** — each with its own surface palette, ink typography ramp, editor caret, Markdown syntax markers, and code block highlighting theme.
- **Trash Bin Retention & Data Safety**:
  - Notes move to the Trash first, restore to their original folder, and can be deleted permanently from there (undoable with ⌘Z).

---

## System Requirements

- macOS 14.0 (Sonoma) or higher
- Apple Silicon (M1/M2/M3/M4) or Intel Mac

---

## Building from Source (For Developers)

To build and run the executable locally using Swift Package Manager:

```bash
swift build
swift run
```

### Running Unit Tests

To run the automated SPM unit test suite:

```bash
swift test
```

### Packaging `.app` Bundle & DMG Installer

To compile, code-sign, and package the application into a standalone macOS `.app` bundle and compressed `.dmg` disk image:

```bash
./scripts/build_app.sh
```

This script compiles the release binary, generates `AppIcon.icns` from `assets/AppIcon-1024.png`, code-signs the bundle, and outputs:
- `build/WhispNotes.app` (signed macOS application bundle)
- `build/WhispNotes-1.8.0.dmg` (installer image with Applications drag-and-drop link)

---

## Project Architecture

- `Package.swift`: SPM package manifest specifying macOS targets, dependencies, and test targets.
- `Sources/App/`: Main application lifecycle, window management, and menu commands (`WhispNotesApp.swift`).
- `Sources/Models/`: Data structures for Notes, Transcripts, Themes, Models, Export configurations, and Graph Canvas nodes.
- `Sources/Services/`: Data persistence (`NotesDataManager`), speech transcription (`LocalSpeechTranscriber`), local AI providers (`LocalLLMProvider`, `GemmaLocalEngine`), editor bridge & Markdown highlighter, Smart Paste, PPTX parsing, and zoom management.
- `Sources/ViewModels/`: Reactive audio recorder & player view models.
- `Sources/Views/`: Modular SwiftUI components (Sidebar, Split Editor, Audio Player Bar, Graph Canvas, Command Palette, PPTX / PDF Viewer, AI Study Assistant, Settings).
- `Tests/swift-whispnotesTests/`: Automated unit test suite covering Note serialization, Smart Paste heuristics, Exporter, and Wiki-Link parsing.
- `scripts/build_app.sh`: Automated build script to package `.app` bundle and compressed `.dmg` installer.
- `.github/workflows/`: CI/CD workflows for automated building, testing, and GitHub Release asset publishing.

---

## Local Storage Location

Application settings, models, and notes are stored locally as JSON in:

`~/Library/Application Support/com.whispnotes.app/`
*(Or under `~/Library/Containers/com.whispnotes.app/Data/Library/Application Support/com.whispnotes.app/` when running sandboxed)*

---

## License & Contributing

WhispNotes is licensed under the [MIT License](LICENSE).
Contributions are welcome! Please check out [CONTRIBUTING.md](CONTRIBUTING.md) for guidelines on code architecture, pull requests, and development setup.
