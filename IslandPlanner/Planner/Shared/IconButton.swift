import SwiftUI

/// A borderless icon button with a hover state. `title` is its tooltip and VoiceOver label.
struct IconButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .padding(Spacing.xxs)
            .background(
                .quaternary.opacity(isHovering ? 1 : 0),
                in: .rect(cornerRadius: CornerRadius.chip)
            )
            .onHover { isHovering = $0 }
            .animation(Motion.hover, value: isHovering)
            .help(title)
    }
}
