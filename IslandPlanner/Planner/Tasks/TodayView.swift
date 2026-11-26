import SwiftData
import SwiftUI

/// Tasks grouped as overdue, today, other open and done. Missed routine blocks are left
/// out; they stay on the week grid.
struct TodayView: View {
    @Query(sort: \TaskItem.createdAt) private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selection: UUID?
    @State private var editor: EditorRoute<TaskDraft>?

    private var actions: TaskActions {
        TaskActions(context: modelContext, undoManager: undoManager, reduceMotion: reduceMotion)
    }

    var body: some View {
        VStack(spacing: 0) {
            QuickAddBar()
            Divider()
            if tasks.isEmpty {
                EmptyStateView(
                    symbol: PlannerSection.today.symbol,
                    message: PlannerSection.today.emptyMessage,
                    actionTitle: "New Task",
                    action: add
                )
            } else {
                // Redraws each minute so tasks move to Overdue while the window is open.
                TimelineView(.everyMinute) { timeline in
                    content(appState.scheduleEngine.buckets(for: tasks, now: timeline.date))
                }
            }
        }
        .toolbar {
            Button("New Task", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Task (Command-N)")
        }
        .sheet(item: $editor, content: TaskEditorSheet.init)
    }

    @ViewBuilder
    private func content(_ buckets: TaskBuckets) -> some View {
        let shown = buckets.overdue + buckets.today + buckets.otherOpen + buckets.done
        if shown.isEmpty {
            EmptyStateView(
                symbol: PlannerSection.today.symbol,
                message: "Nothing to do.",
                actionTitle: "New Task",
                action: add
            )
        } else {
            list(buckets, shown: shown)
        }
    }

    private func list(_ buckets: TaskBuckets, shown: [TaskItem]) -> some View {
        List(selection: $selection) {
            section("Overdue", buckets.overdue, isOverdue: true)
            section("Today", buckets.today)
            section("Other open", buckets.otherOpen)
            section("Done", buckets.done)
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let id = ids.first, let task = task(id) {
                Button(task.isDone ? "Mark Not Done" : "Mark Done") { actions.toggleDone(task) }
                Button("Edit") { edit(id) }
                Button("Delete", role: .destructive) { delete(id) }
            }
        } primaryAction: { ids in
            if let id = ids.first {
                edit(id)
            }
        }
        .onDeleteCommand {
            // A selected block can turn into a missed one and leave the list.
            if let selection, shown.contains(where: { $0.id == selection }) {
                delete(selection)
            }
        }
    }

    private func section(_ title: String, _ tasks: [TaskItem], isOverdue: Bool = false) -> TaskSection {
        TaskSection(
            title: title,
            tasks: tasks,
            isOverdue: isOverdue,
            selection: selection,
            onToggle: actions.toggleDone,
            onEdit: edit,
            onDelete: delete
        )
    }

    private func task(_ id: UUID) -> TaskItem? {
        tasks.first { $0.id == id }
    }

    private func add() {
        editor = EditorRoute(draft: TaskDraft(calendar: appState.calendar))
    }

    private func edit(_ id: UUID) {
        guard let task = task(id) else { return }
        editor = EditorRoute(targetID: id, draft: TaskDraft(task, calendar: appState.calendar))
    }

    private func delete(_ id: UUID) {
        guard let task = task(id) else { return }
        if selection == id { selection = nil }
        actions.delete(task)
    }
}
