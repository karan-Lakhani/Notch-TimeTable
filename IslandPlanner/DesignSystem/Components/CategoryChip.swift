import SwiftUI

/// A small tinted label whose text stays readable in Light and Dark.
struct CategoryChip: View {
    let name: String
    let symbol: String
    let colorHex: String

    @Environment(\.colorScheme) private var colorScheme

    private static let tintAmount = 0.15

    private var textColor: Color {
        guard let tint = RGBColor(hex: colorHex) else { return .primary }
        // Approximates the window behind the chip, then composites the tint over it.
        let base = colorScheme == .dark
            ? RGBColor(red: 0.16, green: 0.16, blue: 0.16)
            : RGBColor.white
        return tint.readable(on: base.mixed(with: tint, amount: Self.tintAmount)).color
    }

    var body: some View {
        Label(name, systemImage: symbol)
            .font(Typography.caption)
            .foregroundStyle(textColor)
            .padding(.horizontal, Spacing.xs)
            .padding(.vertical, Spacing.xxs)
            .background(
                Color(storedHex: colorHex).opacity(Self.tintAmount),
                in: .rect(cornerRadius: CornerRadius.chip)
            )
            .lineLimit(1)
    }
}
