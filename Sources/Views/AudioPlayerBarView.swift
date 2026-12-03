import SwiftUI

// MARK: - Live Waveform Metering Visualizer
struct WaveformVisualizerView: View {
    let level: Float
    let primaryColor: Color
    let barCount: Int = 8
    
    var body: some View {
        HStack(spacing: 2.5) {
            ForEach(0..<barCount, id: \.self) { i in
                let factor = sin(Double(i) * 0.8 + Date().timeIntervalSince1970 * 6)
                let height = max(3.5, CGFloat(level * 20.0) * (0.3 + 0.7 * abs(CGFloat(factor))))
                
                Capsule()
                    .fill(primaryColor)
                    .frame(width: 2.5, height: height)
            }
        }
        .frame(height: 20)
    }
}

// MARK: - Interactive Real PCM Audio Waveform Seeker View
struct InteractiveWaveformView: View {
    let currentTime: Double
    let duration: Double
    let isPlaying: Bool
    let isDark: Bool
    let primaryAccent: Color
    let audioURL: URL?
    var onSeek: (Double) -> Void
    
    let barCount: Int = 88
    @State private var samplePeaks: [CGFloat] = []
    @State private var hoverRatio: CGFloat? = nil

    var body: some View {
        GeometryReader { geo in
            let width = max(1, geo.size.width)
            let height = geo.size.height
            let progress = duration > 0 ? min(1.0, max(0.0, currentTime / duration)) : 0.0
            let peaksToDisplay = samplePeaks.isEmpty ? generateDefaultPeaks(count: barCount) : samplePeaks

            ZStack(alignment: .leading) {
                // High-resolution Waveform Bars
                HStack(spacing: 1.5) {
                    ForEach(0..<min(barCount, peaksToDisplay.count), id: \.self) { i in
                        let barProgress = Double(i) / Double(barCount)
                        let isPlayed = barProgress <= progress
                        let isHoveredAhead = hoverRatio.map { barProgress <= Double($0) && !isPlayed } ?? false
                        let peakValue = peaksToDisplay[i]
                        let barHeight = max(3.0, (height - 4) * peakValue)
                        
                        Capsule()
                            .fill(
                                isPlayed
                                    ? primaryAccent
                                    : (isHoveredAhead ? primaryAccent.opacity(0.45) : Color.primary.opacity(isDark ? 0.16 : 0.14))
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: barHeight)
                    }
                }
                .frame(width: width, height: height, alignment: .center)
                
                // Crisp Playhead Indicator
                Capsule()
                    .fill(Color.appText(isDark))
                    .frame(width: 1.5, height: height)
                    .offset(x: max(0, min(width - 1.5, width * CGFloat(progress))))

                // Subtle Hover Scrub Line & Live Time Preview
                if let ratio = hoverRatio, duration > 0 {
                    let xPos = max(0, min(width, width * ratio))
                    Rectangle()
                        .fill(Color.secondary.opacity(0.55))
                        .frame(width: 1, height: height)
                        .offset(x: xPos)
                        .allowsHitTesting(false)

                    Text(formatTime(duration * Double(ratio)))
                        .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(Color.appText(isDark))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Color.cardBackgroundElevated(isDark))
                        .cornerRadius(AppRadius.xs)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppRadius.xs)
                                .stroke(Color.subtleBorder(isDark), lineWidth: 0.5)
                        )
                        .position(x: max(24, min(width - 24, xPos)), y: -10)
                        .allowsHitTesting(false)
                }
            }
            .contentShape(Rectangle())
            .onContinuousHover { phase in
                switch phase {
                case .active(let location):
                    hoverRatio = min(1.0, max(0.0, location.x / width))
                case .ended:
                    hoverRatio = nil
                }
            }
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        let ratio = min(1.0, max(0.0, value.location.x / width))
                        hoverRatio = ratio
                        onSeek(duration * Double(ratio))
                    }
                    .onEnded { _ in
                        hoverRatio = nil
                    }
            )
        }
        .frame(height: 26)
        .onAppear {
            loadPeaks()
        }
        .onChange(of: audioURL) { _, _ in
            loadPeaks()
        }
    }

    private func loadPeaks() {
        guard let url = audioURL else { return }
        AudioWaveformExtractor.shared.extractPeaks(from: url, targetSampleCount: barCount) { peaks in
            self.samplePeaks = peaks
        }
    }

    private func generateDefaultPeaks(count: Int) -> [CGFloat] {
        (0..<count).map { i in
            let factor = sin(Double(i) * 0.35) * cos(Double(i) * 0.65)
            return CGFloat(max(0.14, min(0.95, 0.30 + 0.60 * abs(factor))))
        }
    }
}

