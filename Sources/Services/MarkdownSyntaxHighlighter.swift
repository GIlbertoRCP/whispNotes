import AppKit
import SwiftUI

// MARK: - Live Markdown Syntax Highlighter for NSTextView

/// Fast, precompiled-regex Markdown syntax highlighter that applies typography and color
/// attributes directly onto `NSTextStorage` without mutating text or dirtying the undo stack.
enum MarkdownSyntaxHighlighter {

    // MARK: Precompiled Regular Expressions

    private static let headingRegex = try! NSRegularExpression(pattern: #"^(#{1,6})(\s+)(.*)$"#, options: [.anchorsMatchLines])
    private static let fencedCodeRegex = try! NSRegularExpression(pattern: #"(?ms)^```[^\n]*\n[\s\S]*?^```[ \t]*$"#)
    private static let inlineCodeRegex = try! NSRegularExpression(pattern: #"`([^`\n]+)`"#)
    private static let boldRegex = try! NSRegularExpression(pattern: #"(\*\*|__)(?=\S)(.+?)(?<=\S)\1"#)
    private static let italicRegex = try! NSRegularExpression(pattern: #"(?<!\*)\*(?!\*)([^*\n]+?)(?<!\*)\*(?!\*)"#)
    private static let strikethroughRegex = try! NSRegularExpression(pattern: #"(~~)(.+?)(~~)"#)
    private static let blockquoteRegex = try! NSRegularExpression(pattern: #"^([ \t]*>+[ \t]?)(.*)$"#, options: [.anchorsMatchLines])
    private static let checklistDoneRegex = try! NSRegularExpression(pattern: #"^([ \t]*[-*+]\s+\[[xX]\]\s+)(.*)$"#, options: [.anchorsMatchLines])
    private static let checklistOpenRegex = try! NSRegularExpression(pattern: #"^([ \t]*[-*+]\s+\[ \]\s+)"#, options: [.anchorsMatchLines])
    private static let listMarkerRegex = try! NSRegularExpression(pattern: #"^([ \t]*(?:[-*+]|\d+\.)\s+)"#, options: [.anchorsMatchLines])
    private static let wikiLinkRegex = try! NSRegularExpression(pattern: #"(\[\[)([^\[\]\n]+)(\]\])"#)
    private static let markdownLinkRegex = try! NSRegularExpression(pattern: #"(\[)([^\]\n]+)(\]\()([^\)\n]+)(\))"#)
    private static let hashtagRegex = try! NSRegularExpression(pattern: #"(?<![\w/])(#[a-zA-Z][a-zA-Z0-9_-]*)"#)
    private static let horizontalRuleRegex = try! NSRegularExpression(pattern: #"^[ \t]*(?:---+|\*\*\*+|___+)[ \t]*$"#, options: [.anchorsMatchLines])

    // MARK: Highlight Entry Point

    static func highlight(
        textView: NSTextView,
        baseFont: NSFont,
        fontDesign: Font.Design,
        isDark: Bool,
        primaryAccent: Color,
        secondaryAccent: Color
    ) {
        guard let storage = textView.textStorage else { return }
        let fullString = storage.string
        let fullLength = (fullString as NSString).length
        let fullRange = NSRange(location: 0, length: fullLength)

        let theme = ThemeColors.activeDefinition(isDark: isDark)

        let bodyColor = NSColor(theme.textBody)
        let headingColor = NSColor(theme.textPrimary)
        let syntaxColor = NSColor(theme.syntaxMarker)
        let mutedColor = NSColor(theme.textMuted)

        let primaryNS = NSColor(theme.primary)
        let secondaryNS = NSColor(theme.secondary)

        let codeFont = NSFont.monospacedSystemFont(ofSize: max(11, baseFont.pointSize - 0.5), weight: .regular)
        let codeBg = NSColor(theme.codeBackground)
        let codeFg = NSColor(theme.codeText)

        let paragraphStyle = NSMutableParagraphStyle()
        paragraphStyle.lineSpacing = 5.5
        paragraphStyle.paragraphSpacing = 8.0

        let baseAttributes: [NSAttributedString.Key: Any] = [
            .font: baseFont,
            .foregroundColor: bodyColor,
            .paragraphStyle: paragraphStyle
        ]

        // Keep typing attributes clean so newly typed characters after styled spans look normal
        textView.typingAttributes = baseAttributes
        textView.defaultParagraphStyle = paragraphStyle
        textView.insertionPointColor = primaryNS

        guard fullLength > 0 else { return }

        // Avoid blocking on extraordinarily huge documents; style up to 120k chars synchronously
        let targetRange = fullLength <= 120_000 ? fullRange : NSRange(location: 0, length: 120_000)

        storage.beginEditing()
        storage.setAttributes(baseAttributes, range: targetRange)

        // 1. Horizontal Rules
        for match in horizontalRuleRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range)
        }

        // 2. Headings (# through ######)
        let headingMultipliers: [CGFloat] = [1.42, 1.24, 1.12, 1.04, 1.0, 0.96]
        for match in headingRegex.matches(in: fullString, range: targetRange) {
            let hashesRange = match.range(at: 1)
            let level = max(1, min(6, hashesRange.length))
            let scaledSize = round(baseFont.pointSize * headingMultipliers[level - 1])
            let headingFont = makeFont(size: scaledSize, weight: level <= 2 ? .bold : .semibold, design: fontDesign)
            storage.addAttribute(.font, value: headingFont, range: match.range)
            storage.addAttribute(.foregroundColor, value: headingColor, range: match.range)
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: hashesRange)
        }

        // 3. Blockquotes
        for match in blockquoteRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 1))
            storage.addAttribute(.foregroundColor, value: mutedColor, range: match.range(at: 2))
        }

        // 4. List & Checklist Markers
        for match in listMarkerRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: primaryNS.withAlphaComponent(0.85), range: match.range(at: 1))
        }
        for match in checklistOpenRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: primaryNS, range: match.range(at: 1))
        }
        for match in checklistDoneRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 1))
            storage.addAttributes([
                .foregroundColor: mutedColor.withAlphaComponent(0.65),
                .strikethroughStyle: NSUnderlineStyle.single.rawValue,
                .strikethroughColor: syntaxColor
            ], range: match.range(at: 2))
        }

        // 5. Bold (**text**) & Italic (*text*) & Strikethrough (~~text~~)
        let boldFont = makeFont(size: baseFont.pointSize, weight: .bold, design: fontDesign)
        let italicFont = NSFontManager.shared.convert(baseFont, toHaveTrait: .italicFontMask)

        for match in boldRegex.matches(in: fullString, range: targetRange) {
            let markerLen = match.range(at: 1).length
            let openRange = NSRange(location: match.range.location, length: markerLen)
            let closeRange = NSRange(location: NSMaxRange(match.range) - markerLen, length: markerLen)
            storage.addAttribute(.font, value: boldFont, range: match.range(at: 2))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: openRange)
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: closeRange)
        }

