import SwiftUI
import UIKit

/// Lingraph's semantic tokens. Screens use these only: no raw colours or magic numbers.
/// Same relationships as Memora's "gamified minimalism", retuned to Japanese indigo (藍).
enum LingraphDesign {
    enum Colors {
        static let primary = adaptive(light: 0x3E55D6, dark: 0x91A0FF, increasedLight: 0x2C41B8, increasedDark: 0xACB8FF)
        static let onPrimary = adaptive(light: 0xFFFFFF, dark: 0x12131A, increasedLight: 0xFFFFFF, increasedDark: 0x0A0A0D)
        static let background = adaptive(light: 0xF7F7F9, dark: 0x101114, increasedLight: 0xF4F4F7, increasedDark: 0x0D0E11)
        static let surface = adaptive(light: 0xFFFFFF, dark: 0x1C1D21, increasedLight: 0xFFFFFF, increasedDark: 0x202126)
        static let surfaceSecondary = adaptive(light: 0xF0F0F3, dark: 0x24252B, increasedLight: 0xECECF0, increasedDark: 0x2A2B31)
        static let fill = adaptive(light: 0xEFEFF2, dark: 0x282A31, increasedLight: 0xE2E2E7, increasedDark: 0x33343A)
        static let fillStrong = adaptive(light: 0xDEDEE4, dark: 0x3B3C43, increasedLight: 0xD4D4DB, increasedDark: 0x46474F)
        static let separator = adaptive(light: 0xE5E5EB, dark: 0x2E2F36, increasedLight: 0xC8C8D0, increasedDark: 0x505159)
        static let label = adaptive(light: 0x14141A, dark: 0xFFFFFF, increasedLight: 0x15151A, increasedDark: 0xFFFFFF)
        static let labelSecondary = adaptive(light: 0x676771, dark: 0xD0D0D7, increasedLight: 0x53535C, increasedDark: 0xE1E1E7)
        static let labelTertiary = adaptive(light: 0x85858F, dark: 0xB2B2BA, increasedLight: 0x707079, increasedDark: 0xC8C8CF)
        static let success = adaptive(light: 0x2FA75B, dark: 0x59D17E, increasedLight: 0x1F8745, increasedDark: 0x72E493)
        static let warning = adaptive(light: 0xE67E17, dark: 0xFFA04A, increasedLight: 0xB85F08, increasedDark: 0xFFB46E)
        static let error = adaptive(light: 0xD93D43, dark: 0xFF6468, increasedLight: 0xB8242C, increasedDark: 0xFF8588)
        static let info = adaptive(light: 0x337EDC, dark: 0x65A8F6, increasedLight: 0x2365B7, increasedDark: 0x83BCFF)
        /// Canvas paper for handwriting: always light enough for dark ink to read.
        static let paper = adaptive(light: 0xFFFFFF, dark: 0x24252B, increasedLight: 0xFFFFFF, increasedDark: 0x2A2B31)
        static let ink = adaptive(light: 0x14141A, dark: 0xF4F4F7, increasedLight: 0x000000, increasedDark: 0xFFFFFF)

        static let selectedFill = primary.opacity(0.10)
        static let iconTint = primary.opacity(0.10)
        static let errorFill = error.opacity(0.12)
        static let successFill = success.opacity(0.12)
        static let warningFill = warning.opacity(0.12)

        static func adaptive(light: UInt32, dark: UInt32, increasedLight: UInt32, increasedDark: UInt32) -> Color {
            Color(uiColor: UIColor { traits in
                let isDark = traits.userInterfaceStyle == .dark
                let isIncreased = traits.accessibilityContrast == .high
                let value: UInt32 = switch (isDark, isIncreased) {
                case (false, false): light
                case (true, false): dark
                case (false, true): increasedLight
                case (true, true): increasedDark
                }
                return UIColor(lingraphHex: value)
            })
        }
    }

