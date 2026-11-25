import SwiftUI

/// A circular gauge from 0 to 1.
struct IslandRing: View {
    let fraction: Double
    let tint: Color
    let diameter: CGFloat
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    Palette.islandPrimaryText.opacity(IslandLayout.trackOpacity),
                    lineWidth: lineWidth
                )
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .frame(width: diameter, height: diameter)
    }
}
