import SwiftUI
import AppKit

// MARK: - Theme Definition Architecture

public struct ThemeDefinition: Identifiable, Hashable {
    public var id: String { name }
    public let name: String
    public let displayName: String
    public let tagline: String
    public let isDark: Bool

    // Core Accent Tokens
    public let primary: Color
    public let secondary: Color

    // Surface Tokens
    public let appBackground: Color
    public let sidebarBackground: Color
    public let panelBackground: Color
    public let cardBackground: Color
    public let cardBackgroundElevated: Color

    // Ink / Typography Tokens (theme-specific, never generic global gray)
    public let textPrimary: Color
    public let textBody: Color
    public let textMuted: Color
    public let textSecondary: Color
    public let syntaxMarker: Color

    // Code & Syntax Highlighting Tokens
    public let codeBackground: Color
    public let codeText: Color
    public let codeKeyword: Color
    public let codeString: Color
    public let codeNumber: Color
    public let codeComment: Color

    // Border & Separation Tokens
    public let border: Color
    public let borderStrong: Color

    // Depth & Shadow Tokens
    public let shadowColor: Color
    public let shadowOpacity: Double

    public func hash(into hasher: inout Hasher) {
        hasher.combine(name)
        hasher.combine(isDark)
    }

    public static func == (lhs: ThemeDefinition, rhs: ThemeDefinition) -> Bool {
        lhs.name == rhs.name && lhs.isDark == rhs.isDark
    }
}

// MARK: - Four Curated Signature Themes

public enum AppColorTheme: String, CaseIterable, Identifiable {
    case editorial = "Editorial"
    case studio = "Studio"
    case botanical = "Botanical"
    case nocturne = "Nocturne"

    public var id: String { rawValue }
}

// MARK: - Signature Theme Library

public struct ThemeLibrary {

    // 1. EDITORIAL — Warm archival paper & espresso ink (Bear / Ulysses / fine print feel)
    public static let editorialDark = ThemeDefinition(
        name: "Editorial",
        displayName: "Editorial",
        tagline: "Warm espresso study & terracotta ink",
        isDark: true,
        primary: Color(red: 224/255, green: 122/255, blue: 95/255),       // Terracotta (#E07A5F)
        secondary: Color(red: 200/255, green: 162/255, blue: 106/255),    // Antique Brass (#C8A26A)
        appBackground: Color(red: 21/255, green: 19/255, blue: 17/255),   // #151311
        sidebarBackground: Color(red: 23/255, green: 21/255, blue: 19/255), // #171513
        panelBackground: Color(red: 28/255, green: 26/255, blue: 23/255),   // #1C1A17
        cardBackground: Color(red: 38/255, green: 34/255, blue: 30/255),    // #26221E
        cardBackgroundElevated: Color(red: 46/255, green: 41/255, blue: 36/255),
        textPrimary: Color(red: 245/255, green: 239/255, blue: 230/255),  // Warm Ivory (#F5EFE6)
        textBody: Color(red: 227/255, green: 218/255, blue: 205/255),     // Soft Parchment (#E3DACD)
        textMuted: Color(red: 169/255, green: 158/255, blue: 144/255),    // Warm Taupe (#A99E90)
        textSecondary: Color(red: 132/255, green: 121/255, blue: 109/255),
        syntaxMarker: Color(red: 169/255, green: 158/255, blue: 144/255).opacity(0.45),
        codeBackground: Color(red: 42/255, green: 37/255, blue: 32/255),
        codeText: Color(red: 235/255, green: 225/255, blue: 210/255),
        codeKeyword: Color(red: 232/255, green: 136/255, blue: 110/255),  // Warm Coral
        codeString: Color(red: 166/255, green: 196/255, blue: 138/255),   // Olive Leaf
        codeNumber: Color(red: 224/255, green: 184/255, blue: 112/255),   // Ochre Gold
        codeComment: Color(red: 138/255, green: 126/255, blue: 112/255),
        border: Color(red: 235/255, green: 220/255, blue: 200/255).opacity(0.085),
        borderStrong: Color(red: 224/255, green: 122/255, blue: 95/255).opacity(0.40),
        shadowColor: Color.black,
        shadowOpacity: 0.36
    )

