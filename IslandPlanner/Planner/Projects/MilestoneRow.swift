import SwiftUI

struct MilestoneRow: View {
    let milestone: Milestone
    let isSelected: Bool
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ActionRow(
            name: milestone.title,
            isSelected: isSelected,
            onEdit: onEdit,
            onDelete: onDelete
        ) {
            CompletionButton(name: milestone.title, isDone: milestone.isDone, action: onToggle)
            Text(milestone.title)
                .font(Typography.body)
                .strikethrough(milestone.isDone)
                .foregroundStyle(milestone.isDone ? .secondary : .primary)
            if let dueDate = milestone.dueDate {
                Label(dueDate.formatted(date: .abbreviated, time: .omitted), systemImage: "flag")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
