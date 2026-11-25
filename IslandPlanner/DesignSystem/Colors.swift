import SwiftUI

/// An sRGB colour with the WCAG maths needed to keep category colours readable.
struct RGBColor: Hashable, Sendable {
    var red: Double
    var green: Double
    var blue: Double

    static let black = RGBColor(red: 0, green: 0, blue: 0)
    static let white = RGBColor(red: 1, green: 1, blue: 1)

    init(red: Double, green: Double, blue: Double) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Accepts `#RRGGBB` or `RRGGBB`; returns nil for anything else.
    init?(hex: String) {
        let digits = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard digits.count == 6,
              digits.allSatisfy(\.isHexDigit),
              let value = UInt32(digits, radix: 16)
        else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    /// The sRGB value of a picked colour, clamped for wide-gamut choices.
    init?(_ color: Color) {
        guard let converted = NSColor(color).usingColorSpace(.sRGB) else { return nil }
        func clamp(_ channel: CGFloat) -> Double { min(max(Double(channel), 0), 1) }
        self.init(
            red: clamp(converted.redComponent),
            green: clamp(converted.greenComponent),
            blue: clamp(converted.blueComponent)
        )
    }

    /// `#RRGGBB`, the format models store.
    var hex: String {
        func byte(_ channel: Double) -> Int { Int((channel * 255).rounded()) }
        return String(format: "#%02X%02X%02X", byte(red), byte(green), byte(blue))
    }

    var relativeLuminance: Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    func contrastRatio(with other: RGBColor) -> Double {
        let lighter = max(relativeLuminance, other.relativeLuminance)
        let darker = min(relativeLuminance, other.relativeLuminance)
        return (lighter + 0.05) / (darker + 0.05)
    }

    func mixed(with other: RGBColor, amount: Double) -> RGBColor {
        RGBColor(
            red: red + (other.red - red) * amount,
            green: green + (other.green - green) * amount,
            blue: blue + (other.blue - blue) * amount
        )
    }

    /// The closest shade of this colour that reads as text on `background` (black or white
    /// extremes guarantee a solution for those backgrounds).
    func readable(on background: RGBColor, minimumRatio: Double = 4.5) -> RGBColor {
        let target: RGBColor =
            background.contrastRatio(with: .white) > background.contrastRatio(with: .black)
            ? .white : .black
        for step in 0...100 {
            let candidate = mixed(with: target, amount: Double(step) / 100)
            if candidate.contrastRatio(with: background) >= minimumRatio {
                return candidate
            }
        }
        return target
    }

    var color: Color {
        Color(.sRGB, red: red, green: green, blue: blue)
    }
}

/// Default category colours (CLAUDE.md §5). Use these raw for fills, dots and bars;
/// for text, go through `RGBColor.readable(on:)`.
enum CategoryPalette: String, CaseIterable, Sendable {
    case coursework = "#5E5CE6"
    case jobHunt = "#30D158"
    case linkedIn = "#0A84FF"
    case clientWork = "#FF9F0A"
    case health = "#FF375F"
    case personal = "#BF5AF2"

    var hex: String { rawValue }
}

enum Palette {
    static let islandBackground = Color.black
    static let islandPrimaryText = Color.white
    static let islandSecondaryText = Color.white.opacity(0.7)
    static let alert = Color.red
}
