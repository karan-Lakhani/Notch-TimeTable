import SwiftData
import SwiftUI

/// The seven-day time grid. Blocks are tasks with a scheduled start; deadlines without a
/// block that day sit in the Due row above.
struct WeekView: View {
    @Query(sort: \TaskItem.createdAt) private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager

    @State private var offset = 0
    @State private var editor: EditorRoute<TaskDraft>?
    @State private var drag = WeekDragModel()
    @State private var isDueExpanded = false

    private var actions: WeekActions {
        WeekActions(context: modelContext, engine: appState.scheduleEngine, undoManager: undoManager)
    }

    var body: some View {
        // Redraws each minute for the time line, today and the week boundary.
        TimelineView(.everyMinute) { timeline in
            content(week: shownWeek(now: timeline.date))
        }
        .toolbar {
            Button("New Block", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Block (Command-N)")
        }
        .sheet(item: $editor, content: TaskEditorSheet.init)
        .onChange(of: offset) {
            drag.cancel()
            isDueExpanded = false
        }
    }

    private func content(week: ShownWeek) -> some View {
        let days = week.days
        let pieces = WeekPiece.pieces(for: tasks, days: days, engine: week.engine)
        let due = DueChip.columns(for: tasks, days: days, pieces: pieces, engine: week.engine)
        let hasDeadlines = due.contains { !$0.isEmpty }

        return VStack(spacing: 0) {
            WeekHeaderBar(offset: $offset, label: week.label)
            // A week with only deadlines is not empty.
            if pieces.isEmpty && !hasDeadlines {
                emptyBanner
            }
            WeekDayHeader(days: days, now: week.now) { day in
                openNew(week.defaultSpan(on: day))
            }
            if hasDeadlines {
                Divider()
                WeekDueRow(
                    days: days,
                    columns: due,
                    isExpanded: $isDueExpanded,
                    onEvent: handle
                )
            }
            Divider()
            WeekGrid(
                pieces: pieces,
                days: days,
                now: week.now,
                engine: week.engine,
                drag: drag,
                onCreate: openNew,
                onEvent: { handle($0.taskID, $1) },
                onDragEnded: finishDrag
            )
        }
        // A dragged block can vanish, taking its gesture's ending with it.
        .onChange(of: pieces.map(\.taskID)) { _, ids in
            if let dragged = drag.draggedTaskID, !ids.contains(dragged) {
                drag.cancel()
            }
        }
    }

    /// Small, so the grid stays usable for dragging out the first block.
    private var emptyBanner: some View {
        HStack(spacing: Spacing.xs) {
            Label(PlannerSection.week.emptyMessage, systemImage: PlannerSection.week.symbol)
                .foregroundStyle(.secondary)
            Spacer()
            Button("New Block", action: add)
                .buttonStyle(.borderedProminent)
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.xs)
    }

    private func shownWeek(now: Date) -> ShownWeek {
        ShownWeek(offset: offset, now: now, engine: appState.scheduleEngine)
    }

    private func add() {
        let week = shownWeek(now: .now)
        openNew(week.defaultSpan(on: week.defaultDay))
    }

    private func openNew(_ span: DateInterval) {
        editor = EditorRoute(draft: TaskDraft(calendar: appState.calendar, scheduled: span))
    }

    private func finishDrag() {
        guard let finished = drag.finish(),
              let taskID = finished.kind.taskID,
              finished.proposed != finished.original
        else { return }
        actions.place(finished.proposed, taskID: taskID, isResize: finished.kind.isResize)
    }

    /// Follows a block stepped into the neighbouring week.
    private func perform(_ step: WeekStep, taskID: UUID) {
        let week = shownWeek(now: .now)
        guard let task = tasks.first(where: { $0.id == taskID }),
              let before = week.engine.gridSpan(for: task),
              actions.perform(step, taskID: taskID) != nil,
              !step.isResize,
              let after = week.engine.gridSpan(for: task),
              let followed = week.offset(following: after, from: before)
        else { return }
        offset = followed
    }

    /// For blocks and due chips alike.
    private func handle(_ id: UUID, _ event: WeekBlockEvent) {
        switch event {
        case .edit:
            guard let task = tasks.first(where: { $0.id == id }) else { return }
            editor = EditorRoute(targetID: id, draft: TaskDraft(task, calendar: appState.calendar))
        case .duplicate:
            actions.duplicate(taskID: id)
        case .toggleDone:
            actions.toggleDone(taskID: id)
        case .delete:
            actions.delete(taskID: id)
        case .step(let step):
            perform(step, taskID: id)
        }
    }
}
