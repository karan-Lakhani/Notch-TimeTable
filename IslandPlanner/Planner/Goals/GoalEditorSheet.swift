import SwiftData
import SwiftUI

/// Adds or edits one goal.
struct GoalEditorSheet: View {
    private let targetID: UUID?

    @State private var draft: GoalDraft
    @FocusState private var isTitleFocused: Bool
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext

    init(route: EditorRoute<GoalDraft>) {
        targetID = route.targetID
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: targetID == nil ? "New Goal" : "Edit Goal",
            height: PlannerLayout.mediumSheetHeight,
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
                if draft.target == nil || draft.progress == nil {
                    Label(
                        "Use whole numbers: a target of 1 or more, progress up to the target.",
                        systemImage: "exclamationmark.circle"
                    )
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                }
            }
        }
        .onAppear { isTitleFocused = true }
    }

    private func save() -> Bool {
        guard let target = draft.target, let progress = draft.progress else { return false }
        let periodStart = appState.scheduleEngine.periodStart(
            for: draft.period,
            containing: draft.anchor
        )
        return PlannerCommit.save(modelContext) {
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
                }
            } else {
                goal = Goal(
                    title: draft.trimmedTitle,
                    period: draft.period,
                    periodStart: periodStart,
                    target: target
                )
                modelContext.insert(goal)
            }
            goal.title = draft.trimmedTitle
            goal.setTarget(target)
            goal.setProgress(progress)
            goal.category = try modelContext.model(Category.self, id: draft.categoryID)
        }
    }
}
