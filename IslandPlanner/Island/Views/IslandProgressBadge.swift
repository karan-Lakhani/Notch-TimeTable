import SwiftUI

/// Today's progress as a ring around the count.
struct IslandProgressBadge: View {
    let progress: ProgressSummary

    var body: some View {
        IslandRing(
            fraction: progress.fraction,
            tint: Palette.islandPrimaryText,
            diameter: IslandLayout.progressRingDiameter,
            lineWidth: IslandLayout.progressRingWidth
        )
        .overlay {
            Text("\(progress.completed)/\(progress.total)")
                .font(Typography.countdown)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .padding(Spacing.xs)
        }
        .accessibilityElement()
        .accessibilityLabel("Today’s progress")
        .accessibilityValue("\(progress.completed) of \(progress.total) done")
    }
}
