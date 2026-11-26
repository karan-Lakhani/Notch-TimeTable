import SwiftUI

/// "Now" or "Next" with the task's colour, title and a trailing time.
struct IslandAgendaLine<Detail: View>: View {
    let caption: String
    let task: TaskItem?
    let emptyText: String
    let isCurrent: Bool
    @ViewBuilder let detail: Detail

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Text(caption)
                .font(Typography.caption)
                .foregroundStyle(Palette.islandSecondaryText)
                .frame(width: IslandLayout.captionWidth, alignment: .leading)
            if let task, task.isLive {
                IslandCategoryDot(category: task.category, isFilled: isCurrent)
                Text(task.title)
                    .font(isCurrent ? Typography.islandTitle : Typography.body)
                    .lineLimit(1)
                Spacer(minLength: Spacing.xs)
                detail
            } else {
                Text(emptyText)
                    .font(Typography.body)
                    .foregroundStyle(Palette.islandSecondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
