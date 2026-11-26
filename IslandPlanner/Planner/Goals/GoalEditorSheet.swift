import SwiftData
import SwiftUI

/// Adds or edits one goal.
struct GoalEditorSheet: View {
    private let targetID: UUID?
    /// Called after saving a goal that is new or has moved to the other period.
    private let onPlace: (GoalPeriod, Date) -> Void

    @State private var draft: GoalDraft
    @FocusState private var isTitleFocused: Bool
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    init(route: EditorRoute<GoalDraft>, onPlace: @escaping (GoalPeriod, Date) -> Void) {
        targetID = route.targetID
        self.onPlace = onPlace
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: targetID == nil ? "New Goal" : "Edit Goal",
            canSave: draft.isValid,
            save: save
        ) {
            Section {
                TextField("Title", text: $draft.title)
                    .focused($isTitleFocused)
                Picker("Period", selection: $draft.period) {
                    Text("Week").tag(GoalPeriod.week)
                    Text("Month").tag(GoalPeriod.month)
                }
                .pickerStyle(.segmented)
                CategoryPicker(categoryID: $draft.categoryID)
            }
            Section {
                TextField("Target", text: $draft.targetText)
                TextField("Progress", text: $draft.progressText)
                if draft.target == nil || (draft.isProgressEdited && draft.progress == nil) {
                    Label(
                        "Use whole numbers: a target of 1 or more, progress up to the target.",
                        systemImage: "exclamationmark.circle"
                    )
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                }
            }
            GoalLinkedTasksSection(draft: $draft)
        }
        .onAppear { isTitleFocused = true }
    }

    private func save() -> Bool {
        guard let target = draft.target else { return false }
        let periodStart = appState.scheduleEngine.periodStart(
            for: draft.period,
            containing: draft.anchor
        )
        var isPlaced = false
        let saved = PlannerCommit.save(modelContext) {
            let goal: Goal
            if let targetID {
                // Gone if it was deleted while the sheet was open; there is nothing to update.
                let existing = try modelContext.model(Goal.self, id: targetID)
                guard let existing else { return }
                goal = existing
                // An unchanged period keeps its stored start.
                if goal.period != draft.period {
                    goal.period = draft.period
                    goal.periodStart = periodStart
                    isPlaced = true
                }
            } else {
                goal = Goal(
                    title: draft.trimmedTitle,
                    period: draft.period,
                    periodStart: periodStart,
                    target: target
                )
                modelContext.insert(goal)
                isPlaced = true
            }
            let added = try modelContext.models(TaskItem.self, ids: draft.addedTaskIDs)
            draft.apply(to: goal, adding: added)
            goal.category = try modelContext.model(Category.self, id: draft.categoryID)
        }
        if saved, isPlaced {
            onPlace(draft.period, periodStart)
        }
        return saved
    }
}