    public static let editorialLight = ThemeDefinition(
        name: "Editorial",
        displayName: "Editorial",
        tagline: "Archival cotton paper & vermilion ink",
        isDark: false,
        primary: Color(red: 194/255, green: 65/255, blue: 36/255),        // Deep Vermilion (#C24124)
        secondary: Color(red: 139/255, green: 115/255, blue: 91/255),     // Warm Umber (#8B735B)
        appBackground: Color(red: 242/255, green: 236/255, blue: 225/255), // #F2ECE1
        sidebarBackground: Color(red: 242/255, green: 236/255, blue: 225/255),
        panelBackground: Color(red: 251/255, green: 248/255, blue: 243/255), // Cotton Paper (#FBF8F3)
        cardBackground: Color(red: 236/255, green: 229/255, blue: 217/255),  // #ECE5D9
        cardBackgroundElevated: Color(red: 253/255, green: 251/255, blue: 247/255),
        textPrimary: Color(red: 31/255, green: 27/255, blue: 24/255),     // Espresso Ink (#1F1B18)
        textBody: Color(red: 45/255, green: 39/255, blue: 35/255),        // #2D2723
        textMuted: Color(red: 110/255, green: 100/255, blue: 92/255),     // #6E645C
        textSecondary: Color(red: 145/255, green: 134/255, blue: 124/255),
        syntaxMarker: Color(red: 139/255, green: 125/255, blue: 112/255).opacity(0.50),
        codeBackground: Color(red: 239/255, green: 232/255, blue: 220/255),
        codeText: Color(red: 52/255, green: 44/255, blue: 38/255),
        codeKeyword: Color(red: 176/255, green: 56/255, blue: 34/255),    // Deep Rust
        codeString: Color(red: 56/255, green: 114/255, blue: 68/255),     // Moss Ink
        codeNumber: Color(red: 162/255, green: 104/255, blue: 28/255),    // Burnt Ochre
        codeComment: Color(red: 148/255, green: 138/255, blue: 126/255),
        border: Color(red: 220/255, green: 211/255, blue: 196/255),       // #DCD3C4
        borderStrong: Color(red: 194/255, green: 65/255, blue: 36/255).opacity(0.32),
        shadowColor: Color(red: 55/255, green: 42/255, blue: 30/255),
        shadowOpacity: 0.07
    )

    // 2. STUDIO — Swiss architectural precision & cobalt accents (Linear / Apple Pro feel)
    public static let studioDark = ThemeDefinition(
        name: "Studio",
        displayName: "Studio",
        tagline: "Matte carbon precision & cobalt focus",
        isDark: true,
        primary: Color(red: 76/255, green: 141/255, blue: 255/255),       // Cobalt (#4C8DFF)
        secondary: Color(red: 139/255, green: 148/255, blue: 165/255),    // Cool Steel (#8B94A5)
        appBackground: Color(red: 12/255, green: 13/255, blue: 15/255),   // #0C0D0F
        sidebarBackground: Color(red: 15/255, green: 16/255, blue: 19/255), // #0F1013
        panelBackground: Color(red: 20/255, green: 21/255, blue: 24/255),   // #141518
        cardBackground: Color(red: 28/255, green: 30/255, blue: 35/255),    // #1C1E23
        cardBackgroundElevated: Color(red: 35/255, green: 38/255, blue: 44/255),
        textPrimary: Color(red: 244/255, green: 245/255, blue: 247/255),  // Titanium White (#F4F5F7)
        textBody: Color(red: 216/255, green: 220/255, blue: 227/255),     // #D8DCE3
        textMuted: Color(red: 146/255, green: 153/255, blue: 166/255),    // #9299A6
        textSecondary: Color(red: 108/255, green: 115/255, blue: 128/255),
        syntaxMarker: Color(red: 139/255, green: 148/255, blue: 165/255).opacity(0.42),
        codeBackground: Color(red: 26/255, green: 28/255, blue: 33/255),
        codeText: Color(red: 214/255, green: 222/255, blue: 235/255),
        codeKeyword: Color(red: 116/255, green: 170/255, blue: 255/255),  // Sky Cobalt
        codeString: Color(red: 112/255, green: 214/255, blue: 168/255),   // Mint
        codeNumber: Color(red: 245/255, green: 184/255, blue: 104/255),   // Amber
        codeComment: Color(red: 110/255, green: 118/255, blue: 132/255),
        border: Color.white.opacity(0.08),
        borderStrong: Color(red: 76/255, green: 141/255, blue: 255/255).opacity(0.38),
        shadowColor: Color.black,
        shadowOpacity: 0.38
    )

