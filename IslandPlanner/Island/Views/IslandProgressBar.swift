import SwiftUI

/// A bar filled from 0 to 1. Drawn by hand because system controls turn grey in a window
/// that is not key, which the Island's usually is not.
struct IslandProgressBar: View {
    let fraction: Double
    let tint: Color

    var body: some View {
        Capsule()
            .fill(Palette.islandPrimaryText.opacity(IslandLayout.trackOpacity))
            .overlay {
                // Scaled rather than measured, so no GeometryReader is needed.
                Rectangle()
                    .fill(tint)
                    .scaleEffect(x: fraction, anchor: .leading)
            }
            .clipShape(.capsule)
            .frame(height: IslandLayout.progressBarHeight)
    }
}