    /// Soft tints for artwork, tiles and set identity only — never for status.
    enum Illustration {
        static let mint = Colors.adaptive(light: 0xCFF5DF, dark: 0x1D4A34, increasedLight: 0xA9E8C0, increasedDark: 0x2A6447)
        static let lavender = Colors.adaptive(light: 0xE6E9FF, dark: 0x2A2F5C, increasedLight: 0xD0D5FF, increasedDark: 0x3D447C)
        static let sakura = Colors.adaptive(light: 0xFFDCE5, dark: 0x5A2A3A, increasedLight: 0xFFC4D3, increasedDark: 0x74384C)
        /// Butter turns deep blue in dark mode on purpose: yellow looks muddy on dark.
        static let butter = Colors.adaptive(light: 0xFFE67A, dark: 0x203C60, increasedLight: 0xF5D34D, increasedDark: 0x294C78)
        static let softButter = Colors.adaptive(light: 0xFFF0B3, dark: 0x203C60, increasedLight: 0xF5D34D, increasedDark: 0x294C78)
        /// Nori (seaweed) green-black for the mascot's band.
        static let nori = Colors.adaptive(light: 0x1E2B2A, dark: 0x0E1716, increasedLight: 0x0F1A19, increasedDark: 0x050A0A)
        static let rice = Colors.adaptive(light: 0xFFFFFF, dark: 0xF4F2EC, increasedLight: 0xFFFFFF, increasedDark: 0xFFFFFF)

        static func tint(for id: String, large: Bool = false) -> Color {
            let palette = [mint, large ? softButter : butter, sakura, lavender]
            return palette[id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) } % palette.count]
        }

        static func tint(for script: KanaScript) -> Color { script == .hiragana ? sakura : mint }
    }

    enum Typography {
        static let largeTitle = Font.largeTitle.weight(.heavy)
        static let screenTitle = Font.title2.weight(.heavy)
        static let question = Font.title.weight(.heavy)
        static let headline = Font.headline.weight(.bold)
        static let body = Font.body
        static let subheadline = Font.subheadline
        static let footnote = Font.footnote
        static let sectionCaption = Font.caption.weight(.bold)
        /// Kana glyphs scale with Dynamic Type from a large base.
        static func glyph(_ size: CGFloat, relativeTo style: Font.TextStyle = .largeTitle) -> Font {
            .system(size: size, weight: .medium, design: .rounded)
        }
    }

    enum Spacing {
        static let xSmall: CGFloat = 4
        static let small: CGFloat = 8
        static let medium: CGFloat = 12
        static let large: CGFloat = 16
        static let xLarge: CGFloat = 20
        static let section: CGFloat = 26
        static let screenHorizontal: CGFloat = 20
        static let minimumTapTarget: CGFloat = 44
        static let primaryControlHeight: CGFloat = 52
        static let readableWidth: CGFloat = 560
    }

    enum Radius {
        static let tile: CGFloat = 12
        static let card: CGFloat = 20
        static let largeTile: CGFloat = 24
        static let sheet: CGFloat = 28
        static let pill: CGFloat = 999
    }

    enum Border {
        static let hairline: CGFloat = 0.5
        static let regular: CGFloat = 1
        static let selected: CGFloat = 2
    }

    enum Motion {
        static let quickDuration = 0.16
        static let standardDuration = 0.24

        static func quick(_ reduceMotion: Bool) -> Animation? { reduceMotion ? nil : .easeOut(duration: quickDuration) }
        static func standard(_ reduceMotion: Bool) -> Animation? {
            reduceMotion ? .easeInOut(duration: 0.12) : .easeInOut(duration: standardDuration)
        }
        static func cardTurn(_ reduceMotion: Bool) -> Animation? { reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.86) }
    }
}

extension UIColor {
    convenience init(lingraphHex hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}

private struct ElevationModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    func body(content: Content) -> some View {
        // Grouped, so only the card casts a shadow and texts stay crisp.
        content.compositingGroup().shadow(color: .black.opacity(colorScheme == .dark ? 0.40 : 0.08),
                       radius: colorScheme == .dark ? 2 : 8, x: 0, y: colorScheme == .dark ? 1 : 4)
    }
}

extension View {
    func lingraphElevation() -> some View { modifier(ElevationModifier()) }

    /// The standard white card.
    func surfaceCard(padding: CGFloat = LingraphDesign.Spacing.large, radius: CGFloat = LingraphDesign.Radius.card) -> some View {
        self.padding(padding)
            .background(LingraphDesign.Colors.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .lingraphElevation()
    }

    /// Caps line length on wide screens and centres the column.
    func readableColumn() -> some View {
        frame(maxWidth: LingraphDesign.Spacing.readableWidth).frame(maxWidth: .infinity)
    }
}
