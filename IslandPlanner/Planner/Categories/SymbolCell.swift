import SwiftUI

struct SymbolCell: View {
    let choice: SymbolChoice
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: choice.symbol)
                .frame(width: Spacing.xl, height: Spacing.xl)
                .background(
                    .quaternary.opacity(isSelected || isHovering ? 1 : 0),
                    in: .rect(cornerRadius: CornerRadius.chip)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: CornerRadius.chip)
                        .strokeBorder(.tint.opacity(isSelected ? 1 : 0))
                }
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .animation(Motion.hover, value: isHovering)
        .help(choice.name)
        .accessibilityLabel(choice.name)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
