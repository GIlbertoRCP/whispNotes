import SwiftUI
import UniformTypeIdentifiers

// MARK: - Settings Modal View
enum SettingsTab: String, CaseIterable, Identifiable {
    case preferences = "Preferences"
    case typography = "Editor"
    case aiProvider = "AI Provider"
    case cloudSync = "Cloud Sync & Vault"
    case audioDevices = "Audio & Recording"
    case labs = "Experimental Labs"
    case updates = "Updates & About"
    
    var id: String { rawValue }
    
    var iconName: String {
        switch self {
        case .preferences: return "gearshape"
        case .typography: return "character.cursor.ibeam"
        case .aiProvider: return "sparkles"
        case .cloudSync: return "folder.badge.gearshape"
        case .audioDevices: return "mic"
        case .labs: return "flask.fill"
        case .updates: return "arrow.triangle.2.circlepath.circle"
        }
    }
}

struct SettingsModalView: View {
    @Binding var isOpen: Bool
    @Binding var notes: [NoteItem]
    /// The tab shown when Settings opens.
    var initialTab: SettingsTab = .preferences
    
    @AppStorage("isDarkMode") private var isDarkMode = true
    @AppStorage("colorTheme") private var colorTheme = "Classic Minimal"
    @AppStorage("editorFontSize") private var editorFontSize = 14.0
    @AppStorage("editorFontDesign") private var editorFontDesign = "Sans-Serif"
    @AppStorage("defaultSpeakerTemplate") private var defaultSpeakerTemplate = "Speaker 1 / Speaker 2"
    @AppStorage("transcriptionLanguage") private var transcriptionLanguage = "Auto-Detect Language"
    @AppStorage(TranscriptionPreferenceKey.engineMode) private var transcriptionEngineMode = TranscriptionEngineMode.appleSpeech.rawValue
    @AppStorage(TranscriptionPreferenceKey.activeWhisperModel) private var activeWhisperModel = "ggml-base.bin"
    @AppStorage(AIPreferenceKey.backendMode) private var aiBackendMode = AIBackendMode.auto.rawValue
    @AppStorage(AIPreferenceKey.ollamaEndpoint) private var ollamaEndpoint = "http://127.0.0.1:11434"
    @AppStorage(AIPreferenceKey.ollamaModel) private var ollamaModel = "gemma3"
    @AppStorage("enableVimMode") private var enableVimMode = false
    @AppStorage("enableEmacsMode") private var enableEmacsMode = false
    @AppStorage("enableOrgTableAlign") private var enableOrgTableAlign = true
    @AppStorage("enableOrgTaskCycle") private var enableOrgTaskCycle = true
    @AppStorage("enableTypewriterScroll") private var enableTypewriterScroll = false
    
    @State private var showVimHelpSheet = false
    @State private var showEmacsHelpSheet = false
    @State private var selectedTab: SettingsTab = .preferences
    @AppStorage(EditorPreferenceKey.defaultViewMode) private var defaultViewMode: String = EditModeType.split.rawValue
    @AppStorage(EditorPreferenceKey.readingWidth) private var readingWidth: String = ReadingWidth.standard.rawValue
    @AppStorage(QuickRecordPreferenceKey.showInMenuBar) private var quickRecordInMenuBar = true
    @AppStorage(QuickRecordPreferenceKey.globalShortcut) private var quickRecordShortcut = true
    @StateObject private var updater = GitHubReleaseUpdater.shared
    @StateObject private var whisperDownloader = WhisperModelDownloader.shared
    @StateObject private var llmProvider = LocalLLMProvider.shared
    @State private var isTestingOllama = false

    var primaryAccent: Color {
        ThemeColors.primary(colorTheme, isDark: isDarkMode)
    }
    
    private var onPrimaryAccentTextColor: Color {
        Color.onAccent(isDarkMode, themeName: colorTheme)
    }
    
    private var subtitleTextColor: Color {
        isDarkMode ? Color(red: 203/255, green: 213/255, blue: 225/255) : Color(red: 71/255, green: 85/255, blue: 105/255)
    }
    
    private var sectionHeaderTextColor: Color {
        isDarkMode ? Color(red: 148/255, green: 163/255, blue: 184/255) : Color(red: 100/255, green: 116/255, blue: 139/255)
    }
    
    let fontDesigns = ["Monospaced", "Sans-Serif", "Serif"]
    let speakerTemplates = ["Speaker 1 / Speaker 2", "Professor / Student", "Interviewer / Candidate", "Presenter / Audience"]
    let languages = ["Auto-Detect Language", "English", "Spanish", "French", "German", "Italian", "Portuguese", "Japanese", "Chinese", "Korean"]

