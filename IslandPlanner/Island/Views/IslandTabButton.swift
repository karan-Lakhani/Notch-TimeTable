import SwiftUI

/// One tab of the panel.
struct IslandTabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @State private var isHovering = false

    private var fillOpacity: Double {
        if isSelected { return IslandLayout.trackOpacity }
        return isHovering ? IslandLayout.fillOpacity : 0
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(Typography.islandTitle)
                .foregroundStyle(isSelected ? Palette.islandPrimaryText : Palette.islandSecondaryText)
                .padding(.horizontal, Spacing.s)
                .padding(.vertical, Spacing.xxs)
                .background(Palette.islandPrimaryText.opacity(fillOpacity), in: .capsule)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
