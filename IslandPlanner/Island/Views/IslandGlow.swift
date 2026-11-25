import SwiftUI

/// An approximation of an inner glow along the sides and bottom of the Island. The real
/// outline is private to DynamicNotchKit.
struct IslandGlow: View {
    let tint: Color

    private var outline: UnevenRoundedRectangle {
        UnevenRoundedRectangle(
            bottomLeadingRadius: IslandLayout.notchBottomRadius,
            bottomTrailingRadius: IslandLayout.notchBottomRadius,
            style: .continuous
        )
    }

    var body: some View {
        outline
            .stroke(tint, lineWidth: IslandLayout.glowWidth)
            .blur(radius: IslandLayout.glowBlur)
            .opacity(IslandLayout.glowOpacity)
            .clipShape(outline)
            // Fades out towards the top, where there is no edge to light.
            .mask {
                LinearGradient(
                    colors: [.clear, Palette.islandBackground],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
