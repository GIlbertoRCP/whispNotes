import SwiftUI
import UniformTypeIdentifiers

// MARK: - Standardized Toolbar Icon Button Component
struct ToolbarIconButton: View {
    let icon: String
    let helpText: String
    var shortcut: String? = nil
    var isActive: Bool = false
    var activeColor: Color = .blue
    let action: () -> Void
    
    @State private var isHovered = false
    
    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(isActive ? activeColor : (isHovered ? .primary : .secondary))
                .frame(width: 24, height: 24)
                .background(isActive ? activeColor.opacity(0.12) : (isHovered ? Color.primary.opacity(0.06) : Color.clear))
                .cornerRadius(AppRadius.sm)
        }
        .buttonStyle(.plain)
        .obsidianTooltip(helpText, shortcut: shortcut)
        .accessibilityLabel(helpText)
        .onHover { isHovered = $0 }
    }
}

// MARK: - Header Toolbar View
struct HeaderToolbarView: View {
    @Binding var isSidebarOpen: Bool
    @Binding var isRightPanelOpen: Bool
    @Binding var isSettingsOpen: Bool
    @Binding var isGraphViewOpen: Bool
    @Binding var isFocusMode: Bool
    @Binding var editMode: EditModeType
    let isDark: Bool
    let primaryAccent: Color
    let secondaryAccent: Color
    var selectedNote: Binding<NoteItem>?
    @Binding var notes: [NoteItem]
    @Binding var selectedNoteId: UUID?
    
    @ObservedObject var recorderVM: AudioRecorderViewModel
    @ObservedObject var playerVM: AudioPlayerViewModel
    @ObservedObject private var dataManager = NotesDataManager.shared
    @ObservedObject private var tabManager = TabNavigationManager.shared
    
    @State private var showFolderPopover = false
    @State private var showAIAssistantPopover = false
    @State private var newFolderName = ""
    @State private var showTrashAlert = false
    @State private var showPermanentDeleteAlert = false
    @AppStorage("showFormatBar") private var showFormatBar = true
    /// Width the toolbar actually gets; drives how much it condenses.
    @State private var availableWidth: CGFloat = 1200

    /// 0 = full breadcrumb & labels … 3 = compact. Thresholds tuned for the streamlined toolbar.
    private var density: Int {
        switch availableWidth {
        case 860...: return 0
        case 700..<860: return 1
        case 540..<700: return 2
        default: return 3
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Trash Safety & Recovery Banner
            if let noteBinding = selectedNote, noteBinding.wrappedValue.folder == "Trash" {
                HStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.amber)
                    
                    Text("This note is in the Trash.")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(isDark ? .white : .black)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            let previous = notes
                            let target = noteBinding.wrappedValue.originalFolder ?? "General"
                            noteBinding.wrappedValue.folder = target == "Trash" ? "General" : target
                            dataManager.saveNotes(notes)
                            dataManager.registerStructuralUndo(actionName: "Restore Note", previousState: previous)
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.uturn.backward")
                                .font(.system(size: 10, weight: .bold))
                            Text("Restore Note")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.emerald.opacity(0.2))
                        .foregroundColor(.emerald)
                        .cornerRadius(AppRadius.xs)
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: {
                        showPermanentDeleteAlert = true
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "trash.slash.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("Delete Permanently")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.red.opacity(0.18))
                        .foregroundColor(.red)
                        .cornerRadius(AppRadius.xs)
                    }
                    .buttonStyle(.plain)
                    .alert("Delete Note Permanently?", isPresented: $showPermanentDeleteAlert) {
                        Button("Delete Permanently", role: .destructive) {
                            if let id = selectedNoteId {
                                let previous = notes
                                notes.removeAll(where: { $0.id == id })
                                tabManager.closeTab(id)
                                selectedNoteId = notes.first(where: { $0.folder != "Trash" })?.id
                                dataManager.saveNotes(notes)
                                dataManager.registerStructuralUndo(actionName: "Delete Note", previousState: previous)
                            }
                        }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("“\(noteBinding.wrappedValue.title)” will be deleted. You can still undo this with ⌘Z until you quit.")
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color.red.opacity(0.12))
                
                Divider()
                    .background(Color.red.opacity(0.25))
            }

