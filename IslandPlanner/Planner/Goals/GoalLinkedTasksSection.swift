import SwiftData
import SwiftUI

/// Checkboxes for the tasks that count towards a goal.
struct GoalLinkedTasksSection: View {
    @Binding var draft: GoalDraft

    @State private var search = ""
    @Query(sort: \TaskItem.createdAt) private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState

    /// Already linked tasks first, then overdue, today, other open and done. Ticking a box
    /// does not move its row.
    private var rows: [TaskItem] {
        let buckets = appState.scheduleEngine.buckets(for: tasks, now: .now)
        let ordered = buckets.overdue + buckets.today + buckets.otherOpen + buckets.done
        let linked = ordered.filter { draft.originalTaskIDs.contains($0.id) }
        let others = ordered.filter { !draft.originalTaskIDs.contains($0.id) }
        let wanted = search.trimmingCharacters(in: .whitespaces)
        return (linked + others).filter {
            wanted.isEmpty || $0.title.localizedStandardContains(wanted)
        }
    }

    var body: some View {
        Section("Linked tasks") {
            if tasks.isEmpty {
                Label("No tasks to link yet.", systemImage: "checklist")
                    .foregroundStyle(.secondary)
            } else {
                TextField("Search tasks", text: $search)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: Spacing.xs) {
                        ForEach(rows) { task in
                            Toggle(isOn: $draft[isLinked: task.id]) {
                                GoalLinkedTaskLabel(task: task)
                            }
                            .toggleStyle(.checkbox)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(height: PlannerLayout.linkedTaskListHeight)
                Text("^[\(draft.linkedTaskIDs.count) task](inflect: true) linked. Completed ones count towards progress.")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
