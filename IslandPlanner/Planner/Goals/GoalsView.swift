import SwiftData
import SwiftUI

/// The goals of one week or month.
struct GoalsView: View {
    @Query(sort: \Goal.createdAt) private var goals: [Goal]
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var shown = GoalPeriodSelection()
    @State private var selection: UUID?
    @State private var editor: EditorRoute<GoalDraft>?

    var body: some View {
        // Redraws each minute so "current" follows the week and month boundaries.
        TimelineView(.everyMinute) { timeline in
            content(now: timeline.date)
        }
        .toolbar {
            Button("New Goal", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Goal (Command-N)")
        }
        .sheet(item: $editor) { route in
            GoalEditorSheet(route: route) { period, date in
                shown.show(period, containing: date, engine: appState.scheduleEngine, now: .now)
            }
        }
        // A goal that is no longer on screen must not stay selected.
        .onChange(of: shown) {
            selection = nil
        }
    }

    private func content(now: Date) -> some View {
        let engine = appState.scheduleEngine
        let visible = engine.goals(
            goals,
            for: shown.period,
            containing: shown.anchor(engine: engine, now: now)
        )
        let label = shown.label(engine: engine, now: now)

        return VStack(spacing: 0) {
            GoalPeriodBar(period: $shown.period, offset: $shown.offset, label: label)
            Divider()
            if visible.isEmpty {
                EmptyStateView(
                    symbol: PlannerSection.goals.symbol,
                    message: "No goals for \(label).",
                    actionTitle: "New Goal",
                    action: add
                )
            } else {
                list(visible)
            }
        }
    }

    /// Edit and delete look goals up in `visible`, never among those off screen.
    private func list(_ visible: [Goal]) -> some View {
        List(selection: $selection) {
            ForEach(visible) { goal in
                GoalRow(
                    goal: goal,
                    isSelected: selection == goal.id,
                    onStep: { step(goal, by: $0) },
                    onEdit: { edit(goal) },
                    onDelete: { delete(goal) }
                )
                .tag(goal.id)
            }
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let goal = visible.first(where: { ids.contains($0.id) }) {
                Button("Edit") { edit(goal) }
                Button("Delete", role: .destructive) { delete(goal) }
            }
        } primaryAction: { ids in
            if let goal = visible.first(where: { ids.contains($0.id) }) {
                edit(goal)
            }
        }
        .onDeleteCommand {
            if let goal = visible.first(where: { $0.id == selection }) {
                delete(goal)
            }
        }
    }

    private func add() {
        let anchor = shown.anchor(engine: appState.scheduleEngine, now: .now)
        editor = EditorRoute(draft: GoalDraft(period: shown.period, anchor: anchor))
    }

    private func edit(_ goal: Goal) {
        let anchor = shown.anchor(engine: appState.scheduleEngine, now: .now)
        editor = EditorRoute(targetID: goal.id, draft: GoalDraft(goal, anchor: anchor))
    }

    private func step(_ goal: Goal, by amount: Int) {
        withAnimation(reduceMotion ? nil : Motion.celebrate) {
            _ = PlannerCommit.save(modelContext) {
                goal.setProgress(goal.progress + amount)
            }
        }
    }

    private func delete(_ goal: Goal) {
        if selection == goal.id { selection = nil }
        PlannerCommit.attempt {
            try DeletionService.delete(goal, in: modelContext, undoManager: undoManager)
        }
    }
}
