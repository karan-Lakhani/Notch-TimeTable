import SwiftUI

/// One preset colour, ringed and ticked when chosen.
struct ColorSwatch: View {
    let preset: CategoryPalette
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    private var name: String {
        switch preset {
        case .coursework: "Indigo"
        case .jobHunt: "Green"
        case .linkedIn: "Blue"
        case .clientWork: "Orange"
        case .health: "Pink"
        case .personal: "Purple"
        }
    }

    /// Black or white, whichever reads better on the swatch.
    private var tickColor: Color {
        guard let fill = RGBColor(hex: preset.hex) else { return .primary }
        return fill.contrastRatio(with: .white) > fill.contrastRatio(with: .black)
            ? RGBColor.white.color
            : RGBColor.black.color
    }

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(Color(storedHex: preset.hex))
                .frame(width: Spacing.l, height: Spacing.l)
                .overlay {
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(Typography.caption.bold())
                            .foregroundStyle(tickColor)
                    }
                }
                .padding(Spacing.xxs)
                .overlay {
                    Circle()
                        .strokeBorder(.secondary.opacity(isSelected || isHovering ? 1 : 0))
                }
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .animation(Motion.hover, value: isHovering)
        .help(name)
        .accessibilityLabel(name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
