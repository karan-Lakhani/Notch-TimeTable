import SwiftData
import SwiftUI

/// Adds or edits one routine.
struct RoutineEditorSheet: View {
    private let targetID: UUID?

    @State private var draft: RoutineDraft
    @FocusState private var isTitleFocused: Bool
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager

    init(route: EditorRoute<RoutineDraft>) {
        targetID = route.targetID
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: targetID == nil ? "New Routine" : "Edit Routine",
            canSave: draft.isValid,
            save: save
        ) {
            Section {
                TextField("Title", text: $draft.title)
                    .focused($isTitleFocused)
                CategoryPicker(categoryID: $draft.categoryID)
                Toggle("Active", isOn: $draft.isActive)
            }
            Section("Days") {
                WeekdayPicker(draft: $draft)
                if draft.weekdays.isEmpty {
                    hint("Choose at least one day.", symbol: "exclamationmark.circle")
                }
            }
            Section("Time") {
                DatePicker("Starts", selection: $draft.start, displayedComponents: .hourAndMinute)
                DatePicker("Ends", selection: $draft.end, displayedComponents: .hourAndMinute)
                if !draft.hasLength {
                    hint("The end must differ from the start.", symbol: "exclamationmark.circle")
                } else if draft.endsNextDay {
                    hint("Ends the next day.", symbol: "moon")
                }
            }
        }
        .onAppear { isTitleFocused = true }
    }

    private func hint(_ message: String, symbol: String) -> some View {
        Label(message, systemImage: symbol)
            .font(Typography.caption)
            .foregroundStyle(.secondary)
    }

    private func save() -> Bool {
        let actions = RoutineActions(
            context: modelContext,
            engine: appState.scheduleEngine,
            undoManager: undoManager
        )
        return actions.save {
            let routine: RoutineBlock
            if let targetID {
                // Gone if it was deleted while the sheet was open; there is nothing to update.
                let existing = try modelContext.model(RoutineBlock.self, id: targetID)
                guard let existing else { return }
                routine = existing
            } else {
                routine = RoutineBlock(
                    title: draft.trimmedTitle,
                    startMinutes: draft.startMinutes,
                    endMinutes: draft.endMinutes
                )
                modelContext.insert(routine)
            }
            draft.apply(to: routine)
            routine.category = try modelContext.model(Category.self, id: draft.categoryID)
        }
    }
}
