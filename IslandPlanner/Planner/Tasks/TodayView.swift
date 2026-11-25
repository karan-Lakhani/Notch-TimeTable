import SwiftData
import SwiftUI

/// All tasks, grouped as overdue, today, other open and done.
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
                    list(appState.scheduleEngine.buckets(for: tasks, now: timeline.date))
                }
            }
        }
        .toolbar {
            Button("New Task", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Task (Command-N)")
        }
        .sheet(item: $editor) { route in
            TaskEditorSheet(route: route)
        }
    }

    private func list(_ buckets: TaskBuckets) -> some View {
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
            if let selection {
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
