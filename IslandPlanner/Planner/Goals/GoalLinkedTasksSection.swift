import SwiftData
import SwiftUI

/// Checkboxes for the tasks that count towards a goal: open and recent ones, and any
/// already linked.
struct GoalLinkedTasksSection: View {
    @Binding var draft: GoalDraft

    @State private var search = ""
    /// Rebuilt when tasks come or go, not on each keystroke.
    @State private var candidates: [LinkCandidate] = []
    @Query(sort: \TaskItem.createdAt) private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState

    private var matches: [LinkCandidate] {
        let wanted = search.trimmingCharacters(in: .whitespaces)
        guard !wanted.isEmpty else { return candidates }
        return candidates.filter { $0.title.localizedStandardContains(wanted) }
    }

    /// What saving will do to the progress number.
    private var progressNote: String {
        if draft.isProgressEdited {
            "Progress saves as you typed it. Tasks completed later add to it."
        } else if !draft.addedTaskIDs.isEmpty || !draft.removedTaskIDs.isEmpty {
            "Done tasks you tick or untick change the progress when you save."
        } else {
            "Completed linked tasks count towards progress."
        }
    }

    var body: some View {
        Section("Linked tasks") {
            if candidates.isEmpty {
                Label("No open or recent tasks to link.", systemImage: "checklist")
                    .foregroundStyle(.secondary)
            } else {
                list
            }
        }
        .onChange(of: tasks, initial: true) { rebuild() }
        // The period decides how far back history goes.
        .onChange(of: draft.period) { rebuild() }
    }

    @ViewBuilder
    private var list: some View {
        let matches = matches

        TextField("Search tasks", text: $search)
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Spacing.xs) {
                ForEach(matches) { candidate in
                    Toggle(isOn: $draft[isLinked: candidate.id]) {
                        GoalLinkedTaskLabel(candidate: candidate)
                    }
                    .toggleStyle(.checkbox)
                }
                if matches.isEmpty {
                    Text("No matching tasks.")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(height: PlannerLayout.linkedTaskListHeight)
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            Text("^[\(draft.linkedTaskIDs.count) task](inflect: true) linked.")
            Text(progressNote)
        }
        .font(Typography.caption)
        .foregroundStyle(.secondary)
    }

    private func rebuild() {
        let engine = appState.scheduleEngine
        let now = Date.now
        candidates = LinkCandidate.candidates(
            from: tasks,
            // Ticked boxes stay listed too, if the period changes under them.
            linked: draft.originalTaskIDs.union(draft.linkedTaskIDs),
            cutoff: LinkCandidate.cutoff(
                period: draft.period,
                anchor: draft.anchor,
                engine: engine,
                now: now
            ),
            engine: engine,
            now: now
        )
    }
}
