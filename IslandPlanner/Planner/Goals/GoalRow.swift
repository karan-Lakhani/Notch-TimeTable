import SwiftUI

/// One goal: title, progress bar and one-click progress steps.
struct GoalRow: View {
    let goal: Goal
    let isSelected: Bool
    /// Receives +1 or -1.
    let onStep: (Int) -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        let progress = ProgressEngine.goalProgress(goal)
        let isHit = progress.completed >= progress.total
        let progressText = "\(progress.completed) of \(progress.total)"

        ActionRow(
            name: goal.title,
            isSelected: isSelected,
            onEdit: onEdit,
            onDelete: onDelete
        ) {
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                HStack(spacing: Spacing.xs) {
                    Text(goal.title)
                        .font(Typography.body)
                    if let category = goal.category {
                        CategoryChip(
                            name: category.name,
                            symbol: category.symbol,
                            colorHex: category.colorHex
                        )
                    }
                    if isHit {
                        Label("Goal hit", systemImage: "checkmark.seal.fill")
                            .font(Typography.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                ProgressView(value: progress.fraction)
                    .tint(goal.category.map { Color(storedHex: $0.colorHex) })
                    .accessibilityLabel("\(goal.title) progress")
                    .accessibilityValue(progressText)
                if !goal.linkedTasks.isEmpty {
                    Label(
                        "\(goal.completedLinkedTasks) of ^[\(goal.linkedTasks.count) linked task](inflect: true) done",
                        systemImage: "link"
                    )
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                }
            }
            Text("\(progress.completed)/\(progress.total)")
                .font(Typography.body.monospacedDigit())
                .accessibilityHidden(true)
            HStack(spacing: Spacing.xxs) {
                IconButton(title: "Decrease \(goal.title)", symbol: "minus.circle") {
                    onStep(-1)
                }
                .disabled(progress.completed == 0)
                IconButton(title: "Increase \(goal.title)", symbol: "plus.circle") {
                    onStep(1)
                }
                .disabled(isHit)
            }
        }
    }
}