            HStack(spacing: 8) {
                // Group 1: Navigation Controls
                HStack(spacing: 4) {
                    ToolbarIconButton(
                        icon: "sidebar.left",
                        helpText: isSidebarOpen ? "Hide Sidebar" : "Show Sidebar",
                        isActive: false,
                        activeColor: primaryAccent
                    ) {
                        withAnimation(AppAnimation.panel) {
                            isSidebarOpen.toggle()
                        }
                    }

                    if density < 2 {
                        HStack(spacing: 1) {
                            historyButton(icon: "chevron.left", enabled: tabManager.canGoBack, help: "Back (⌘[)") { tabManager.goBack() }
                            historyButton(icon: "chevron.right", enabled: tabManager.canGoForward, help: "Forward (⌘])") { tabManager.goForward() }
                        }
                    }
                }

                // Group 2: Clean Inline Breadcrumb (Folder / Editable Title)
                if let noteBinding = selectedNote, density < 3 {
                    clusterDivider

                    HStack(spacing: 4) {
                        if density < 2 {
                            folderMenu(noteBinding)

                            Text("/")
                                .font(.system(size: 11, weight: .regular))
                                .foregroundColor(.secondary.opacity(0.45))
                        }

                        TextField("Untitled Note", text: noteBinding.title)
                            .font(.system(size: 13, weight: .semibold))
                            .textFieldStyle(.plain)
                            .lineLimit(1)
                            .frame(minWidth: 80, maxWidth: 240)
                            .layoutPriority(1)

                        if noteBinding.wrappedValue.isPinned {
                            Image(systemName: "pin.fill")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(primaryAccent.opacity(0.85))
                                .help("Pinned note")
                        }

                        if dataManager.isSaving {
                            ProgressView()
                                .controlSize(.small)
                                .scaleEffect(0.55)
                                .frame(width: 12, height: 12)
                                .help("Saving…")
                        }
                    }
                }

                Spacer(minLength: 8)

                // Group 3: View Mode Picker
                if let noteBinding = selectedNote {
                    modePicker(availableModes(for: noteBinding.wrappedValue))
                }

                Spacer(minLength: 8)

                // Group 4: Focused Document Actions
                if let noteBinding = selectedNote {
                    HStack(spacing: 6) {
                        if recorderVM.isRecording && density < 2 {
                            WaveformVisualizerView(level: recorderVM.audioLevel, primaryColor: SemanticColor.record)
                        }

                        if recorderVM.transcribingNoteIds.contains(noteBinding.wrappedValue.id) {
                            HStack(spacing: 5) {
                                ProgressView().controlSize(.small).scaleEffect(0.6).frame(width: 12, height: 12)
                                if density < 2 {
                                    Text("Transcribing…")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundColor(.secondary)
                                        .fixedSize()
                                }
                            }
                            .help("Transcribing the recording on this Mac")
                        }

                        // Stop stays reachable from any note while a recording runs.
                        if recorderVM.isRecording
                            || (noteBinding.wrappedValue.isStandalone && !recorderVM.transcribingNoteIds.contains(noteBinding.wrappedValue.id)) {
                            recordButton
                        }

                        aiAssistantButton(noteBinding)

                        if !noteBinding.wrappedValue.isStandalone {
                            ToolbarIconButton(
                                icon: "sidebar.right",
                                helpText: isRightPanelOpen ? "Hide Transcript" : "Show Transcript",
                                isActive: isRightPanelOpen,
                                activeColor: primaryAccent
                            ) {
                                withAnimation(AppAnimation.panel) {
                                    isRightPanelOpen.toggle()
                                }
                            }
                        }

                        documentMoreMenu(noteBinding)
                    }
                    .alert("Move Note to Trash?", isPresented: $showTrashAlert) {
                        Button("Move to Trash", role: .destructive) { moveToTrash(noteBinding) }
                        Button("Cancel", role: .cancel) {}
                    } message: {
                        Text("“\(noteBinding.wrappedValue.title)” moves to the Trash. You can restore it from there at any time.")
                    }
                } else if !isSidebarOpen {
                    settingsButton
                }
            }
            .padding(.leading, isSidebarOpen ? 10 : AppSpacing.trafficLightInset)
            .padding(.trailing, 12)
            .frame(height: AppSpacing.topBarHeight)
            .frame(minWidth: 0, maxWidth: .infinity)
            .background(Color.panelBackground(isDark))
            .overlay(
                Rectangle()
                    .frame(height: 1)
                    .foregroundColor(Color.subtleBorder(isDark)),
                alignment: .bottom
            )
            .background(
                // Measures the width offered to the toolbar (not its content), so density reacts to the window.
                GeometryReader { geo in
                    Color.clear
                        .onAppear { availableWidth = geo.size.width }
                        .onChange(of: geo.size.width) { _, width in availableWidth = width }
                }
            )
        }
    }

    // MARK: - Toolbar pieces

    private var clusterDivider: some View {
        Rectangle()
            .fill(Color.subtleBorder(isDark))
            .frame(width: 1, height: 16)
            .padding(.horizontal, 2)
    }

    private func historyButton(icon: String, enabled: Bool, help: String, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(AppAnimation.micro) { action() } }) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(enabled ? Color.appText(isDark) : .secondary.opacity(0.35))
                .frame(width: 22, height: 22)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .help(help)
    }

    private func folderMenu(_ noteBinding: Binding<NoteItem>) -> some View {
        Menu {
            Section("Move to Folder") {
                ForEach(Array(Set(notes.map { $0.folder }).subtracting(["Trash"])).sorted(), id: \.self) { folderName in
                    Button(action: {
                        noteBinding.wrappedValue.folder = folderName
                        dataManager.saveNotes(notes)
                    }) {
                        if noteBinding.wrappedValue.folder == folderName {
                            Label(folderName, systemImage: "checkmark")
                        } else {
                            Label(folderName, systemImage: "folder")
                        }
                    }
                }
            }

            Divider()

            Button(action: { showFolderPopover = true }) {
                Label("New Folder…", systemImage: "folder.badge.plus")
            }
        } label: {
            HStack(spacing: 4) {
                Text(noteBinding.wrappedValue.folder)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .frame(maxWidth: density < 1 ? 120 : 80, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)
                Image(systemName: "chevron.down")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(.secondary.opacity(0.65))
            }
            .padding(.horizontal, 5)
            .padding(.vertical, 3)
            .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Move to folder")
        .popover(isPresented: $showFolderPopover) {
            VStack(alignment: .leading, spacing: AppSpacing.sm) {
                Text("New Folder")
                    .font(.headline)
                Text("The note moves into the new folder.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Folder name", text: $newFolderName, onCommit: { createFolderAndMove(noteBinding) })
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 200)
                HStack {
                    Spacer()
                    Button("Cancel") { showFolderPopover = false; newFolderName = "" }
                        .keyboardShortcut(.cancelAction)
                    Button("Move Note") { createFolderAndMove(noteBinding) }
                        .keyboardShortcut(.defaultAction)
                        .buttonStyle(.borderedProminent)
                        .disabled(newFolderName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .controlSize(.small)
            }
            .padding(AppSpacing.lg)
        }
    }

    private func createFolderAndMove(_ noteBinding: Binding<NoteItem>) {
        let trimmed = newFolderName.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, trimmed != "Trash" else { return }
        noteBinding.wrappedValue.folder = trimmed
        dataManager.saveNotes(notes)
        showFolderPopover = false
        newFolderName = ""
    }

    private func availableModes(for note: NoteItem) -> [EditModeType] {
        if note.pptxPath != nil { return [.edit, .split, .preview, .pptx] }
        if note.pdfPath != nil { return [.edit, .split, .preview, .pdf] }
        return [.edit, .split, .preview]
    }

    @ViewBuilder
    private func modePicker(_ modes: [EditModeType]) -> some View {
        if density < 3 {
            HStack(spacing: 1) {
                ForEach(modes, id: \.self) { mode in
                    Button(action: { editMode = mode }) {
                        Text(mode.rawValue)
                            .font(.system(size: 11, weight: editMode == mode ? .semibold : .regular))
                            .fixedSize()
                            .padding(.horizontal, 9)
                            .padding(.vertical, 3)
                            .background(editMode == mode ? (isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)) : Color.clear)
                            .foregroundColor(editMode == mode ? .primary : .secondary)
                            .cornerRadius(AppRadius.xs)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(2)
            .background(isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.04))
            .cornerRadius(AppRadius.sm)
        } else {
            Menu {
                Picker("View", selection: $editMode) {
                    ForEach(modes, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            } label: {
                HStack(spacing: 4) {
                    Text(editMode.rawValue)
                        .font(.system(size: 11, weight: .semibold))
                        .fixedSize()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.04))
                .cornerRadius(AppRadius.sm)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("View mode")
        }
    }

    private var recordButton: some View {
        Button(action: toggleRecording) {
            HStack(spacing: 5) {
                Circle()
                    .fill(SemanticColor.record)
                    .frame(width: 6, height: 6)
                if density < 1 || recorderVM.isRecording {
                    Text(recorderVM.isRecording ? "Stop" : "Record")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(recorderVM.isRecording ? SemanticColor.record : .primary)
                        .fixedSize()
                }
            }
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(recorderVM.isRecording ? SemanticColor.record.opacity(0.15) : Color.primary.opacity(0.05))
            .cornerRadius(AppRadius.sm)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.sm)
                    .stroke(recorderVM.isRecording ? SemanticColor.record.opacity(0.5) : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .help(recorderVM.isRecording ? "Stop Recording and Transcribe (⌃⌥⌘R)" : "Record Into This Note (⌃⌥⌘R)")
        .accessibilityLabel(recorderVM.isRecording ? "Stop Recording" : "Record")
    }

    private func aiAssistantButton(_ noteBinding: Binding<NoteItem>) -> some View {
        Button(action: { showAIAssistantPopover.toggle() }) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .semibold))
                if density < 1 {
                    Text("Assistant")
                        .font(.system(size: 11, weight: .semibold))
                        .fixedSize()
                }
            }
            .foregroundColor(showAIAssistantPopover ? primaryAccent : Color.appTextBody(isDark))
            .padding(.horizontal, 8)
            .frame(height: 22)
            .background(showAIAssistantPopover ? primaryAccent.opacity(0.14) : Color.primary.opacity(0.05))
            .cornerRadius(AppRadius.sm)
            .overlay(
                RoundedRectangle(cornerRadius: AppRadius.sm)
                    .stroke(showAIAssistantPopover ? primaryAccent.opacity(0.35) : Color.subtleBorder(isDark), lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
        .help("Study Assistant: summarize, extract action items, and flashcards")
        .accessibilityLabel("Study Assistant")
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("OpenAIAssistant"))) { _ in
            showAIAssistantPopover = true
        }
        .popover(isPresented: $showAIAssistantPopover) {
            AIStudyAssistantView(
                note: noteBinding.wrappedValue,
                isDark: isDark,
                primaryAccent: primaryAccent,
                secondaryAccent: secondaryAccent,
                onInsertSummary: { summaryBlock in
                    if !EditorBridge.shared.insertAtCursor(summaryBlock) {
                        noteBinding.wrappedValue.content += summaryBlock
                        NotesDataManager.shared.saveNotes(notes)
                    }
                    showAIAssistantPopover = false
                }
            )
        }
    }

    /// Document & workspace actions consolidated cleanly into a single native menu.
    private func documentMoreMenu(_ noteBinding: Binding<NoteItem>) -> some View {
        let note = noteBinding.wrappedValue
        return Menu {
            Button(action: {
                withAnimation(AppAnimation.micro) {
                    noteBinding.wrappedValue.isPinned.toggle()
                    dataManager.saveNotes(notes)
                }
            }) {
                Label(note.isPinned ? "Unpin Note" : "Pin Note", systemImage: note.isPinned ? "pin.slash" : "pin")
            }

            if note.pptxPath != nil {
                Button(action: { editMode = (editMode == .pptx ? .split : .pptx) }) {
                    Label(editMode == .pptx ? "Return to Editor" : "View Attached Slides", systemImage: "sparkles.tv")
                }
            } else if note.pdfPath != nil {
                Button(action: { editMode = (editMode == .pdf ? .split : .pdf) }) {
                    Label(editMode == .pdf ? "Return to Editor" : "View Attached PDF", systemImage: "doc.richtext")
                }
            } else {
                Button(action: attachDocument) {
                    Label("Attach PDF or Slides…", systemImage: "paperclip")
                }
            }

            Button(action: {
                withAnimation(AppAnimation.micro) {
                    showFormatBar.toggle()
                }
            }) {
                Label(showFormatBar ? "Hide Formatting Bar" : "Show Formatting Bar", systemImage: "textformat")
            }

            Button(action: {
                withAnimation(AppAnimation.panel) {
                    isFocusMode.toggle()
                }
            }) {
                Label("Focus Mode", systemImage: "viewfinder")
            }

            Button(action: { NotificationCenter.default.post(name: .openExportModal, object: nil) }) {
                Label("Export Note…", systemImage: "square.and.arrow.up")
            }

            if !isSidebarOpen || density >= 2 {
                Divider()
                Button(action: { NotificationCenter.default.post(name: .openCalendarHub, object: nil) }) {
                    Label("Calendar & Daily Notes", systemImage: "calendar")
                }
                Button(action: { isGraphViewOpen = true }) {
                    Label("Knowledge Graph", systemImage: "circle.hexagonpath")
                }
                Button(action: { isSettingsOpen = true }) {
                    Label("Settings…", systemImage: "gearshape")
                }
            }

            Divider()

            Button(role: .destructive, action: { showTrashAlert = true }) {
                Label("Move to Trash…", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondary)
                .frame(width: 24, height: 24)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Document Actions")
        .accessibilityLabel("Document Actions")
    }

    private var settingsButton: some View {
        ToolbarIconButton(icon: "gearshape", helpText: "Settings (⌘,)", shortcut: "⌘,", isActive: isSettingsOpen, activeColor: primaryAccent) {
            isSettingsOpen = true
        }
    }

    /// Same behaviour as the sidebar's Move to Trash: remembers the folder for Restore, unpins, and is undoable.
    private func moveToTrash(_ noteBinding: Binding<NoteItem>) {
        let previous = notes
        let id = noteBinding.wrappedValue.id
        noteBinding.wrappedValue.originalFolder = noteBinding.wrappedValue.folder
        noteBinding.wrappedValue.isPinned = false
        noteBinding.wrappedValue.folder = "Trash"
        tabManager.closeTab(id)
        selectedNoteId = notes.first(where: { $0.folder != "Trash" && $0.id != id })?.id
        dataManager.saveNotes(notes)
        dataManager.registerStructuralUndo(actionName: "Move to Trash", previousState: previous)
    }

    private func toggleRecording() {
        if recorderVM.isRecording {
            recorderVM.finishRecording()
        } else if let id = selectedNote?.wrappedValue.id {
            recorderVM.startRecording(for: id)
        }
    }

    private func attachDocument() {
        guard let noteBinding = selectedNote else { return }
        let panel = NSOpenPanel()
        panel.title = "Attach PDF or Presentation (PPTX)"
        var contentTypes: [UTType] = [.pdf]
        if let pptxType = UTType(filenameExtension: "pptx") {
            contentTypes.append(pptxType)
        }
        if let pptxTypeOrg = UTType("org.openxmlformats.presentationml.presentation") {
            contentTypes.append(pptxTypeOrg)
        }
        panel.allowedContentTypes = contentTypes
        panel.allowsMultipleSelection = false
        panel.begin { response in
            if response == .OK, let url = panel.url {
                let ext = url.pathExtension.lowercased()
                if let (relPath, _) = NotesDataManager.shared.importAttachment(from: url, for: noteBinding.wrappedValue.id) {
                    if ext == "pptx" {
                        noteBinding.wrappedValue.pptxPath = relPath
                        editMode = .pptx
                    } else {
                        noteBinding.wrappedValue.pdfPath = relPath
                        editMode = .pdf
                    }
                    NotesDataManager.shared.saveNotes(notes)
                }
            }
        }
    }
}
