import SwiftData
import SwiftUI

/// The project list beside the selected project's detail.
struct ProjectsView: View {
    @Query(sort: [SortDescriptor(\Project.name), SortDescriptor(\Project.deadline)])
    private var projects: [Project]
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager

    @State private var selection: UUID?
    @State private var editor: EditorRoute<ProjectDraft>?

    var body: some View {
        // Stays put while the branch inside changes, so the toolbar and sheet do too.
        ZStack {
            if projects.isEmpty {
                EmptyStateView(
                    symbol: PlannerSection.projects.symbol,
                    message: PlannerSection.projects.emptyMessage,
                    actionTitle: "New Project",
                    action: add
                )
            } else {
                HStack(spacing: 0) {
                    list
                        .frame(width: PlannerLayout.projectListWidth)
                    Divider()
                    detail
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .toolbar {
            Button("New Project", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Project (Command-N)")
        }
        .sheet(item: $editor) { route in
            ProjectEditorSheet(route: route) { createdID in
                selection = createdID
            }
        }
        .onAppear {
            if selection == nil {
                selection = projects.first?.id
            }
        }
    }

    private var list: some View {
        List(selection: $selection) {
            ForEach(projects) { project in
                ProjectListRow(
                    project: project,
                    isSelected: selection == project.id,
                    onEdit: { edit(project.id) },
                    onDelete: { delete(project.id) }
                )
                .tag(project.id)
            }
        }
        .accessibilityLabel("Projects")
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

    @ViewBuilder
    private var detail: some View {
        if let project = projects.first(where: { $0.id == selection }) {
            ProjectDetailView(project: project) {
                edit(project.id)
            }
            // A fresh view per project, so row selection and sheets do not carry over.
            .id(project.id)
        } else {
            EmptyStateView(
                symbol: PlannerSection.projects.symbol,
                message: "Select a project.",
                actionTitle: "New Project",
                action: add
            )
        }
    }

    private func add() {
        editor = EditorRoute(draft: ProjectDraft(calendar: appState.calendar))
    }

    private func edit(_ id: UUID) {
        guard let project = projects.first(where: { $0.id == id }) else { return }
        editor = EditorRoute(targetID: id, draft: ProjectDraft(project, calendar: appState.calendar))
    }

    private func delete(_ id: UUID) {
        guard let project = projects.first(where: { $0.id == id }) else { return }
        // Removes the detail view before its project goes.
        if selection == id { selection = nil }
        PlannerCommit.attempt {
            try DeletionService.delete(project, in: modelContext, undoManager: undoManager)
        }
    }
}
