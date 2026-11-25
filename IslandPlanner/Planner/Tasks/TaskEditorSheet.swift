import SwiftData
import SwiftUI

/// Adds or edits one task.
struct TaskEditorSheet: View {
    private let targetID: UUID?

    @State private var draft: TaskDraft
    @FocusState private var isTitleFocused: Bool
    @Query(sort: \Project.name) private var projects: [Project]
    @Environment(\.modelContext) private var modelContext

    init(route: EditorRoute<TaskDraft>) {
        targetID = route.targetID
        _draft = State(initialValue: route.draft)
    }

    var body: some View {
        EditorSheet(
            title: targetID == nil ? "New Task" : "Edit Task",
            height: PlannerLayout.tallSheetHeight,
            canSave: draft.isValid,
            save: save
        ) {
            Section {
                TextField("Title", text: $draft.title)
                    .focused($isTitleFocused)
                CategoryPicker(categoryID: $draft.categoryID)
                Picker("Project", selection: $draft.projectID) {
                    Text("No project").tag(UUID?.none)
                    ForEach(projects) { project in
                        Text(project.name).tag(UUID?.some(project.id))
                    }
                }
            }
            Section {
                Toggle("Deadline", isOn: $draft.hasDeadline)
                if draft.hasDeadline {
                    DatePicker("Due", selection: $draft.deadline)
                }
            }
            Section {
                Toggle("Scheduled time", isOn: $draft.hasSchedule)
                if draft.hasSchedule {
                    DatePicker("Starts", selection: $draft.start)
                    DatePicker("Ends", selection: $draft.end)
                    if draft.end <= draft.start {
                        Label("The end must be after the start.", systemImage: "exclamationmark.circle")
                            .font(Typography.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .onAppear { isTitleFocused = true }
    }

    private func save() -> Bool {
        PlannerCommit.save(modelContext) {
            let task: TaskItem
            if let targetID {
                // Gone if it was deleted while the sheet was open; there is nothing to update.
                let existing = try modelContext.model(TaskItem.self, id: targetID)
                guard let existing else { return }
                task = existing
            } else {
                task = TaskItem(title: draft.trimmedTitle)
                modelContext.insert(task)
            }
            draft.apply(to: task)
            task.category = try modelContext.model(Category.self, id: draft.categoryID)
            task.project = try modelContext.model(Project.self, id: draft.projectID)
        }
    }
}
