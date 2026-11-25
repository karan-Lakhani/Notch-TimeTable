import SwiftData
import SwiftUI

/// Adds or edits one category.
struct CategoryEditorSheet: View {
    private let targetID: UUID?

    @State private var draft: CategoryDraft
    @FocusState private var isNameFocused: Bool
    @Environment(\.modelContext) private var modelContext

    init(route: EditorRoute<CategoryDraft>) {
        targetID = route.targetID
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: targetID == nil ? "New Category" : "Edit Category",
            height: PlannerLayout.mediumSheetHeight,
            canSave: draft.isValid,
            save: save
        ) {
            Section {
                TextField("Name", text: $draft.name)
                    .focused($isNameFocused)
                LabeledContent("Preview") {
                    CategoryChip(
                        name: draft.trimmedName.isEmpty ? "Category" : draft.trimmedName,
                        symbol: draft.symbol,
                        colorHex: draft.colorHex
                    )
                }
            }
            Section("Colour") {
                ColorSwatchPicker(colorHex: $draft.colorHex)
            }
            Section("Icon") {
                SymbolPicker(symbol: $draft.symbol)
            }
        }
        .onAppear { isNameFocused = true }
    }

    private func save() -> Bool {
        PlannerCommit.save(modelContext) {
            if let targetID {
                // Gone if it was deleted while the sheet was open; there is nothing to update.
                let category = try modelContext.model(Category.self, id: targetID)
                if let category {
                    draft.apply(to: category)
                }
            } else {
                let existing = try modelContext.fetch(FetchDescriptor<Category>())
                modelContext.insert(
                    Category(
                        name: draft.trimmedName,
                        colorHex: draft.colorHex,
                        symbol: draft.symbol,
                        sortOrder: Category.nextSortOrder(after: existing)
                    )
                )
            }
        }
    }
}
