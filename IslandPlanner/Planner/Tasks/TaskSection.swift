import SwiftUI

/// One group of tasks inside a list. Draws nothing when the group is empty.
struct TaskSection: View {
    let title: String
    let tasks: [TaskItem]
    var isOverdue = false
    var showsProject = true
    let selection: UUID?
    let onToggle: (TaskItem) -> Void
    let onEdit: (UUID) -> Void
    let onDelete: (UUID) -> Void

    var body: some View {
        if !tasks.isEmpty {
            Section(title) {
                ForEach(tasks) { task in
                    TaskRow(
                        task: task,
                        isOverdue: isOverdue,
                        isSelected: selection == task.id,
                        showsProject: showsProject,
                        onToggle: { onToggle(task) },
                        onEdit: { onEdit(task.id) },
                        onDelete: { onDelete(task.id) }
                    )
                    .tag(task.id)
                }
            }
        }
    }
}