    public static let studioLight = ThemeDefinition(
        name: "Studio",
        displayName: "Studio",
        tagline: "Gallery white & Swiss drafting precision",
        isDark: false,
        primary: Color(red: 29/255, green: 99/255, blue: 237/255),        // Swiss Cobalt (#1D63ED)
        secondary: Color(red: 107/255, green: 114/255, blue: 128/255),    // Slate (#6B7280)
        appBackground: Color(red: 244/255, green: 245/255, blue: 247/255), // #F4F5F7
        sidebarBackground: Color(red: 244/255, green: 245/255, blue: 247/255),
        panelBackground: Color.white,
        cardBackground: Color(red: 236/255, green: 238/255, blue: 242/255), // #ECEEF2
        cardBackgroundElevated: Color.white,
        textPrimary: Color(red: 17/255, green: 19/255, blue: 24/255),      // Deep Carbon (#111318)
        textBody: Color(red: 31/255, green: 35/255, blue: 43/255),         // #1F232B
        textMuted: Color(red: 92/255, green: 99/255, blue: 112/255),       // #5C6370
        textSecondary: Color(red: 132/255, green: 140/255, blue: 153/255),
        syntaxMarker: Color(red: 120/255, green: 128/255, blue: 142/255).opacity(0.48),
        codeBackground: Color(red: 245/255, green: 247/255, blue: 250/255),
        codeText: Color(red: 30/255, green: 41/255, blue: 59/255),
        codeKeyword: Color(red: 29/255, green: 78/255, blue: 216/255),
        codeString: Color(red: 15/255, green: 118/255, blue: 86/255),
        codeNumber: Color(red: 180/255, green: 83/255, blue: 9/255),
        codeComment: Color(red: 132/255, green: 140/255, blue: 153/255),
        border: Color(red: 224/255, green: 227/255, blue: 233/255),
        borderStrong: Color(red: 29/255, green: 99/255, blue: 237/255).opacity(0.30),
        shadowColor: Color.black,
        shadowOpacity: 0.06
    )

