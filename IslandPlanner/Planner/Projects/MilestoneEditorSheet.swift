import SwiftData
import SwiftUI

/// Edits one milestone. New milestones are added with `MilestoneQuickAdd`.
struct MilestoneEditorSheet: View {
    private let targetID: UUID?

    @State private var draft: MilestoneDraft
    @FocusState private var isTitleFocused: Bool
    @Environment(\.modelContext) private var modelContext

    init(route: EditorRoute<MilestoneDraft>) {
        targetID = route.targetID
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: "Edit Milestone",
            height: PlannerLayout.shortSheetHeight,
            canSave: draft.isValid,
            save: save
        ) {
            TextField("Title", text: $draft.title)
                .focused($isTitleFocused)
            Toggle("Due date", isOn: $draft.hasDueDate)
            if draft.hasDueDate {
                DatePicker("Due", selection: $draft.dueDate, displayedComponents: .date)
            }
        }
        .onAppear { isTitleFocused = true }
    }

    private func save() -> Bool {
        PlannerCommit.save(modelContext) {
            let milestone = try modelContext.model(Milestone.self, id: targetID)
            if let milestone {
                draft.apply(to: milestone)
            }
        }
    }
}
