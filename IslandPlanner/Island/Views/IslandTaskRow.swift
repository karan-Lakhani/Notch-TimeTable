import SwiftUI

/// A task that can be checked and unchecked.
struct IslandTaskRow: View {
    let task: TaskItem
    /// Adds the day to the time, for lists not already grouped by day.
    var showsDay = false

    @Environment(IslandModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isHovering = false

    private var timeText: String? {
        let format = showsDay ? IslandText.dayAndTime : IslandText.time
        if let start = task.scheduledStart ?? task.scheduledEnd {
            guard let end = task.scheduledEnd, end > start else { return format(start) }
            return "\(format(start)) – \(IslandText.time(end))"
        }
        return task.deadline.map { "Due \(format($0))" }
    }

    var body: some View {
        if task.isLive {
            HStack(spacing: Spacing.xs) {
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
                VStack(alignment: .leading, spacing: 0) {
                    Text(task.title)
                        .font(Typography.body)
                        .strikethrough(task.isDone)
                        .foregroundStyle(
                            task.isDone ? Palette.islandSecondaryText : Palette.islandPrimaryText
                        )
                        .lineLimit(1)
                    if let timeText {
                        Text(timeText)
                            .font(Typography.countdown)
                            .foregroundStyle(Palette.islandSecondaryText)
                    }
                }
                Spacer(minLength: Spacing.xs)
                if let category = task.category {
                    Image(systemName: category.symbol)
                        .foregroundStyle(Color(storedHex: category.colorHex))
                        .accessibilityLabel(category.name)
                }
            }
            .padding(.horizontal, Spacing.xs)
            .padding(.vertical, Spacing.xxs)
            .background(
                Palette.islandPrimaryText.opacity(isHovering ? IslandLayout.fillOpacity : 0),
                in: .rect(cornerRadius: CornerRadius.card)
            )
            .onHover { isHovering = $0 }
        }
    }
}