    // 3. BOTANICAL — Restorative cedar & sage linen built for deep focus sessions
    public static let botanicalDark = ThemeDefinition(
        name: "Botanical",
        displayName: "Botanical",
        tagline: "Deep cedar, luminous sage & zero eye strain",
        isDark: true,
        primary: Color(red: 123/255, green: 184/255, blue: 141/255),      // Luminous Sage (#7BB88D)
        secondary: Color(red: 196/255, green: 168/255, blue: 107/255),    // Lichen Gold (#C4A86B)
        appBackground: Color(red: 17/255, green: 22/255, blue: 19/255),   // #111613
        sidebarBackground: Color(red: 20/255, green: 26/255, blue: 22/255), // #141A16
        panelBackground: Color(red: 24/255, green: 31/255, blue: 27/255),   // #181F1B
        cardBackground: Color(red: 33/255, green: 42/255, blue: 36/255),    // #212A24
        cardBackgroundElevated: Color(red: 41/255, green: 52/255, blue: 45/255),
        textPrimary: Color(red: 235/255, green: 240/255, blue: 234/255),  // Pale Sage Cream (#EBF0EA)
        textBody: Color(red: 210/255, green: 221/255, blue: 211/255),     // #D2DDD3
        textMuted: Color(red: 145/255, green: 164/255, blue: 149/255),    // #91A495
        textSecondary: Color(red: 108/255, green: 128/255, blue: 113/255),
        syntaxMarker: Color(red: 145/255, green: 164/255, blue: 149/255).opacity(0.45),
        codeBackground: Color(red: 31/255, green: 40/255, blue: 34/255),
        codeText: Color(red: 214/255, green: 226/255, blue: 216/255),
        codeKeyword: Color(red: 143/255, green: 204/255, blue: 160/255),  // Bright Sage
        codeString: Color(red: 212/255, green: 186/255, blue: 124/255),   // Honey Gold
        codeNumber: Color(red: 224/255, green: 146/255, blue: 124/255),   // Clay
        codeComment: Color(red: 112/255, green: 132/255, blue: 117/255),
        border: Color(red: 190/255, green: 218/255, blue: 198/255).opacity(0.095),
        borderStrong: Color(red: 123/255, green: 184/255, blue: 141/255).opacity(0.40),
        shadowColor: Color.black,
        shadowOpacity: 0.36
    )

    public static let botanicalLight = ThemeDefinition(
        name: "Botanical",
        displayName: "Botanical",
        tagline: "Pressed eucalyptus linen & deep pine ink",
        isDark: false,
        primary: Color(red: 42/255, green: 111/255, blue: 78/255),        // Deep Pine (#2A6F4E)
        secondary: Color(red: 154/255, green: 123/255, blue: 62/255),     // Warm Ochre (#9A7B3E)
        appBackground: Color(red: 233/255, green: 239/255, blue: 229/255), // #E9EFE5
        sidebarBackground: Color(red: 233/255, green: 239/255, blue: 229/255),
        panelBackground: Color(red: 245/255, green: 247/255, blue: 242/255), // Mist Linen (#F5F7F2)
        cardBackground: Color(red: 224/255, green: 232/255, blue: 220/255),  // #E0E8DC
        cardBackgroundElevated: Color(red: 250/255, green: 252/255, blue: 248/255),
        textPrimary: Color(red: 24/255, green: 36/255, blue: 28/255),      // Pine Charcoal (#18241C)
        textBody: Color(red: 38/255, green: 53/255, blue: 43/255),         // #26352B
        textMuted: Color(red: 86/255, green: 107/255, blue: 93/255),       // #566B5D
        textSecondary: Color(red: 122/255, green: 142/255, blue: 129/255),
        syntaxMarker: Color(red: 112/255, green: 132/255, blue: 118/255).opacity(0.48),
        codeBackground: Color(red: 232/255, green: 238/255, blue: 228/255),
        codeText: Color(red: 34/255, green: 50/255, blue: 40/255),
        codeKeyword: Color(red: 34/255, green: 102/255, blue: 70/255),
        codeString: Color(red: 138/255, green: 102/255, blue: 38/255),
        codeNumber: Color(red: 168/255, green: 74/255, blue: 52/255),
        codeComment: Color(red: 126/255, green: 144/255, blue: 131/255),
        border: Color(red: 207/255, green: 218/255, blue: 203/255),
        borderStrong: Color(red: 42/255, green: 111/255, blue: 78/255).opacity(0.32),
        shadowColor: Color(red: 20/255, green: 40/255, blue: 28/255),
        shadowOpacity: 0.06
    )

