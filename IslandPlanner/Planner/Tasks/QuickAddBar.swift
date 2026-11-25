import SwiftData
import SwiftUI

/// Type a title, optionally pick a category, press Return.
struct QuickAddBar: View {
    @State private var title = ""
    @State private var categoryID: UUID?
    @FocusState private var isFocused: Bool
    @Environment(\.modelContext) private var modelContext

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        HStack(spacing: Spacing.xs) {
            TextField("Add a task", text: $title)
                .textFieldStyle(.roundedBorder)
                .focused($isFocused)
                .onSubmit(add)
            CategoryPicker(categoryID: $categoryID)
                .labelsHidden()
                .fixedSize()
            IconButton(title: "Add task", symbol: "plus.circle.fill", action: add)
                .disabled(trimmedTitle.isEmpty)
        }
        .padding(Spacing.s)
    }

    private func add() {
        let newTitle = trimmedTitle
        guard !newTitle.isEmpty else { return }
        let saved = PlannerCommit.save(modelContext) {
            let task = TaskItem(title: newTitle)
            modelContext.insert(task)
            task.category = try modelContext.model(Category.self, id: categoryID)
        }
        if saved {
            title = ""
            isFocused = true
        }
    }
}
