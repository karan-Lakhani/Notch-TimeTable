import SwiftUI

/// One task: its check, title, category, project and dates.
struct TaskRow: View {
    let task: TaskItem
    var isOverdue = false
    var isSelected = false
    var showsProject = true
    let onToggle: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ActionRow(
            name: task.title,
            isSelected: isSelected,
            onEdit: onEdit,
            onDelete: onDelete
        ) {
            CompletionButton(name: task.title, isDone: task.isDone, action: onToggle)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(task.title)
                    .font(Typography.body)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? .secondary : .primary)
                TaskDetailLine(task: task, isOverdue: isOverdue, showsProject: showsProject)
            }
        }
    }
}
