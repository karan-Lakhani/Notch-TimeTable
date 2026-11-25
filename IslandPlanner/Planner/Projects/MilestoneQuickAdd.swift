import SwiftData
import SwiftUI

/// Type a milestone's title and press Return.
struct MilestoneQuickAdd: View {
    let projectID: UUID

    @State private var title = ""
    @FocusState private var isFocused: Bool
    @Environment(\.modelContext) private var modelContext

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        HStack(spacing: Spacing.xs) {
            TextField("Add a milestone", text: $title)
                .textFieldStyle(.roundedBorder)
                .focused($isFocused)
                .onSubmit(add)
            IconButton(title: "Add milestone", symbol: "plus.circle.fill", action: add)
                .disabled(trimmedTitle.isEmpty)
        }
    }

    private func add() {
        let newTitle = trimmedTitle
        guard !newTitle.isEmpty else { return }
        let saved = PlannerCommit.save(modelContext) {
            let project = try modelContext.model(Project.self, id: projectID)
            guard let project else { return }
            let milestone = Milestone(title: newTitle)
            modelContext.insert(milestone)
            milestone.project = project
        }
        if saved {
            title = ""
            isFocused = true
        }
    }
}
