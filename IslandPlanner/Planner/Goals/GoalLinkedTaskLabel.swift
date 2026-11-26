import SwiftUI

/// A task's title, with its date to tell repeated blocks apart.
struct GoalLinkedTaskLabel: View {
    let task: TaskItem

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Text(task.title)
                .lineLimit(1)
            if let date = task.scheduledStart ?? task.deadline {
                Text(date.formatted(date: .abbreviated, time: .shortened))
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
            if task.isDone {
                Label("Done", systemImage: "checkmark.circle.fill")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
