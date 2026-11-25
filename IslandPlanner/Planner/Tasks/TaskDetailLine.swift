import SwiftUI

/// The second line of a task row. Empty for a task with no details.
struct TaskDetailLine: View {
    let task: TaskItem
    let isOverdue: Bool
    let showsProject: Bool

    private var scheduleText: String? {
        guard let start = task.scheduledStart ?? task.scheduledEnd else { return nil }
        guard let end = task.scheduledEnd, end > start else {
            return start.formatted(date: .abbreviated, time: .shortened)
        }
        return (start..<end).formatted(date: .abbreviated, time: .shortened)
    }

    var body: some View {
        HStack(spacing: Spacing.xs) {
            if let category = task.category {
                CategoryChip(
                    name: category.name,
                    symbol: category.symbol,
                    colorHex: category.colorHex
                )
            }
            if showsProject, let project = task.project {
                Label(project.name, systemImage: "folder")
            }
            if let scheduleText {
                Label(scheduleText, systemImage: "clock")
            }
            if let deadline = task.deadline {
                Label(
                    "Due \(deadline.formatted(date: .abbreviated, time: .shortened))",
                    systemImage: "flag"
                )
            }
            if isOverdue {
                // The icon carries the colour; the word stays in a readable text colour.
                Label {
                    Text("Overdue")
                        .foregroundStyle(.primary)
                } icon: {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(Palette.alert)
                }
            }
        }
        .font(Typography.caption)
        .foregroundStyle(.secondary)
        .lineLimit(1)
    }
}