    // 4. NOCTURNE — Twilight indigo & moonlit parchment (poetic, focused evening mood)
    public static let nocturneDark = ThemeDefinition(
        name: "Nocturne",
        displayName: "Nocturne",
        tagline: "Twilight indigo, periwinkle & champagne rose",
        isDark: true,
        primary: Color(red: 157/255, green: 140/255, blue: 255/255),      // Soft Periwinkle (#9D8CFF)
        secondary: Color(red: 226/255, green: 164/255, blue: 176/255),    // Champagne Rose (#E2A4B0)
        appBackground: Color(red: 16/255, green: 17/255, blue: 26/255),   // #10111A
        sidebarBackground: Color(red: 18/255, green: 19/255, blue: 30/255), // #12131E
        panelBackground: Color(red: 22/255, green: 23/255, blue: 35/255),   // #161723
        cardBackground: Color(red: 31/255, green: 33/255, blue: 49/255),    // #1F2131
        cardBackgroundElevated: Color(red: 39/255, green: 41/255, blue: 61/255),
        textPrimary: Color(red: 238/255, green: 239/255, blue: 246/255),  // Moonlit Ink (#EEEFF6)
        textBody: Color(red: 212/255, green: 214/255, blue: 228/255),     // #D4D6E4
        textMuted: Color(red: 146/255, green: 149/255, blue: 172/255),    // #9295AC
        textSecondary: Color(red: 112/255, green: 115/255, blue: 138/255),
        syntaxMarker: Color(red: 146/255, green: 149/255, blue: 172/255).opacity(0.45),
        codeBackground: Color(red: 29/255, green: 31/255, blue: 47/255),
        codeText: Color(red: 218/255, green: 220/255, blue: 236/255),
        codeKeyword: Color(red: 174/255, green: 158/255, blue: 255/255),  // Lavender
        codeString: Color(red: 148/255, green: 212/255, blue: 198/255),   // Seafoam
        codeNumber: Color(red: 232/255, green: 178/255, blue: 152/255),   // Peach
        codeComment: Color(red: 115/255, green: 118/255, blue: 142/255),
        border: Color(red: 165/255, green: 170/255, blue: 210/255).opacity(0.11),
        borderStrong: Color(red: 157/255, green: 140/255, blue: 255/255).opacity(0.42),
        shadowColor: Color(red: 8/255, green: 8/255, blue: 16/255),
        shadowOpacity: 0.42
    )

    public static let nocturneLight = ThemeDefinition(
        name: "Nocturne",
        displayName: "Nocturne",
        tagline: "Pearl dawn mist & deep plum ink",
        isDark: false,
        primary: Color(red: 109/255, green: 74/255, blue: 255/255),       // Royal Plum (#6D4AFF)
        secondary: Color(red: 176/255, green: 86/255, blue: 114/255),     // Dusty Rose (#B05672)
        appBackground: Color(red: 239/255, green: 237/255, blue: 244/255), // #EFEDF4
        sidebarBackground: Color(red: 239/255, green: 237/255, blue: 244/255),
        panelBackground: Color(red: 248/255, green: 247/255, blue: 250/255), // Pearl Mist (#F8F7FA)
        cardBackground: Color(red: 230/255, green: 227/255, blue: 238/255),  // #E6E3EE
        cardBackgroundElevated: Color.white,
        textPrimary: Color(red: 29/255, green: 25/255, blue: 43/255),      // Plum Ink (#1D192B)
        textBody: Color(red: 45/255, green: 40/255, blue: 62/255),         // #2D283E
        textMuted: Color(red: 99/255, green: 92/255, blue: 120/255),       // #635C78
        textSecondary: Color(red: 136/255, green: 129/255, blue: 156/255),
        syntaxMarker: Color(red: 128/255, green: 120/255, blue: 148/255).opacity(0.48),
        codeBackground: Color(red: 236/255, green: 233/255, blue: 243/255),
        codeText: Color(red: 44/255, green: 38/255, blue: 64/255),
        codeKeyword: Color(red: 102/255, green: 62/255, blue: 224/255),
        codeString: Color(red: 24/255, green: 122/255, blue: 104/255),
        codeNumber: Color(red: 176/255, green: 86/255, blue: 114/255),
        codeComment: Color(red: 136/255, green: 129/255, blue: 156/255),
        border: Color(red: 215/255, green: 211/255, blue: 226/255),
        borderStrong: Color(red: 109/255, green: 74/255, blue: 255/255).opacity(0.32),
        shadowColor: Color(red: 25/255, green: 20/255, blue: 45/255),
        shadowOpacity: 0.06
    )

