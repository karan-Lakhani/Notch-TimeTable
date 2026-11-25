import SwiftData
import SwiftUI

/// Adds or edits one project.
struct ProjectEditorSheet: View {
    private let targetID: UUID?
    private let onCreate: (UUID) -> Void

    @State private var draft: ProjectDraft
    @FocusState private var isNameFocused: Bool
    @Environment(\.modelContext) private var modelContext

    init(route: EditorRoute<ProjectDraft>, onCreate: @escaping (UUID) -> Void) {
        targetID = route.targetID
        self.onCreate = onCreate
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: targetID == nil ? "New Project" : "Edit Project",
            canSave: draft.isValid,
            save: save
        ) {
            Section {
                TextField("Name", text: $draft.name)
                    .focused($isNameFocused)
                Toggle("Deadline", isOn: $draft.hasDeadline)
                if draft.hasDeadline {
                    DatePicker("Due", selection: $draft.deadline)
                }
            }
            Section("Colour") {
                ColorSwatchPicker(colorHex: $draft.colorHex)
            }
            Section("Notes") {
                TextEditor(text: $draft.notes)
                    .font(Typography.body)
                    // A text editor has no natural height of its own.
                    .frame(height: Spacing.xl * 3)
                    .accessibilityLabel("Notes")
            }
        }
        .onAppear { isNameFocused = true }
    }

    private func save() -> Bool {
        var createdID: UUID?
        let saved = PlannerCommit.save(modelContext) {
            if let targetID {
                // Gone if it was deleted while the sheet was open; there is nothing to update.
                let project = try modelContext.model(Project.self, id: targetID)
                if let project {
                    draft.apply(to: project)
                }
            } else {
                let project = Project(name: draft.trimmedName, colorHex: draft.colorHex)
                draft.apply(to: project)
                modelContext.insert(project)
                createdID = project.id
            }
        }
        if saved, let createdID {
            onCreate(createdID)
        }
        return saved
    }
}
