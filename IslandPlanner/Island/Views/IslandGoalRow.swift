import SwiftUI

/// One goal's title, count and bar.
struct IslandGoalRow: View {
    let goal: Goal

    var body: some View {
        let progress = ProgressEngine.goalProgress(goal)
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            HStack(spacing: Spacing.xs) {
                Text(goal.title)
                    .font(Typography.body)
                    .lineLimit(1)
                Spacer(minLength: Spacing.xs)
                Text("\(progress.completed)/\(progress.total)")
                    .font(Typography.countdown)
                    .foregroundStyle(Palette.islandSecondaryText)
            }
            IslandProgressBar(
                fraction: progress.fraction,
                tint: goal.category.map { Color(storedHex: $0.colorHex) }
                    ?? Palette.islandPrimaryText
            )
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(goal.title)
        .accessibilityValue("\(progress.completed) of \(progress.total)")
    }
}
