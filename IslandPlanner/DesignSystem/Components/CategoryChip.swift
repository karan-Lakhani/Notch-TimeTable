import SwiftUI

/// A small tinted label whose text stays readable in Light and Dark.
struct CategoryChip: View {
    let name: String
    let symbol: String
    let colorHex: String

    @Environment(\.colorScheme) private var colorScheme

    private static let tintAmount = 0.15

    /// The tint composited over an approximation of the window. It is opaque, so the text
    /// keeps its contrast on a highlighted row too.
    private var fill: RGBColor? {
        guard let tint = RGBColor(hex: colorHex) else { return nil }
        let base = colorScheme == .dark
            ? RGBColor(red: 0.16, green: 0.16, blue: 0.16)
            : RGBColor.white
        return base.mixed(with: tint, amount: Self.tintAmount)
    }

    private var textColor: Color {
        guard let tint = RGBColor(hex: colorHex), let fill else { return .primary }
        return tint.readable(on: fill).color
    }

    var body: some View {
        Label(name, systemImage: symbol)
            .font(Typography.caption)
            .foregroundStyle(textColor)
            .padding(.horizontal, Spacing.xs)
            .padding(.vertical, Spacing.xxs)
            .background(
                fill?.color ?? .clear,
                in: .rect(cornerRadius: CornerRadius.chip)
            )
            .lineLimit(1)
    }
}