        for match in italicRegex.matches(in: fullString, range: targetRange) {
            let openRange = NSRange(location: match.range.location, length: 1)
            let closeRange = NSRange(location: NSMaxRange(match.range) - 1, length: 1)
            storage.addAttribute(.font, value: italicFont, range: match.range(at: 1))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: openRange)
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: closeRange)
        }

        for match in strikethroughRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 1))
            storage.addAttributes([
                .foregroundColor: mutedColor,
                .strikethroughStyle: NSUnderlineStyle.single.rawValue
            ], range: match.range(at: 2))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 3))
        }

        // 6. Wiki Links ([[Note]])
        for match in wikiLinkRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 1))
            storage.addAttribute(.foregroundColor, value: secondaryNS, range: match.range(at: 2))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 3))
        }

        // 7. Markdown Links ([label](url)) including audio play:// links
        for match in markdownLinkRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 1))
            storage.addAttribute(.foregroundColor, value: primaryNS, range: match.range(at: 2))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 3))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 4))
            storage.addAttribute(.foregroundColor, value: syntaxColor, range: match.range(at: 5))
        }

        // 8. Hashtags (#tag)
        for match in hashtagRegex.matches(in: fullString, range: targetRange) {
            storage.addAttribute(.foregroundColor, value: primaryNS, range: match.range(at: 1))
        }

        // 9. Inline Code (`code`)
        for match in inlineCodeRegex.matches(in: fullString, range: targetRange) {
            storage.addAttributes([
                .font: codeFont,
                .foregroundColor: codeFg,
                .backgroundColor: codeBg
            ], range: match.range)
        }

        // 10. Fenced Code Blocks (``` ... ```) — applied last to override inner markdown noise
        for match in fencedCodeRegex.matches(in: fullString, range: targetRange) {
            storage.addAttributes([
                .font: codeFont,
                .foregroundColor: codeFg,
                .backgroundColor: codeBg
            ], range: match.range)
        }

        storage.endEditing()
    }

    private static func makeFont(size: CGFloat, weight: NSFont.Weight, design: Font.Design) -> NSFont {
        switch design {
        case .serif:
            let base = NSFont(name: "New York", size: size) ?? NSFont(name: "Georgia", size: size) ?? NSFont.systemFont(ofSize: size, weight: weight)
            if weight == .bold || weight == .semibold {
                return NSFontManager.shared.convert(base, toHaveTrait: .boldFontMask)
            }
            return base
        case .monospaced:
            return NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        default:
            return NSFont.systemFont(ofSize: size, weight: weight)
        }
    }
}