    public static func getDefinition(name: String, isDark: Bool) -> ThemeDefinition {
        switch name {
        case "Editorial", "Paper & Ink", "Midnight Rose":
            return isDark ? editorialDark : editorialLight
        case "Studio", "Graphite", "Classic Minimal", "Default", "Slate Minimal", "Monochrome", "Obsidian Black":
            return isDark ? studioDark : studioLight
        case "Botanical", "Forest":
            return isDark ? botanicalDark : botanicalLight
        case "Nocturne", "Catppuccin", "Rose Pine", "Nord", "Nord Arctic", "Solarized":
            return isDark ? nocturneDark : nocturneLight
        default:
            return isDark ? editorialDark : editorialLight
        }
    }
}

// MARK: - Dynamic Theme Engine & Backwards-Compatible Helpers
public struct ThemeColors {
    public static func definition(_ themeName: String, isDark: Bool = true) -> ThemeDefinition {
        ThemeLibrary.getDefinition(name: themeName, isDark: isDark)
    }

    public static func activeDefinition(isDark: Bool) -> ThemeDefinition {
        let name = UserDefaults.standard.string(forKey: "colorTheme") ?? AppColorTheme.editorial.rawValue
        return ThemeLibrary.getDefinition(name: name, isDark: isDark)
    }

    public static func primary(_ themeName: String, isDark: Bool = true) -> Color {
        definition(themeName, isDark: isDark).primary
    }

    public static func secondary(_ themeName: String, isDark: Bool = true) -> Color {
        definition(themeName, isDark: isDark).secondary
    }

    public static func appBackground(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).appBackground
    }

    public static func sidebarBackground(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).sidebarBackground
    }

    public static func panelBackground(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).panelBackground
    }

    public static func cardBackground(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).cardBackground
    }

    public static func cardBackgroundElevated(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).cardBackgroundElevated
    }

    public static func subtleBorder(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).border
    }

    public static func strongBorder(_ isDark: Bool, _ themeName: String) -> Color {
        definition(themeName, isDark: isDark).borderStrong
    }
}

// MARK: - Color Extensions (Theme-Aware Surfaces & Ink Ramp)
extension Color {
    public static let emerald = Color(red: 16/255, green: 185/255, blue: 129/255)
    public static let amber = Color(red: 245/255, green: 158/255, blue: 11/255)

    private static func activeTheme() -> String {
        UserDefaults.standard.string(forKey: "colorTheme") ?? AppColorTheme.editorial.rawValue
    }

    public static func appBackground(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.appBackground(isDark, themeName ?? activeTheme())
    }

    public static func panelBackground(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.panelBackground(isDark, themeName ?? activeTheme())
    }

    public static func sidebarBackground(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.sidebarBackground(isDark, themeName ?? activeTheme())
    }

    public static func cardBackground(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.cardBackground(isDark, themeName ?? activeTheme())
    }

    public static func cardBackgroundElevated(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.cardBackgroundElevated(isDark, themeName ?? activeTheme())
    }

    public static func subtleBorder(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.subtleBorder(isDark, themeName ?? activeTheme())
    }

    public static func strongBorder(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.strongBorder(isDark, themeName ?? activeTheme())
    }

