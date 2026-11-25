import SwiftUI

/// A symbol button on black, with a hover highlight and its title for VoiceOver.
struct IslandIconButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .padding(Spacing.xs)
                .background(
                    Palette.islandPrimaryText.opacity(isHovering ? IslandLayout.fillOpacity : 0),
                    in: .rect(cornerRadius: CornerRadius.chip)
                )
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(title)
    }
}
