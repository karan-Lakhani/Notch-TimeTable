import SwiftData
import SwiftUI

/// Lists the categories, with add, edit and delete.
struct CategoriesView: View {
    @Query(sort: \Category.sortOrder) private var categories: [Category]
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager

    @State private var selection: UUID?
    @State private var editor: EditorRoute<CategoryDraft>?

    var body: some View {
        // Stays put while the branch inside changes, so the toolbar and sheet do too.
        ZStack {
            if categories.isEmpty {
                EmptyStateView(
                    symbol: PlannerSection.categories.symbol,
                    message: PlannerSection.categories.emptyMessage,
                    actionTitle: "New Category",
                    action: add
                )
            } else {
                list
            }
        }
        .toolbar {
            Button("New Category", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Category (Command-N)")
        }
        .sheet(item: $editor, content: CategoryEditorSheet.init)
    }

    private var list: some View {
        List(selection: $selection) {
            ForEach(categories) { category in
                ActionRow(
                    name: category.name,
                    isSelected: selection == category.id,
                    onEdit: { edit(category.id) },
                    onDelete: { delete(category.id) }
                ) {
                    CategoryChip(
                        name: category.name,
                        symbol: category.symbol,
                        colorHex: category.colorHex
                    )
                    Text("^[\(category.tasks.count) task](inflect: true)")
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                }
                .tag(category.id)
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
        editor = EditorRoute(draft: CategoryDraft())
    }

    private func edit(_ id: UUID) {
        guard let category = categories.first(where: { $0.id == id }) else { return }
        editor = EditorRoute(targetID: id, draft: CategoryDraft(category))
    }

    private func delete(_ id: UUID) {
        guard let category = categories.first(where: { $0.id == id }) else { return }
        if selection == id { selection = nil }
        PlannerCommit.attempt {
            try DeletionService.delete(category, in: modelContext, undoManager: undoManager)
        }
    }
}