    var body: some View {
        HStack(spacing: 0) {
            // Left Sidebar
            VStack(alignment: .leading, spacing: 14) {
                // Header
                HStack(spacing: 8) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(primaryAccent)
                        .frame(width: 20)
                    Text("Settings")
                        .font(.headline)
                        .lineLimit(1)
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 4)
                
                // Tabs List
                VStack(spacing: 3) {
                    ForEach(SettingsTab.allCases) { tab in
                        Button(action: { selectedTab = tab }) {
                            HStack(spacing: 9) {
                                Image(systemName: tab.iconName)
                                    .font(.system(size: 13, weight: .medium))
                                    .frame(width: 20)
                                Text(tab.rawValue)
                                    .font(.system(size: 13, weight: selectedTab == tab ? .semibold : .medium))
                                    .lineLimit(1)
                                    .truncationMode(.tail)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(selectedTab == tab ? (isDarkMode ? Color.white.opacity(0.14) : primaryAccent.opacity(0.12)) : Color.clear)
                            .foregroundColor(selectedTab == tab ? (isDarkMode ? .white : primaryAccent) : (isDarkMode ? Color(red: 160/255, green: 174/255, blue: 192/255) : Color(red: 100/255, green: 116/255, blue: 139/255)))
                            .cornerRadius(AppRadius.md)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 18)
            .frame(width: 216)
            .frame(maxHeight: .infinity)
            .background(Color.sidebarBackground(isDarkMode))
            
            Divider()
                .background(Color.subtleBorder(isDarkMode))
            
            // Right Main Content Panel
            VStack(spacing: 0) {
                // Top Content Header
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(headerTitle)
                            .font(.title2)
                            .fontWeight(.bold)
                        Text(headerSubtitle)
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    Spacer()
                    Button(action: { isOpen = false }) {
                        Image(systemName: "xmark")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(20)
                
                Divider()
                    .background(Color.subtleBorder(isDarkMode))
                
                // Tab Content
                ScrollView {
                    VStack(spacing: 16) {
                        switch selectedTab {
                        case .preferences:
                            preferencesTabContent
                        case .typography:
                            typographyTabContent
                        case .aiProvider:
                            aiProviderTabContent
                        case .cloudSync:
                            cloudSyncTabContent
                        case .audioDevices:
                            audioDevicesTabContent
                        case .labs:
                            labsTabContent
                        case .updates:
                            updatesTabContent
                        }
                    }
                    .padding(20)
                }
                
                Divider()
                    .background(Color.subtleBorder(isDarkMode))
                
                // Bottom Action Row
                HStack {
                    Spacer()
                    
                    // Settings apply as you change them, so one button is enough.
                    Button(action: { isOpen = false }) {
                        Text("Done")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(onPrimaryAccentTextColor)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 8)
                            .background(primaryAccent)
                            .cornerRadius(AppRadius.md)
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)
                }
                .padding(14)
            }
            .background(Color.panelBackground(isDarkMode))
        }
        .adaptiveSheetFrame(width: 820, height: 600)
        .preferredColorScheme(isDarkMode ? .dark : .light)
        .sheet(isPresented: $showVimHelpSheet) {
            VimHelpModalView(
                isPresented: $showVimHelpSheet,
                isDark: isDarkMode,
                primaryAccent: primaryAccent
            )
        }
        .sheet(isPresented: $showEmacsHelpSheet) {
            EmacsHelpModalView(
                isPresented: $showEmacsHelpSheet,
                isDark: isDarkMode,
                primaryAccent: primaryAccent
            )
        }
        .onAppear {
            selectedTab = initialTab
            whisperDownloader.checkDownloadedModels()
            Task { await llmProvider.refreshOllamaStatus() }
        }
    }
    
    private var headerTitle: String {
        switch selectedTab {
        case .preferences: return "Preferences & Theme Presets"
        case .typography: return "Editor"
        case .aiProvider: return "Transcription & On-Device Assistant"
        case .cloudSync: return "Vault Storage & Backup"
        case .audioDevices: return "Audio & Recording"
        case .labs: return "Experimental Features & Labs"
        case .updates: return "Software Updates & About"
        }
    }
    
    private var headerSubtitle: String {
        switch selectedTab {
        case .preferences: return "Manage dark mode, theme palettes, and Vim keybindings."
        case .typography: return "How notes open, how wide text runs, and the editor font."
        case .aiProvider: return "100% offline Apple Speech recognition and on-device study tools."
        case .cloudSync: return "Manage vault storage backup and JSON export."
        case .audioDevices: return "Quick Record shortcuts and macOS system audio."
        case .labs: return "Test power-user GNU Emacs modal keybindings, Org-Mode tools, and typewriter scrolling."
        case .updates: return "Check for new versions, changelogs, and manage release updates."
        }
    }
    
    private var preferencesTabContent: some View {
        VStack(spacing: 16) {
            // Card 1: Application Dark Mode
            HStack(spacing: 14) {
                Image(systemName: isDarkMode ? "moon.stars.fill" : "sun.max.fill")
                    .font(.title2)
                    .foregroundColor(primaryAccent)
                    .frame(width: 32)
                
                VStack(alignment: .leading, spacing: 3) {
                    Text("Application Dark Mode")
                        .font(.headline)
                        .fontWeight(.semibold)
                    Text("Toggle between Light theme and high-contrast Dark theme.")
                        .font(.caption)
                        .foregroundColor(subtitleTextColor)
                }
                
                Spacer()
                
                Toggle("", isOn: $isDarkMode)
                    .toggleStyle(.switch)
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            
            // Card 2: Color Theme Presets with Live Swatches
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("COLOR THEME PALETTE")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundColor(sectionHeaderTextColor)
                    
                    Spacer()
                    
                    Text(colorTheme)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(primaryAccent)
                }
                
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    ForEach(AppColorTheme.allCases) { theme in
                        ThemeSwatchButton(
                            theme: theme,
                            isSelected: ThemeLibrary.getDefinition(name: colorTheme, isDark: isDarkMode).name == theme.rawValue,
                            isDark: isDarkMode,
                            onSelect: {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    colorTheme = theme.rawValue
                                }
                            }
                        )
                    }
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            // Card 3: Vim Keybindings & Modal Editing
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    Image(systemName: "keyboard.badge.ellipsis")
                        .font(.title2)
                        .foregroundColor(primaryAccent)
                        .frame(width: 32)
                    
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Vim Keybindings & Modal Editing")
                            .font(.headline)
                            .fontWeight(.semibold)
                        Text("Navigate and edit notes using Vim Normal, Insert, Visual modes, and : command-line shortcuts.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    
                    Spacer()
                    
                    Toggle("", isOn: $enableVimMode)
                        .toggleStyle(.switch)
                }
                
                if enableVimMode {
                    Divider()
                        .background(Color.subtleBorder(isDarkMode))
                    
                    HStack {
                        Text("Includes :w (save), :q (close tab), :wq (save & close), :tabn, :set nu, and modal motions (h/j/k/l, w, b, dd, yy, p).")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                        
                        Spacer()
                        
                        Button(action: { showVimHelpSheet = true }) {
                            HStack(spacing: 4) {
                                Image(systemName: "book.pages")
                                    .font(.caption)
                                Text("Cheat Sheet")
                                    .font(.caption)
                                    .fontWeight(.bold)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(isDarkMode ? Color.white.opacity(0.14) : primaryAccent.opacity(0.12))
                            .foregroundColor(isDarkMode ? .white : primaryAccent)
                            .cornerRadius(AppRadius.sm)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
        }
    }

    /// Label on the left, switch pinned to the right edge, so stacked switches line up.
    private func settingsSwitchRow(title: String, detail: String, isOn: Binding<Bool>) -> some View {
        HStack(alignment: .center, spacing: AppSpacing.lg) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail)
                    .font(.caption)
                    .foregroundColor(subtitleTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Toggle(title, isOn: isOn)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    private var typographyTabContent: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                Text("DEFAULT VIEW")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(sectionHeaderTextColor)

                Picker("", selection: $defaultViewMode) {
                    Text("Edit").tag(EditModeType.edit.rawValue)
                    Text("Split").tag(EditModeType.split.rawValue)
                    Text("Preview").tag(EditModeType.preview.rawValue)
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                Text("Notes open this way. Notes with an attached PDF or slides open in the viewer, and empty notes always open in Edit.")
                    .font(.caption)
                    .foregroundColor(subtitleTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            VStack(alignment: .leading, spacing: 12) {
                Text("READING WIDTH")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(sectionHeaderTextColor)

                Picker("", selection: $readingWidth) {
                    ForEach(ReadingWidth.allCases) { width in
                        Text(width.title).tag(width.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                ReadingWidthPreview(width: ReadingWidth(rawValue: readingWidth) ?? .standard, isDark: isDarkMode, accent: primaryAccent)

                Text("The widest a line of text gets in Edit and Preview. Narrower lines are easier to read; Full Width uses the whole pane.")
                    .font(.caption)
                    .foregroundColor(subtitleTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            VStack(alignment: .leading, spacing: 12) {
                Text("FONT SIZE (\(Int(editorFontSize)) pt)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(sectionHeaderTextColor)
                
                Slider(value: $editorFontSize, in: 12...24, step: 1.0)
                    .accentColor(primaryAccent)
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("FONT FAMILY DESIGN")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(sectionHeaderTextColor)
                
                Picker("", selection: $editorFontDesign) {
                    ForEach(fontDesigns, id: \.self) { design in
                        Text(design).tag(design)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
        }
    }
    
    private var aiProviderTabContent: some View {
        let engineMode = TranscriptionEngineMode(rawValue: transcriptionEngineMode) ?? .appleSpeech
        let whisperCLI = LocalSpeechTranscriber.detectWhisperExecutable()

        return VStack(alignment: .leading, spacing: 16) {
            // Card 1: Speech-to-Text Engine
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "waveform.and.mic")
                        .font(.title2)
                        .foregroundColor(primaryAccent)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Speech-to-Text Engine")
                            .font(.headline)
                        Text("100% local on-device transcription. Long recordings are automatically chunked.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Picker("", selection: $transcriptionEngineMode) {
                    ForEach(TranscriptionEngineMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                if engineMode == .whisperCLI {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(whisperCLI != nil ? SemanticColor.success : SemanticColor.warning)
                            .frame(width: 7, height: 7)
                        if let bin = whisperCLI {
                            Text("Detected `\(bin.lastPathComponent)` at \(bin.path)")
                                .font(.caption)
                                .foregroundColor(subtitleTextColor)
                        } else {
                            Text("`whisper-cli` not found. Install via `brew install whisper-cpp` (falls back to Apple Speech until installed).")
                                .font(.caption)
                                .foregroundColor(subtitleTextColor)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    ForEach(whisperDownloader.availableModels) { model in
                        let isDownloaded = whisperDownloader.downloadedModelIds.contains(model.id)
                        let isActive = activeWhisperModel == model.fileName
                        let isDownloading = whisperDownloader.downloadingModelId == model.id

                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(model.name)
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                        if isActive && isDownloaded {
                                            Text("Active")
                                                .font(.system(size: 10, weight: .bold))
                                                .padding(.horizontal, 5)
                                                .padding(.vertical, 1)
                                                .background(Color.emerald.opacity(0.18))
                                                .foregroundColor(.emerald)
                                                .cornerRadius(AppRadius.xs)
                                        }
                                    }
                                    Text("\(model.sizeMB) MB · \(model.description)")
                                        .font(.caption2)
                                        .foregroundColor(subtitleTextColor)
                                }
                                Spacer()
                                if isDownloading {
                                    Button("Cancel") { whisperDownloader.cancelDownload() }
                                        .controlSize(.small)
                                } else if isDownloaded {
                                    if !isActive {
                                        Button("Use") { activeWhisperModel = model.fileName }
                                            .controlSize(.small)
                                    }
                                } else {
                                    Button("Download (\(model.sizeMB) MB)") {
                                        whisperDownloader.startDownload(model: model)
                                    }
                                    .controlSize(.small)
                                }
                            }
                            if isDownloading {
                                ProgressView(value: whisperDownloader.downloadProgress)
                                    .accentColor(primaryAccent)
                            }
                        }
                        .padding(10)
                        .background(Color.panelBackground(isDarkMode).opacity(0.6))
                        .cornerRadius(AppRadius.md)
                    }
                }

                Divider().background(Color.subtleBorder(isDarkMode))

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Transcription Language")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("Locale used when transcribing new recordings.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    Spacer()
                    Picker("", selection: $transcriptionLanguage) {
                        ForEach(languages, id: \.self) { lang in
                            Text(lang).tag(lang)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 190)
                }

                Divider().background(Color.subtleBorder(isDarkMode))

                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Speaker Naming Template")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("Default speaker labels applied to new transcripts.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    Spacer()
                    Picker("", selection: $defaultSpeakerTemplate) {
                        ForEach(speakerTemplates, id: \.self) { tpl in
                            Text(tpl).tag(tpl)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 190)
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            // Card 2: Local AI Study Assistant Backend
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.title2)
                        .foregroundColor(SemanticColor.aiAccent)
                        .frame(width: 28)

                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 8) {
                            Text("Local AI Study Assistant")
                                .font(.headline)
                            Text(llmProvider.activeBackendBadge)
                                .font(.system(size: 10, weight: .bold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(SemanticColor.aiAccentSurface)
                                .foregroundColor(SemanticColor.aiAccent)
                                .cornerRadius(AppRadius.xs)
                        }
                        Text("Runs 100% locally via Apple Intelligence (macOS 26+), a local Ollama instance, or built-in on-device NLP.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                Picker("", selection: $aiBackendMode) {
                    ForEach(AIBackendMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                HStack(spacing: 8) {
                    Circle()
                        .fill(llmProvider.isAppleIntelligenceAvailable ? SemanticColor.success : Color.secondary.opacity(0.4))
                        .frame(width: 7, height: 7)
                    Text(llmProvider.isAppleIntelligenceAvailable
                         ? "Apple Intelligence on-device model is ready on this Mac."
                         : "Apple Intelligence is unavailable or disabled in System Settings.")
                        .font(.caption)
                        .foregroundColor(subtitleTextColor)
                }

                if aiBackendMode == AIBackendMode.ollama.rawValue || aiBackendMode == AIBackendMode.auto.rawValue {
                    Divider().background(Color.subtleBorder(isDarkMode))

                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("LOCAL OLLAMA RUNTIME")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(sectionHeaderTextColor)
                            Spacer()
                            Button(isTestingOllama ? "Checking…" : "Test Connection") {
                                isTestingOllama = true
                                Task {
                                    await llmProvider.refreshOllamaStatus()
                                    isTestingOllama = false
                                }
                            }
                            .controlSize(.small)
                            .disabled(isTestingOllama)
                        }

                        HStack(spacing: 8) {
                            TextField("http://127.0.0.1:11434", text: $ollamaEndpoint)
                                .textFieldStyle(.roundedBorder)
                                .font(.caption)

                            if !llmProvider.ollamaModels.isEmpty {
                                Picker("", selection: $ollamaModel) {
                                    ForEach(llmProvider.ollamaModels, id: \.self) { name in
                                        Text(name).tag(name)
                                    }
                                }
                                .pickerStyle(.menu)
                                .frame(width: 160)
                            } else {
                                TextField("Model (e.g. gemma3)", text: $ollamaModel)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.caption)
                                    .frame(width: 150)
                            }
                        }

                        if !llmProvider.lastStatusMessage.isEmpty {
                            Text(llmProvider.lastStatusMessage)
                                .font(.caption2)
                                .foregroundColor(llmProvider.ollamaReachable ? .emerald : subtitleTextColor)
                        }
                    }
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
        }
    }
    
    private var cloudSyncTabContent: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("LOCAL VAULT STORAGE")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(sectionHeaderTextColor)
                        Text(NotesDataManager.shared.appSupportDir.path)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(subtitleTextColor)
                            .lineLimit(2)
                            .textSelection(.enabled)
                    }
                    Spacer()
                    Button(action: {
                        NSWorkspace.shared.activateFileViewerSelecting([NotesDataManager.shared.appSupportDir])
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "folder")
                            Text("Reveal in Finder")
                        }
                        .font(.caption)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(isDarkMode ? Color.white.opacity(0.10) : Color.black.opacity(0.06))
                        .foregroundColor(Color.appText(isDarkMode))
                        .cornerRadius(AppRadius.sm)
                    }
                    .buttonStyle(.plain)
                }

                Text("Notes, transcripts, attachments, and rolling backups are stored locally on this Mac and flushed automatically on quit.")
                    .font(.caption)
                    .foregroundColor(subtitleTextColor)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            
            HStack(spacing: 12) {
                Button(action: exportBackup) {
                    HStack {
                        Image(systemName: "arrow.down.doc.fill")
                        Text("Export Vault Backup (JSON)")
                    }
                    .font(.caption)
                    .fontWeight(.bold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(primaryAccent)
                    .foregroundColor(onPrimaryAccentTextColor)
                    .cornerRadius(AppRadius.md)
                }
                .buttonStyle(.plain)
                
                Button(action: importBackup) {
                    HStack {
                        Image(systemName: "arrow.up.doc.fill")
                        Text("Restore Vault Backup")
                    }
                    .font(.caption)
                    .fontWeight(.bold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(isDarkMode ? Color.white.opacity(0.12) : Color.black.opacity(0.06))
                    .foregroundColor(Color.appText(isDarkMode))
                    .cornerRadius(AppRadius.md)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .stroke(Color.subtleBorder(isDarkMode), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    private var audioDevicesTabContent: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "record.circle")
                        .foregroundColor(SemanticColor.record)
                        .font(.title2)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Quick Record")
                            .font(.headline)
                        Text("Start a recording without switching away from your call.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                }

                Divider().background(Color.subtleBorder(isDarkMode))

                settingsSwitchRow(
                    title: "Show in menu bar",
                    detail: "A waveform icon in the menu bar; it shows the elapsed time while recording.",
                    isOn: $quickRecordInMenuBar
                )

                settingsSwitchRow(
                    title: "Global shortcut \(GlobalHotKey.displayString)",
                    detail: "Works from any app. Records into the open note when WhispNotes is in front and that note has no recording yet; otherwise into a new note. Press again to stop and transcribe.",
                    isOn: $quickRecordShortcut
                )
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            // System Audio Devices Card (follows macOS default input & output)
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    Image(systemName: "mic.fill")
                        .foregroundColor(primaryAccent)
                        .font(.title2)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("System Microphone & Output")
                            .font(.headline)
                        Text("WhispNotes records from and plays back through your Mac's default audio devices.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Button("Open Sound Settings…") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.Sound-Settings.extension") {
                            NSWorkspace.shared.open(url)
                        }
                    }
                    .controlSize(.small)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
        }
    }

    private func exportBackup() {
        let panel = NSSavePanel()
        panel.title = "Export Vault Backup"
        panel.nameFieldStringValue = "whispnotes_backup_\(Int(Date().timeIntervalSince1970)).json"
        panel.allowedContentTypes = [UTType.json]
        panel.begin { response in
            if response == .OK, let url = panel.url {
                NotesDataManager.shared.saveNotes(notes)
                if let data = try? JSONEncoder().encode(notes) {
                    try? data.write(to: url)
                }
            }
        }
    }

    private func importBackup() {
        let panel = NSOpenPanel()
        panel.title = "Restore Vault Backup"
        panel.allowedContentTypes = [UTType.json]
        panel.allowsMultipleSelection = false
        panel.begin { response in
            if response == .OK, let url = panel.url, let data = try? Data(contentsOf: url) {
                if let restored = try? JSONDecoder().decode([NoteItem].self, from: data) {
                    notes = restored
                    NotesDataManager.shared.saveNotes(notes)
                }
            }
        }
    }

    // MARK: - Experimental Labs Tab
    private var labsTabContent: some View {
        VStack(spacing: 16) {
            // Card 1: GNU Emacs Keybindings & M-x Minibuffer
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 14) {
                    Image(systemName: "terminal.fill")
                        .font(.title2)
                        .foregroundColor(primaryAccent)
                        .frame(width: 32)
                    
                    VStack(alignment: .leading, spacing: 3) {
                        Text("GNU Emacs Modal Keybindings & M-x")
                            .font(.headline)
                            .fontWeight(.semibold)
                        Text("Navigate using C-a, C-e, C-f, C-b, C-p, C-n, kill-ring (C-k/C-y/M-y), C-x buffer chords, and M-x command runner.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    
                    Spacer()
                    
                    Toggle("", isOn: $enableEmacsMode)
                        .toggleStyle(.switch)
                }
                
                if enableEmacsMode {
                    Divider()
                        .background(Color.subtleBorder(isDarkMode))
                    
                    HStack {
                        Text("Includes Kill Ring stack, C-x C-s (save), C-x C-f (search), C-x b (buffer), and ⌥X (M-x minibuffer).")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                        
                        Spacer()
                        
                        Button(action: { showEmacsHelpSheet = true }) {
                            HStack(spacing: 4) {
                                Image(systemName: "book.pages")
                                    .font(.caption)
                                Text("Cheat Sheet")
                                    .font(.caption)
                                    .fontWeight(.bold)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(isDarkMode ? Color.white.opacity(0.14) : primaryAccent.opacity(0.12))
                            .foregroundColor(isDarkMode ? .white : primaryAccent)
                            .cornerRadius(AppRadius.sm)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            // Card 2: Org-Mode Productivity Tools
            VStack(alignment: .leading, spacing: 12) {
                Text("ORG-MODE PRODUCTIVITY SUITE")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(sectionHeaderTextColor)
                
                // Toggle 2A: Org-Table Auto-Alignment
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Org-Table Auto-Alignment on TAB")
                            .font(.subheadline)
                            .fontWeight(.bold)
                        Text("Pressing TAB inside Markdown tables automatically recalculates column widths and formats pipes.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    Spacer()
                    Toggle("", isOn: $enableOrgTableAlign)
                        .toggleStyle(.switch)
                }
                
                Divider()
                    .background(Color.subtleBorder(isDarkMode))
                
                // Toggle 2B: Org Task Cycling
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Task State Cycling (Ctrl-C Ctrl-C)")
                            .font(.subheadline)
                            .fontWeight(.bold)
                        Text("Quickly cycle task lines between [ ] (TODO), [-] (IN-PROGRESS), and [x] (DONE).")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    Spacer()
                    Toggle("", isOn: $enableOrgTaskCycle)
                        .toggleStyle(.switch)
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)

            // Card 3: Typewriter Center Scrolling
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Typewriter Vertical Center Scrolling")
                            .font(.subheadline)
                            .fontWeight(.bold)
                        Text("Locks your active cursor line at the vertical center of the editor canvas during long writing sessions.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    Spacer()
                    Toggle("", isOn: $enableTypewriterScroll)
                        .toggleStyle(.switch)
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
        }
    }

    // MARK: - Updates & About Tab
    private var updatesTabContent: some View {
        VStack(spacing: 16) {
            // App Identity Card
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.lg)
                        .fill(primaryAccent.opacity(0.15))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: "sparkles")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(primaryAccent)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text("WhispNotes")
                            .font(.title3)
                            .fontWeight(.bold)
                        
                        Text("v\(updater.currentVersion)")
                            .font(.caption)
                            .fontWeight(.bold)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(isDarkMode ? Color.white.opacity(0.16) : primaryAccent.opacity(0.12))
                            .foregroundColor(isDarkMode ? .white : primaryAccent)
                            .cornerRadius(AppRadius.xs)
                    }
                    
                    Text("Native Intelligent Lecture & Document Notes with Local AI & Vault Sync.")
                        .font(.caption)
                        .foregroundColor(subtitleTextColor)
                }
                
                Spacer()
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.subtleBorder(isDarkMode), lineWidth: 1)
            )

            // Real-Time Release Status Card
            liveUpdateStatusCard

            // Auto-Update Configuration & Manual Check Card
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Automatic Update Checks")
                            .font(.subheadline)
                            .fontWeight(.bold)
                        Text("Silently check for new versions on GitHub releases when WhispNotes launches.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    
                    Spacer()
                    
                    Toggle("", isOn: $updater.autoCheckForUpdates)
                        .toggleStyle(SwitchToggleStyle(tint: primaryAccent))
                }
                
                Divider()
                    .background(Color.subtleBorder(isDarkMode))
                
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Release Channel")
                            .font(.subheadline)
                            .fontWeight(.bold)
                        Text("Public Stable Releases (GitHub: GIlbertoRCP/whispNotes)")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    
                    Spacer()
                    
                    Button(action: {
                        updater.checkForUpdates(silent: false)
                    }) {
                        HStack(spacing: 6) {
                            if case .checking = updater.status {
                                ProgressView()
                                    .scaleEffect(0.7)
                            } else {
                                Image(systemName: "arrow.triangle.2.circlepath")
                            }
                            Text(isCheckingForUpdates ? "Checking..." : "Check for Updates Now")
                        }
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(onPrimaryAccentTextColor)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(primaryAccent)
                        .cornerRadius(AppRadius.md)
                    }
                    .buttonStyle(.plain)
                    .disabled(isCheckingForUpdates)
                }
                
                if let lastCheck = updater.lastCheckDate {
                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                            .font(.caption2)
                            .foregroundColor(subtitleTextColor)
                        Text("Last checked: \(lastCheck.formatted(date: .abbreviated, time: .standard))")
                            .font(.caption2)
                            .foregroundColor(subtitleTextColor)
                    }
                    .padding(.top, 2)
                }
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.subtleBorder(isDarkMode), lineWidth: 1)
            )

            // Support & Diagnostics Card
            HStack(spacing: 12) {
                Button(action: { WhispLogger.exportDiagnosticsBundle(notesCount: notes.count) }) {
                    HStack(spacing: 6) {
                        Image(systemName: "ladybug.fill")
                        Text("Export Diagnostics Bundle")
                    }
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(primaryAccent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(primaryAccent.opacity(0.12))
                    .cornerRadius(AppRadius.sm)
                }
                .buttonStyle(.plain)
                .help("Export local diagnostic logs for bug reports")
                
                Spacer()
                
                Button(action: { updater.openReleaseInBrowser() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "link")
                        Text("GitHub Releases")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
                
                Text("•")
                    .foregroundColor(.secondary)
                
                Text("Created for Mac")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 4)
        }
    }

    // MARK: - Real-Time Update Status Card
    @ViewBuilder
    private var liveUpdateStatusCard: some View {
        switch updater.status {
        case .checking:
            HStack(spacing: 14) {
                ProgressView()
                    .controlSize(.small)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Checking for Updates…")
                        .font(.subheadline)
                        .fontWeight(.bold)
                    Text("Contacting GitHub releases repository…")
                        .font(.caption)
                        .foregroundColor(subtitleTextColor)
                }
                Spacer()
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.subtleBorder(isDarkMode), lineWidth: 1)
            )
            
        case .updateAvailable(let release):
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(primaryAccent.opacity(0.18))
                            .frame(width: 36, height: 36)
                        Image(systemName: "sparkles")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(primaryAccent)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Update Available: \(release.tagName)")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(isDarkMode ? .white : Color(red: 15/255, green: 23/255, blue: 42/255))
                        
                        Text("Published on \(release.formattedDate)")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    
                    Spacer()
                    
                    Button(action: { updater.showUpdateModal = true }) {
                        HStack(spacing: 5) {
                            Image(systemName: "arrow.down.circle.fill")
                            Text("View & Install")
                        }
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(onPrimaryAccentTextColor)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(primaryAccent)
                        .cornerRadius(AppRadius.sm)
                    }
                    .buttonStyle(.plain)
                }
                
                HStack(spacing: 8) {
                    Text("Current: v\(updater.currentVersion)")
                        .font(.caption2)
                        .foregroundColor(subtitleTextColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(isDarkMode ? Color.white.opacity(0.08) : Color.black.opacity(0.05))
                        .cornerRadius(AppRadius.xs)
                    
                    Image(systemName: "arrow.right")
                        .font(.caption2)
                        .foregroundColor(primaryAccent)
                    
                    Text("Latest: \(release.tagName)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(primaryAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(primaryAccent.opacity(0.15))
                        .cornerRadius(AppRadius.xs)
                }
            }
            .padding(16)
            .background(primaryAccent.opacity(0.06))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(primaryAccent.opacity(0.35), lineWidth: 1)
            )
            
        case .upToDate:
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.emerald.opacity(0.18))
                            .frame(width: 36, height: 36)
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.emerald)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("You're Up to Date")
                            .font(.subheadline)
                            .fontWeight(.bold)
                            .foregroundColor(isDarkMode ? .white : Color(red: 15/255, green: 23/255, blue: 42/255))
                        
                        Text("WhispNotes v\(updater.currentVersion) is currently the newest version.")
                            .font(.caption)
                            .foregroundColor(subtitleTextColor)
                    }
                    
                    Spacer()
                    
                    Text("Latest Release")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.emerald)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.emerald.opacity(0.14))
                        .cornerRadius(AppRadius.xs)
                }
                
                if let release = updater.latestRelease {
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle")
                            .font(.caption2)
                            .foregroundColor(.emerald)
                        Text("Verified on GitHub: \(release.tagName) (\(release.formattedDate))")
                            .font(.caption2)
                            .foregroundColor(subtitleTextColor)
                    }
                }
            }
            .padding(16)
            .background(Color.emerald.opacity(0.06))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.emerald.opacity(0.3), lineWidth: 1)
            )
            
        case .error(let msg):
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.orange.opacity(0.18))
                        .frame(width: 36, height: 36)
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.orange)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Update Check Incomplete")
                        .font(.subheadline)
                        .fontWeight(.bold)
                    Text(msg)
                        .font(.caption)
                        .foregroundColor(subtitleTextColor)
                }
                
                Spacer()
                
                Button(action: { updater.checkForUpdates(silent: false) }) {
                    Text("Retry")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(primaryAccent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(primaryAccent.opacity(0.12))
                        .cornerRadius(AppRadius.sm)
                }
                .buttonStyle(.plain)
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.subtleBorder(isDarkMode), lineWidth: 1)
            )
            
        default:
            // Idle state before first manual check
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.secondary.opacity(0.12))
                        .frame(width: 36, height: 36)
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.secondary)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("WhispNotes v\(updater.currentVersion)")
                        .font(.subheadline)
                        .fontWeight(.bold)
                    Text("Click 'Check for Updates Now' to verify with GitHub.")
                        .font(.caption)
                        .foregroundColor(subtitleTextColor)
                }
                
                Spacer()
            }
            .padding(16)
            .background(Color.cardBackground(isDarkMode))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(Color.subtleBorder(isDarkMode), lineWidth: 1)
            )
        }
    }
    
    private var isCheckingForUpdates: Bool {
        if case .checking = updater.status { return true }
        return false
    }
}

