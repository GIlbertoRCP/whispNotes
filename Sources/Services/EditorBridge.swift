import AppKit
import Foundation

// MARK: - Editor Bridge (Cursor-Aware Formatting, Insertion & Heading Navigation)

/// Lightweight main-actor bridge connecting SwiftUI toolbars, transcript quote buttons,
/// and the Outline popover directly to the active AppKit `NSTextView` so every edit is
/// cursor-aware and integrates cleanly with native `⌘Z` Undo.
@MainActor
final class EditorBridge {
    static let shared = EditorBridge()

    weak var activeTextView: NSTextView?

    /// Wraps the current selection in `prefix` / `suffix` (toggling off if already wrapped),
    /// or inserts `prefix + placeholder + suffix` at the cursor and selects `placeholder`.
    /// Returns `true` if handled directly in the active text view.
    @discardableResult
    func wrapSelection(prefix: String, suffix: String, placeholder: String = "text") -> Bool {
        guard let tv = activeTextView else { return false }
        let nsText = tv.string as NSString
        let range = tv.selectedRange()
        guard range.location != NSNotFound, NSMaxRange(range) <= nsText.length else { return false }

        let pLen = (prefix as NSString).length
        let sLen = (suffix as NSString).length

        // If already wrapped in identical prefix/suffix, unwrap cleanly (toggle behavior)
        if pLen > 0, sLen > 0, range.location >= pLen, NSMaxRange(range) + sLen <= nsText.length {
            let before = NSRange(location: range.location - pLen, length: pLen)
            let after = NSRange(location: NSMaxRange(range), length: sLen)
            if nsText.substring(with: before) == prefix && nsText.substring(with: after) == suffix {
                let full = NSRange(location: before.location, length: range.length + pLen + sLen)
                let inner = nsText.substring(with: range)
                if tv.shouldChangeText(in: full, replacementString: inner) {
                    tv.replaceCharacters(in: full, with: inner)
                    tv.didChangeText()
                    tv.setSelectedRange(NSRange(location: before.location, length: range.length))
                    tv.window?.makeFirstResponder(tv)
                    return true
                }
            }
        }

        if range.length > 0 {
            let selected = nsText.substring(with: range)
            let wrapped = prefix + selected + suffix
            if tv.shouldChangeText(in: range, replacementString: wrapped) {
                tv.replaceCharacters(in: range, with: wrapped)
                tv.didChangeText()
                tv.setSelectedRange(NSRange(location: range.location + pLen, length: range.length))
                tv.window?.makeFirstResponder(tv)
                return true
            }
        } else {
            let insertion = prefix + placeholder + suffix
            let placeholderLen = (placeholder as NSString).length
            if tv.shouldChangeText(in: range, replacementString: insertion) {
                tv.replaceCharacters(in: range, with: insertion)
                tv.didChangeText()
                tv.setSelectedRange(NSRange(location: range.location + pLen, length: placeholderLen))
                tv.window?.makeFirstResponder(tv)
                return true
            }
        }

        return false
    }

    /// Toggles or inserts a line-start Markdown prefix (e.g. `# `, `- [ ] `, `- `, `> `)
    /// at the beginning of the line(s) covered by the current selection.
    @discardableResult
    func toggleLinePrefix(_ prefix: String) -> Bool {
        guard let tv = activeTextView else { return false }
        let nsText = tv.string as NSString
        let range = tv.selectedRange()
        guard range.location != NSNotFound, NSMaxRange(range) <= nsText.length else { return false }

        let lineRange = nsText.lineRange(for: range)
        let block = nsText.substring(with: lineRange)
        let lines = block.components(separatedBy: "\n")

        // Check if every non-empty line already starts with this prefix
        let nonEmpty = lines.filter { !$0.isEmpty }
        let allHavePrefix = !nonEmpty.isEmpty && nonEmpty.allSatisfy { $0.hasPrefix(prefix) }

        let updatedLines = lines.enumerated().map { idx, line -> String in
            // Preserve trailing empty element produced by trailing newline
            if idx == lines.count - 1 && line.isEmpty && lines.count > 1 {
                return ""
            }
            if allHavePrefix {
                return line.hasPrefix(prefix) ? String(line.dropFirst(prefix.count)) : line
            } else {
                return prefix + line
            }
        }

        let replacement = updatedLines.joined(separator: "\n")
        if tv.shouldChangeText(in: lineRange, replacementString: replacement) {
            tv.replaceCharacters(in: lineRange, with: replacement)
            tv.didChangeText()
            let newCursor = min(lineRange.location + (replacement as NSString).length, (tv.string as NSString).length)
            tv.setSelectedRange(NSRange(location: newCursor, length: 0))
            tv.window?.makeFirstResponder(tv)
            return true
        }
        return false
    }

    /// Inserts arbitrary text (e.g. a table snippet, pasted image tag, or transcript quote) at the cursor.
    /// Returns `true` if inserted into the active text view.
    @discardableResult
    func insertAtCursor(_ text: String) -> Bool {
        guard let tv = activeTextView else { return false }
        let nsText = tv.string as NSString
        let range = tv.selectedRange()
        guard range.location != NSNotFound, NSMaxRange(range) <= nsText.length else { return false }

        if tv.shouldChangeText(in: range, replacementString: text) {
            tv.replaceCharacters(in: range, with: text)
            tv.didChangeText()
            let endPos = range.location + (text as NSString).length
            tv.setSelectedRange(NSRange(location: endPos, length: 0))
            tv.scrollRangeToVisible(NSRange(location: endPos, length: 0))
            tv.window?.makeFirstResponder(tv)
            return true
        }
        return false
    }

    /// Scrolls the active `NSTextView` to the specified Markdown heading line (by occurrence index)
    /// and places the cursor at that heading.
    @discardableResult
    func scrollToHeading(_ headingLine: String, occurrence: Int = 0) -> Bool {
        guard let tv = activeTextView else { return false }
        let nsText = tv.string as NSString
        let target = headingLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !target.isEmpty else { return false }

        var searchStart = 0
        var matchedCount = 0

        while searchStart < nsText.length {
            let lineRange = nsText.lineRange(for: NSRange(location: searchStart, length: 0))
            let line = nsText.substring(with: lineRange).trimmingCharacters(in: .whitespacesAndNewlines)
            if line == target {
                if matchedCount == occurrence {
                    tv.scrollRangeToVisible(lineRange)
                    tv.showFindIndicator(for: lineRange)
                    tv.setSelectedRange(NSRange(location: lineRange.location, length: 0))
                    tv.window?.makeFirstResponder(tv)
                    return true
                }
                matchedCount += 1
            }
            searchStart = NSMaxRange(lineRange)
        }
        return false
    }
}