// MARK: - Compact Audio Player Bottom Bar View (54pt)
struct AudioPlayerBarView: View {
    @Binding var note: NoteItem
    @Binding var notes: [NoteItem]
    @ObservedObject var playerVM: AudioPlayerViewModel
    let audioPath: String
    let isDark: Bool
    let primaryAccent: Color

    @State private var newBookmarkTitle = ""
    @State private var showBookmarkPopover = false
    /// Bar width; the speed buttons fold into a menu when it's narrow.
    @State private var barWidth: CGFloat = 900

    private static let speeds: [Double] = [1.0, 1.25, 1.5, 2.0]

    /// "1×", "1.25×", "1.5×", "2×" (the old %.2g format showed 1.25 as "1.2x").
    static func speedLabel(_ speed: Double) -> String {
        let text = speed == speed.rounded() ? String(Int(speed)) : String(format: "%g", speed)
        return text + "×"
    }

    var resolvedAudioURL: URL? {
        NotesDataManager.shared.resolveAttachmentURL(audioPath)
    }

    var body: some View {
        HStack(spacing: 14) {
            // Left: Transport Controls
            HStack(spacing: 8) {
                Button(action: { playerVM.rewind5Seconds() }) {
                    Image(systemName: "gobackward.5")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Back 5 Seconds (⌥⌘←)")
                .accessibilityLabel("Rewind 5 Seconds")
                
                Button(action: { playerVM.togglePlayPause() }) {
                    ZStack {
                        Circle()
                            .fill(isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08))
                            .frame(width: 30, height: 30)
                        Circle()
                            .stroke(primaryAccent.opacity(0.45), lineWidth: 1)
                            .frame(width: 30, height: 30)
                        Image(systemName: playerVM.isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(primaryAccent)
                            .offset(x: playerVM.isPlaying ? 0 : 1)
                    }
                }
                .buttonStyle(.plain)
                .help(playerVM.isPlaying ? "Pause (Space)" : "Play (Space)")
                .accessibilityLabel(playerVM.isPlaying ? "Pause Audio" : "Play Audio")

                Button(action: { playerVM.forward5Seconds() }) {
                    Image(systemName: "goforward.5")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondary)
                        .frame(width: 24, height: 24)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Forward 5 Seconds (⌥⌘→)")
                .accessibilityLabel("Fast Forward 5 Seconds")
            }

            // Center: Timestamps flanking the high-res waveform & bookmark pins
            HStack(spacing: 10) {
                Text(formatTime(playerVM.currentTime))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color.appTextBody(isDark))
                    .monospacedDigit()
                    .fixedSize()

                ZStack(alignment: .leading) {
                    InteractiveWaveformView(
                        currentTime: playerVM.currentTime,
                        duration: playerVM.duration,
                        isPlaying: playerVM.isPlaying,
                        isDark: isDark,
                        primaryAccent: primaryAccent,
                        audioURL: resolvedAudioURL,
                        onSeek: { target in
                            playerVM.seek(to: target)
                        }
                    )

                    // Bookmark Flags along the waveform track
                    if !note.bookmarks.isEmpty {
                        GeometryReader { geo in
                            ForEach(note.bookmarks) { bm in
                                let ratio = playerVM.duration > 0 ? bm.time / playerVM.duration : 0.0
                                let xPos = geo.size.width * CGFloat(min(1.0, max(0.0, ratio)))
                                
                                Button(action: { playerVM.seek(to: bm.time) }) {
                                    Image(systemName: "flag.fill")
                                        .font(.system(size: 8.5))
                                        .foregroundColor(SemanticColor.warning)
                                }
                                .buttonStyle(.plain)
                                .position(x: xPos, y: 4)
                                .help("\(bm.label) (\(formatTime(bm.time)))")
                            }
                        }
                    }
                }
                .frame(height: 26)

                Text(formatTime(playerVM.duration))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(Color.appTextSecondary(isDark))
                    .monospacedDigit()
                    .fixedSize()
            }
            .frame(maxWidth: .infinity)
            
            // Right: Flag & Playback Speed
            HStack(spacing: 8) {
                Button(action: { showBookmarkPopover.toggle() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "flag")
                            .font(.system(size: 10, weight: .medium))
                        if barWidth >= 700 {
                            Text("Flag")
                                .font(.system(size: 11, weight: .medium))
                                .fixedSize()
                        }
                    }
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.05))
                    .cornerRadius(AppRadius.sm)
                }
                .buttonStyle(.plain)
                .help("Flag this moment (\(formatTime(playerVM.currentTime)))")
                .popover(isPresented: $showBookmarkPopover) {
                    VStack(alignment: .leading, spacing: AppSpacing.sm) {
                        Text("Flag \(formatTime(playerVM.currentTime))")
                            .font(.headline)
                        TextField("Label, e.g. Exam topic", text: $newBookmarkTitle, onCommit: {
                            addBookmark()
                        })
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 220)

                        HStack {
                            Spacer()
                            Button("Cancel") { showBookmarkPopover = false; newBookmarkTitle = "" }
                                .keyboardShortcut(.cancelAction)
                            Button("Add Flag") { addBookmark() }
                                .keyboardShortcut(.defaultAction)
                                .buttonStyle(.borderedProminent)
                        }
                        .controlSize(.small)
                    }
                    .padding(AppSpacing.lg)
                }

                speedControl
            }
        }
        .padding(.horizontal, barWidth >= 600 ? 16 : 10)
        .frame(height: 54)
        .frame(minWidth: 0, maxWidth: .infinity)
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear { barWidth = geo.size.width }
                    .onChange(of: geo.size.width) { _, width in barWidth = width }
            }
        )
        .background(Color.panelBackground(isDark))
        .overlay(
            Rectangle()
                .frame(height: 1)
                .foregroundColor(Color.subtleBorder(isDark)),
            alignment: .top
        )
        .onAppear {
            if let url = resolvedAudioURL {
                playerVM.loadAudio(url: url, transcript: note.transcript)
            }
        }
        .onChange(of: audioPath) { _, newPath in
            if let url = NotesDataManager.shared.resolveAttachmentURL(newPath) {
                playerVM.loadAudio(url: url, transcript: note.transcript)
            }
        }
    }

    @ViewBuilder
    private var speedControl: some View {
        if barWidth >= 780 {
            HStack(spacing: 2) {
                ForEach(Self.speeds, id: \.self) { speed in
                    let isSelected = playerVM.playbackSpeed == speed
                    Button(action: { playerVM.setSpeed(speed) }) {
                        Text(Self.speedLabel(speed))
                            .font(.system(size: 10.5, weight: isSelected ? .semibold : .regular))
                            .monospacedDigit()
                            .fixedSize()
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(isSelected ? (isDark ? Color.white.opacity(0.12) : Color.black.opacity(0.08)) : Color.clear)
                            .foregroundColor(isSelected ? Color.appText(isDark) : .secondary)
                            .cornerRadius(AppRadius.xs)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Playback speed \(Self.speedLabel(speed))")
                }
            }
            .padding(2)
            .background(isDark ? Color.white.opacity(0.05) : Color.black.opacity(0.04))
            .cornerRadius(AppRadius.sm)
        } else {
            Menu {
                Picker("Speed", selection: Binding(get: { playerVM.playbackSpeed }, set: { playerVM.setSpeed($0) })) {
                    ForEach(Self.speeds, id: \.self) { Text(Self.speedLabel($0)).tag($0) }
                }
                .pickerStyle(.inline)
            } label: {
                Text(Self.speedLabel(playerVM.playbackSpeed))
                    .font(.system(size: 10.5, weight: .semibold))
                    .monospacedDigit()
                    .fixedSize()
                    .foregroundColor(Color.appText(isDark))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.06))
                    .cornerRadius(AppRadius.sm)
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("Playback speed")
        }
    }

    private func addBookmark() {
        let clean = newBookmarkTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = clean.isEmpty ? "Key Moment" : clean
        let bm = AudioBookmark(time: playerVM.currentTime, label: label)
        note.bookmarks.append(bm)
        if let idx = notes.firstIndex(where: { $0.id == note.id }) {
            notes[idx] = note
            NotesDataManager.shared.saveNotesImmediately(notes)
        }
        showBookmarkPopover = false
        newBookmarkTitle = ""
    }
}
