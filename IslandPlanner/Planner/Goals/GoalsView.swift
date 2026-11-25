import SwiftData
import SwiftUI

/// The goals of one week or month.
struct GoalsView: View {
    @Query(sort: \Goal.createdAt) private var goals: [Goal]
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var period = GoalPeriod.week
    @State private var offset = 0
    @State private var selection: UUID?
    @State private var editor: EditorRoute<GoalDraft>?

    /// A date inside the period on screen.
    private var anchor: Date {
        let component: Calendar.Component = period == .week ? .weekOfYear : .month
        return appState.calendar.date(byAdding: component, value: offset, to: .now) ?? .now
    }

    private var periodLabel: String {
        let start = appState.scheduleEngine.periodStart(for: period, containing: anchor)
        guard period == .week else {
            return start.formatted(.dateTime.month(.wide).year())
        }
        let lastDay = appState.calendar.date(byAdding: .day, value: 6, to: start) ?? start
        return (start..<lastDay).formatted(date: .abbreviated, time: .omitted)
    }

    var body: some View {
        let visible = appState.scheduleEngine.goals(goals, for: period, containing: anchor)

        VStack(spacing: 0) {
            GoalPeriodBar(period: $period, offset: $offset, label: periodLabel)
            Divider()
            if visible.isEmpty {
                EmptyStateView(
                    symbol: PlannerSection.goals.symbol,
                    message: "No goals for \(periodLabel).",
                    actionTitle: "New Goal",
                    action: add
                )
            } else {
                list(visible)
            }
        }
        .toolbar {
            Button("New Goal", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Goal (Command-N)")
        }
        .sheet(item: $editor) { route in
            GoalEditorSheet(route: route)
        }
        .onChange(of: period) {
            offset = 0
            selection = nil
        }
    }

    private func list(_ visible: [Goal]) -> some View {
        List(selection: $selection) {
            ForEach(visible) { goal in
                GoalRow(
                    goal: goal,
                    isSelected: selection == goal.id,
                    onStep: { step(goal, by: $0) },
                    onEdit: { edit(goal.id) },
                    onDelete: { delete(goal.id) }
                )
                .tag(goal.id)
            }
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let id = ids.first {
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

    private func add() {
        editor = EditorRoute(draft: GoalDraft(period: period, anchor: anchor))
    }

    private func edit(_ id: UUID) {
        guard let goal = goals.first(where: { $0.id == id }) else { return }
        editor = EditorRoute(targetID: id, draft: GoalDraft(goal, anchor: anchor))
    }

    private func step(_ goal: Goal, by amount: Int) {
        withAnimation(reduceMotion ? nil : Motion.celebrate) {
            _ = PlannerCommit.save(modelContext) {
                goal.setProgress(goal.progress + amount)
            }
        }
    }

    private func delete(_ id: UUID) {
        guard let goal = goals.first(where: { $0.id == id }) else { return }
        if selection == id { selection = nil }
        PlannerCommit.attempt {
            try DeletionService.delete(goal, in: modelContext, undoManager: undoManager)
        }
    }
}
