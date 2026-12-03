import SwiftUI

// MARK: - Command Palette (⌘K Quick Switcher & Action Runner)

struct CommandPaletteView: View {
    let notes: [NoteItem]
    @Binding var selectedNoteId: UUID?
    @Binding var isOpen: Bool
    let isDark: Bool
    let primaryAccent: Color
    var onNewNote: () -> Void = {}
    var onToggleDarkMode: () -> Void = {}
    var onOpenSettings: () -> Void = {}
    var onOpenGraph: () -> Void = {}
    var onOpenCalendar: () -> Void = {}
    var onOpenVaultSearch: () -> Void = {}
    var onToggleFocusMode: () -> Void = {}

    @State private var query = CommandLine.arguments.contains("--command-palette") ? "Machine Learning" : ""
    @State private var selectionIndex = 0
    @FocusState private var isSearchFocused: Bool

    private struct QuickAction: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let icon: String
        let shortcut: String?
        let run: () -> Void
    }

    private enum PaletteEntry: Identifiable {
        case note(NoteItem)
        case action(QuickAction)

        var id: String {
            switch self {
            case .note(let n): return "note::\(n.id.uuidString)"
            case .action(let a): return "action::\(a.id)"
            }
        }
    }

    private var allActions: [QuickAction] {
        [
            QuickAction(id: "new-note", title: "New Note", subtitle: "Create a blank note in General", icon: "square.and.pencil", shortcut: "⌘N", run: onNewNote),
            QuickAction(id: "daily-note", title: "Today's Daily Note", subtitle: "Open or create today's journal", icon: "sun.horizon", shortcut: "⌘D") {
                NotificationCenter.default.post(name: .createDailyNote, object: nil)
            },
            QuickAction(id: "vault-search", title: "Search Entire Vault", subtitle: "Full-text search across notes and transcripts", icon: "doc.text.magnifyingglass", shortcut: "⇧⌘F", run: onOpenVaultSearch),
            QuickAction(id: "graph", title: "Open Knowledge Graph", subtitle: "Visualize wiki-link connections", icon: "circle.hexagonpath", shortcut: "⌘G", run: onOpenGraph),
            QuickAction(id: "calendar", title: "Open Calendar Hub", subtitle: "Browse daily notes by date", icon: "calendar", shortcut: "⌘⌥C", run: onOpenCalendar),
            QuickAction(id: "focus", title: "Toggle Focus Mode", subtitle: "Distraction-free writing view", icon: "viewfinder", shortcut: "⇧⌘D", run: onToggleFocusMode),
            QuickAction(id: "appearance", title: isDark ? "Switch to Light Mode" : "Switch to Dark Mode", subtitle: "Toggle appearance", icon: isDark ? "sun.max" : "moon.stars", shortcut: nil, run: onToggleDarkMode),
            QuickAction(id: "settings", title: "Open Settings", subtitle: "Themes, editor, AI & transcription", icon: "gearshape", shortcut: "⌘,", run: onOpenSettings)
        ]
    }

    /// Trashed notes stay out of the switcher, matching Vault Search; newest first.
    private var entries: [PaletteEntry] {
        let raw = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let actionsOnly = raw.hasPrefix(">")
        let cleanQuery = actionsOnly ? String(raw.dropFirst()).trimmingCharacters(in: .whitespaces) : raw

        var results: [PaletteEntry] = []

        if !actionsOnly {
            let live = notes
                .filter { $0.folder != "Trash" }
                .sorted { $0.timestamp > $1.timestamp }
            let matchingNotes: [NoteItem]
            if cleanQuery.isEmpty {
                matchingNotes = Array(live.prefix(6))
            } else {
                matchingNotes = live.filter { note in
                    note.title.localizedCaseInsensitiveContains(cleanQuery) ||
                    note.folder.localizedCaseInsensitiveContains(cleanQuery) ||
                    note.content.localizedCaseInsensitiveContains(cleanQuery) ||
                    note.transcript.contains(where: { $0.text.localizedCaseInsensitiveContains(cleanQuery) || $0.speaker.localizedCaseInsensitiveContains(cleanQuery) })
                }
            }
            results.append(contentsOf: matchingNotes.map { .note($0) })
        }

        let matchingActions: [QuickAction]
        if cleanQuery.isEmpty {
            matchingActions = actionsOnly ? allActions : Array(allActions.prefix(4))
        } else {
            matchingActions = allActions.filter {
                $0.title.localizedCaseInsensitiveContains(cleanQuery) ||
                $0.subtitle.localizedCaseInsensitiveContains(cleanQuery)
            }
        }
        results.append(contentsOf: matchingActions.map { .action($0) })

        return results
    }

    private func iconName(for note: NoteItem) -> String {
        if note.pptxPath != nil { return "sparkles.tv" }
        if note.pdfPath != nil { return "doc.richtext" }
        if note.audioPath != nil { return "waveform" }
        return "doc.text"
    }

    var body: some View {
        let currentEntries = entries
        VStack(spacing: 0) {
            // Search Input Header
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(primaryAccent)
                    .font(.system(size: 15, weight: .semibold))
                TextField("Search notes, transcripts, or type > for commands…", text: $query)
                    .textFieldStyle(.plain)
                    .font(.system(size: 15))
                    .focused($isSearchFocused)
                    .onChange(of: query) { _, _ in
                        selectionIndex = 0
                    }
                    .onSubmit {
                        executeSelected(in: currentEntries)
                    }
                if !query.isEmpty {
                    Button(action: { query = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                Button(action: { isOpen = false }) {
                    Text("Esc")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Color.cardBackground(isDark))
                        .cornerRadius(AppRadius.xs)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(Color.sidebarBackground(isDark))

            Divider()
                .background(Color.subtleBorder(isDark))

            // Results List
            ScrollViewReader { scrollProxy in
                List {
                    if currentEntries.isEmpty {
                        WhispEmptyStateView(
                            icon: "magnifyingglass",
                            title: "No Matches",
                            description: "No notes or commands match “\(query)”."
                        )
                        .frame(height: 180)
                        .listRowBackground(Color.clear)
                    } else {
                        ForEach(Array(currentEntries.enumerated()), id: \.element.id) { idx, entry in
                            row(for: entry, isSelected: idx == selectionIndex)
                                .id(idx)
                                .listRowInsets(EdgeInsets(top: 2, leading: 8, bottom: 2, trailing: 8))
                                .listRowBackground(Color.clear)
                                .onTapGesture {
                                    selectionIndex = idx
                                    execute(entry)
                                }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .frame(height: 310)
                .onChange(of: selectionIndex) { _, newIdx in
                    scrollProxy.scrollTo(newIdx, anchor: .center)
                }
            }

            Divider()
                .background(Color.subtleBorder(isDark))
            
            // Footer Navigation Hint
            HStack(spacing: 12) {
                keyHint("↑↓", "Navigate")
                keyHint("↵", "Run / Open")
                keyHint(">", "Commands")
                keyHint("esc", "Dismiss")
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.sidebarBackground(isDark))
        }
        .frame(width: 560)
        .background(Color.panelBackground(isDark))
        .preferredColorScheme(isDark ? .dark : .light)
        .onAppear {
            isSearchFocused = true
        }
        .onKeyPress(.downArrow) {
            if !currentEntries.isEmpty {
                selectionIndex = min(selectionIndex + 1, currentEntries.count - 1)
            }
            return .handled
        }
        .onKeyPress(.upArrow) {
            if !currentEntries.isEmpty {
                selectionIndex = max(selectionIndex - 1, 0)
            }
            return .handled
        }
        .onKeyPress(.return) {
            executeSelected(in: currentEntries)
            return .handled
        }
        .onKeyPress(.escape) {
            isOpen = false
            return .handled
        }
    }

    @ViewBuilder
    private func row(for entry: PaletteEntry, isSelected: Bool) -> some View {
        switch entry {
        case .note(let note):
            HStack(spacing: 10) {
                Image(systemName: iconName(for: note))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isSelected ? primaryAccent : .secondary)
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 2) {
                    Text(note.title.isEmpty ? "Untitled Note" : note.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color.appText(isDark))
                        .lineLimit(1)
                    Text("\(note.folder) · \(note.timestamp.formatted(.dateTime.month(.abbreviated).day().year()))")
                        .font(.system(size: 11))
                        .foregroundColor(Color.appTextSecondary(isDark))
                    if let snippet = snippetMatch(for: note, query: query) {
                        Text(snippet)
                            .font(.system(size: 11))
                            .foregroundColor(Color.appTextMuted(isDark))
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                }
                Spacer()
                if isSelected {
                    Text("Open ↵")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(primaryAccent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(primaryAccent.opacity(0.14))
                        .cornerRadius(AppRadius.xs)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(isSelected ? primaryAccent.opacity(0.12) : Color.clear)
            .cornerRadius(AppRadius.sm)
            .contentShape(Rectangle())

        case .action(let action):
            HStack(spacing: 10) {
                Image(systemName: action.icon)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(isSelected ? primaryAccent : .secondary)
                    .frame(width: 18)
                VStack(alignment: .leading, spacing: 1) {
                    Text(action.title)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(Color.appText(isDark))
                        .lineLimit(1)
                    Text(action.subtitle)
                        .font(.system(size: 11))
                        .foregroundColor(Color.appTextSecondary(isDark))
                        .lineLimit(1)
                }
                Spacer()
                if let shortcut = action.shortcut {
                    Text(shortcut)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundColor(isSelected ? primaryAccent : .secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(isSelected ? primaryAccent.opacity(0.14) : Color.cardBackground(isDark))
                        .cornerRadius(AppRadius.xs)
                }
            }
            .padding(.vertical, 6)
            .padding(.horizontal, 8)
            .background(isSelected ? primaryAccent.opacity(0.12) : Color.clear)
            .cornerRadius(AppRadius.sm)
            .contentShape(Rectangle())
        }
    }

    private func keyHint(_ key: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Text(key)
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundColor(.secondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 2)
                .background(Color.cardBackground(isDark))
                .cornerRadius(AppRadius.xs)
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }

    private func executeSelected(in list: [PaletteEntry]) {
        guard selectionIndex >= 0 && selectionIndex < list.count else { return }
        execute(list[selectionIndex])
    }

    private func execute(_ entry: PaletteEntry) {
        isOpen = false
        switch entry {
        case .note(let note):
            selectedNoteId = note.id
            TabNavigationManager.shared.openNote(note.id)
        case .action(let action):
            DispatchQueue.main.async {
                action.run()
            }
        }
    }

    /// The matching line, with markdown syntax stripped and trimmed to whole words around the match.
    private func snippetMatch(for note: NoteItem, query: String) -> String? {
        let clean = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty, !clean.hasPrefix(">"), !note.title.localizedCaseInsensitiveContains(clean) else { return nil }

        if let line = note.content
            .components(separatedBy: .newlines)
            .first(where: { $0.localizedCaseInsensitiveContains(clean) }) {
            return Self.excerpt(around: clean, in: Self.plainText(line))
        }

        if let seg = note.transcript.first(where: { $0.text.localizedCaseInsensitiveContains(clean) }) {
            return "\(formatTime(seg.startTime))  \(seg.speaker): \(Self.excerpt(around: clean, in: seg.text))"
        }

        return nil
    }

    private static func plainText(_ markdown: String) -> String {
        var text = markdown
        text = text.replacingOccurrences(of: #"\[\[([^\]]+)\]\]"#, with: "$1", options: .regularExpression)
        text = text.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]*\)"#, with: "$1", options: .regularExpression)
        text = text.replacingOccurrences(of: #"^\s*(#{1,6}|>|[-*+]( \[[ xX]\])?|\d+\.)\s+"#, with: "", options: .regularExpression)
        text = text.replacingOccurrences(of: #"[*_`|]"#, with: "", options: .regularExpression)
        return text.trimmingCharacters(in: .whitespaces)
    }

    private static func excerpt(around query: String, in text: String, radius: Int = 40) -> String {
        guard let range = text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) else {
            return String(text.prefix(radius * 2))
        }
        var start = text.index(range.lowerBound, offsetBy: -radius, limitedBy: text.startIndex) ?? text.startIndex
        var end = text.index(range.upperBound, offsetBy: radius, limitedBy: text.endIndex) ?? text.endIndex
        while start > text.startIndex, !text[text.index(before: start)].isWhitespace { start = text.index(before: start) }
        while end < text.endIndex, !text[end].isWhitespace { end = text.index(after: end) }
        let body = text[start..<end].trimmingCharacters(in: .whitespaces)
        return (start > text.startIndex ? "…" : "") + body + (end < text.endIndex ? "…" : "")
    }
}

// MARK: - Format Time Helper
func formatTime(_ seconds: Double) -> String {
    let mins = Int(seconds) / 60
    let secs = Int(seconds) % 60
    return String(format: "%02d:%02d", mins, secs)
}