    /// Label color for anything filled with the theme's primary accent.
    public static func onAccent(_ isDark: Bool, themeName: String? = nil) -> Color {
        let primary = ThemeColors.primary(themeName ?? activeTheme(), isDark: isDark)
        guard let rgb = NSColor(primary).usingColorSpace(.sRGB) else { return .white }
        func linear(_ c: CGFloat) -> CGFloat { c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        let luminance = 0.2126 * linear(rgb.redComponent) + 0.7152 * linear(rgb.greenComponent) + 0.0722 * linear(rgb.blueComponent)
        let contrastWithWhite = 1.05 / (luminance + 0.05)
        let contrastWithDark = (luminance + 0.05) / (0.0144 + 0.05)
        return contrastWithDark > contrastWithWhite ? Color(red: 22/255, green: 20/255, blue: 18/255) : .white
    }

    /// Secondary label color on the primary accent.
    public static func onAccentSecondary(_ isDark: Bool, themeName: String? = nil) -> Color {
        onAccent(isDark, themeName: themeName).opacity(0.75)
    }

    /// Subtle, native-feeling selection fill for sidebar rows.
    public static func sidebarSelection(_ isDark: Bool, themeName: String? = nil) -> Color {
        let primary = ThemeColors.primary(themeName ?? activeTheme(), isDark: isDark)
        return primary.opacity(isDark ? 0.16 : 0.11)
    }

    /// Subtle stroke for selected sidebar rows.
    public static func sidebarSelectionBorder(_ isDark: Bool, themeName: String? = nil) -> Color {
        let primary = ThemeColors.primary(themeName ?? activeTheme(), isDark: isDark)
        return primary.opacity(isDark ? 0.28 : 0.22)
    }

    // MARK: Theme-Aware Ink Ramp (each theme carries its own warm/cool/pine/plum ink!)

    /// Titles and headings.
    public static func appText(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.definition(themeName ?? activeTheme(), isDark: isDark).textPrimary
    }

    /// Running note text and table cells.
    public static func appTextBody(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.definition(themeName ?? activeTheme(), isDark: isDark).textBody
    }

    /// Quotes, excerpts and sub-headings.
    public static func appTextMuted(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.definition(themeName ?? activeTheme(), isDark: isDark).textMuted
    }

    /// Metadata: dates, counts, hints.
    public static func appTextSecondary(_ isDark: Bool, themeName: String? = nil) -> Color {
        ThemeColors.definition(themeName ?? activeTheme(), isDark: isDark).textSecondary
    }
}

// MARK: - Semantic Purpose Colors
public struct SemanticColor {
    public static let record = Color(red: 239/255, green: 68/255, blue: 68/255)
    public static let recordPulse = Color(red: 248/255, green: 113/255, blue: 113/255)
    public static let destructive = Color(red: 220/255, green: 38/255, blue: 38/255)

    public static let aiAccent = Color(red: 139/255, green: 92/255, blue: 246/255)
    public static let aiAccentGlow = Color(red: 168/255, green: 85/255, blue: 247/255)
    public static let aiAccentSurface = Color(red: 139/255, green: 92/255, blue: 246/255).opacity(0.12)

    public static let pdfBadge = Color(red: 100/255, green: 116/255, blue: 139/255)
    public static let pdfSurface = Color(red: 100/255, green: 116/255, blue: 139/255).opacity(0.12)
    public static let audioBadge = Color(red: 71/255, green: 85/255, blue: 105/255)
    public static let audioSurface = Color(red: 71/255, green: 85/255, blue: 105/255).opacity(0.12)
    public static let markdownBadge = Color(red: 100/255, green: 116/255, blue: 139/255)
    public static let markdownSurface = Color(red: 100/255, green: 116/255, blue: 139/255).opacity(0.12)

    public static let success = Color(red: 16/255, green: 185/255, blue: 129/255)
    public static let warning = Color(red: 245/255, green: 158/255, blue: 11/255)
    public static let info = Color(red: 56/255, green: 189/255, blue: 248/255)
}