// MARK: - Theme Swatch Button Component
struct ThemeSwatchButton: View {
    let theme: AppColorTheme
    let isSelected: Bool
    let isDark: Bool
    let onSelect: () -> Void
    
    var definition: ThemeDefinition {
        ThemeLibrary.getDefinition(name: theme.rawValue, isDark: isDark)
    }
    
    var subtitle: String {
        definition.tagline
    }
    
    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 10) {
                // Spacious Mini macOS Workspace Preview (Sidebar + Editorial Canvas + Code Accent)
                ZStack {
                    HStack(spacing: 0) {
                        // Mini Sidebar
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(spacing: 3) {
                                Circle().fill(definition.textSecondary.opacity(0.45)).frame(width: 4, height: 4)
                                Circle().fill(definition.textSecondary.opacity(0.45)).frame(width: 4, height: 4)
                                Circle().fill(definition.textSecondary.opacity(0.45)).frame(width: 4, height: 4)
                            }
                            .padding(.bottom, 3)

                            RoundedRectangle(cornerRadius: 2.5)
                                .fill(definition.primary.opacity(0.20))
                                .frame(height: 9)
                                .overlay(alignment: .leading) {
                                    Capsule()
                                        .fill(definition.primary)
                                        .frame(width: 2.5, height: 6)
                                        .padding(.leading, 2)
                                }

                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(definition.textMuted.opacity(0.35))
                                .frame(width: 34, height: 4)
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(definition.textSecondary.opacity(0.28))
                                .frame(width: 26, height: 4)
                            Spacer(minLength: 0)
                        }
                        .padding(8)
                        .frame(width: 64, alignment: .leading)
                        .background(definition.sidebarBackground)

                        Rectangle()
                            .fill(definition.border)
                            .frame(width: 0.75)

                        // Mini Editor Canvas with Heading, Body Ink & Code Block
                        VStack(alignment: .leading, spacing: 5) {
                            RoundedRectangle(cornerRadius: 2)
                                .fill(definition.textPrimary.opacity(0.92))
                                .frame(width: 68, height: 5.5)

                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(definition.textBody.opacity(0.55))
                                .frame(maxWidth: .infinity)
                                .frame(height: 3.5)

                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(definition.textMuted.opacity(0.45))
                                .frame(width: 82, height: 3.5)

                            // Mini Syntax-Highlighted Code Card
                            HStack(spacing: 4) {
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(definition.codeKeyword)
                                    .frame(width: 22, height: 3.5)
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(definition.codeString)
                                    .frame(width: 34, height: 3.5)
                                RoundedRectangle(cornerRadius: 1.5)
                                    .fill(definition.codeNumber)
                                    .frame(width: 14, height: 3.5)
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 6)
                            .padding(.vertical, 5)
                            .background(definition.codeBackground)
                            .cornerRadius(AppRadius.xs)
                            .padding(.top, 2)

                            Spacer(minLength: 0)
                        }
                        .padding(9)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(definition.panelBackground)
                    }
                    .frame(height: 76)
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.md))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppRadius.md)
                            .stroke(definition.border, lineWidth: 1)
                    )
                    
                    // Subtle theme-matched checkmark badge if selected
                    if isSelected {
                        VStack {
                            HStack {
                                Spacer()
                                ZStack {
                                    Circle()
                                        .fill(definition.primary)
                                        .frame(width: 17, height: 17)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(Color.onAccent(isDark, themeName: theme.rawValue))
                                }
                                .shadow(color: Color.black.opacity(0.22), radius: 2, x: 0, y: 1)
                            }
                            Spacer()
                        }
                        .padding(6)
                    }
                }
                .frame(height: 76)
                
                // Theme Name & Subtitle
                VStack(alignment: .leading, spacing: 2) {
                    Text(theme.rawValue)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundColor(isSelected ? definition.primary : Color.appText(isDark))
                        .lineLimit(1)
                    
                    Text(subtitle)
                        .font(.system(size: 11, weight: .regular))
                        .foregroundColor(Color.appTextSecondary(isDark))
                        .lineLimit(1)
                }
                .padding(.horizontal, 2)
            }
            .padding(10)
            .background(isSelected ? definition.primary.opacity(isDark ? 0.14 : 0.08) : Color.panelBackground(isDark).opacity(0.65))
            .cornerRadius(AppRadius.lg)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.lg)
                    .stroke(isSelected ? definition.primary : Color.subtleBorder(isDark), lineWidth: isSelected ? 1.5 : 1)
            )
        }
        .buttonStyle(.plain)
    }
}


// MARK: - Reading width preview
/// A tiny pane with text bars, so the choice is visible before closing Settings.
private struct ReadingWidthPreview: View {
    let width: ReadingWidth
    let isDark: Bool
    let accent: Color

    private var fraction: CGFloat {
        switch width {
        case .narrow: return 0.55
        case .standard: return 0.68
        case .wide: return 0.86
        case .full: return 1
        }
    }

    var body: some View {
        GeometryReader { geo in
            let column = (geo.size.width - 24) * fraction
            VStack(alignment: .leading, spacing: 5) {
                ForEach([1.0, 0.92, 0.97, 0.6], id: \.self) { line in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.appTextSecondary(isDark).opacity(0.45))
                        .frame(width: column * line, height: 5)
                }
            }
            .frame(width: column, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .animation(AppAnimation.panel, value: width)
        }
        .frame(height: 52)
        .background(Color.panelBackground(isDark))
        .cornerRadius(AppRadius.sm)
        .overlay(RoundedRectangle(cornerRadius: AppRadius.sm).stroke(Color.subtleBorder(isDark), lineWidth: 1))
    }
}
