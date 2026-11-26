import SwiftUI

/// The earliest open task due today: its check, deadline and how many more there are.
struct IslandDueLine: View {
    let task: TaskItem
    let moreCount: Int
    /// The deadline went by earlier today.
    let isPassed: Bool

    @Environment(IslandModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if task.isLive, let deadline = task.deadline {
            HStack(spacing: Spacing.s) {
                IslandCompleteButton(
                    name: task.title,
                    isDone: task.isDone,
                    tint: task.category.map { Color(storedHex: $0.colorHex) }
                        ?? Palette.islandPrimaryText
                ) {
                    withAnimation(reduceMotion ? nil : Motion.celebrate) {
                        model.toggleDone(task)
                    }
                }
                // Centred under the progress ring, so the text lines up with Now and Next.
                .frame(width: IslandLayout.progressRingDiameter)

                Button(action: showToday) {
                    details(deadline)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(spokenLabel(deadline))
                .accessibilityHint("Shows today’s tasks")
            }
        }
    }

    private func details(_ deadline: Date) -> some View {
        HStack(spacing: Spacing.xs) {
            Text("Due today")
                .font(Typography.caption)
                .foregroundStyle(Palette.islandSecondaryText)
                .fixedSize()
            Text(task.title)
                .font(Typography.body)
                .lineLimit(1)
            Spacer(minLength: Spacing.xs)
            if isPassed {
                // The icon carries the colour; the words stay readable on black.
                Image(systemName: "exclamationmark.circle.fill")
                    .foregroundStyle(Palette.alert)
            }
            Text(isPassed ? "Was due \(IslandText.time(deadline))" : IslandText.time(deadline))
                .font(Typography.countdown)
                .foregroundStyle(
                    isPassed ? Palette.islandPrimaryText : Palette.islandSecondaryText
                )
                .fixedSize()
            if moreCount > 0 {
                Text("+\(moreCount) more")
                    .font(Typography.caption)
                    .foregroundStyle(Palette.islandSecondaryText)
                    .fixedSize()
            }
        }
        .contentShape(.rect)
    }

    private func spokenLabel(_ deadline: Date) -> String {
        let when = isPassed ? "was due today at" : "due today at"
        let more = moreCount > 0 ? ", and \(moreCount) more due today" : ""
        return "\(task.title), \(when) \(IslandText.time(deadline))\(more)"
    }

    private func showToday() {
        model.tab = .today
        model.onShowPanel()
    }
}
