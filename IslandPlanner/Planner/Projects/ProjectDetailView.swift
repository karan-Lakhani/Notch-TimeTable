import SwiftData
import SwiftUI

/// One project's header, milestones and linked tasks.
struct ProjectDetailView: View {
    let project: Project
    let onEditProject: () -> Void

    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selection: UUID?
    @State private var taskEditor: EditorRoute<TaskDraft>?
    @State private var milestoneEditor: EditorRoute<MilestoneDraft>?

    private var actions: TaskActions {
        TaskActions(context: modelContext, undoManager: undoManager, reduceMotion: reduceMotion)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ProjectHeader(project: project, onEdit: onEditProject)
            Divider()
            // Redraws each minute so tasks move to Overdue while the window is open.
            TimelineView(.everyMinute) { timeline in
                list(appState.scheduleEngine.buckets(for: project.tasks, now: timeline.date))
            }
        }
        .sheet(item: $taskEditor, content: TaskEditorSheet.init)
        .sheet(item: $milestoneEditor, content: MilestoneEditorSheet.init)
    }

    private func list(_ buckets: TaskBuckets) -> some View {
        List(selection: $selection) {
            Section("Milestones") {
                ForEach(appState.scheduleEngine.sortedMilestones(project.milestones)) { milestone in
                    MilestoneRow(
                        milestone: milestone,
                        isSelected: selection == milestone.id,
                        onToggle: { toggle(milestone) },
                        onEdit: { editMilestone(milestone.id) },
                        onDelete: { delete(milestone.id) }
                    )
                    .tag(milestone.id)
                }
                MilestoneQuickAdd(projectID: project.id)
            }
            Section("Tasks") {
                Button("New Task", systemImage: "plus", action: addTask)
                    .buttonStyle(.bordered)
            }
            section("Overdue", buckets.overdue, isOverdue: true)
            section("Open", buckets.today + buckets.otherOpen)
            // Counted in the progress above, so they are listed.
            section("Missed", buckets.missed)
            section("Done", buckets.done)
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let id = ids.first {
                if let task = task(id) {
                    Button(task.isDone ? "Mark Not Done" : "Mark Done") { actions.toggleDone(task) }
                } else if let milestone = milestone(id) {
                    Button(milestone.isDone ? "Mark Not Done" : "Mark Done") { toggle(milestone) }
                }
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

    private func section(_ title: String, _ tasks: [TaskItem], isOverdue: Bool = false) -> TaskSection {
        TaskSection(
            title: title,
            tasks: tasks,
            isOverdue: isOverdue,
            showsProject: false,
            selection: selection,
            onToggle: actions.toggleDone,
            onEdit: editTask,
            onDelete: delete
        )
    }

    private func task(_ id: UUID) -> TaskItem? {
        project.tasks.first { $0.id == id }
    }

    private func milestone(_ id: UUID) -> Milestone? {
        project.milestones.first { $0.id == id }
    }

    private func addTask() {
        taskEditor = EditorRoute(
            draft: TaskDraft(calendar: appState.calendar, projectID: project.id)
        )
    }

    private func edit(_ id: UUID) {
        if task(id) != nil {
            editTask(id)
        } else {
            editMilestone(id)
        }
    }

    private func editTask(_ id: UUID) {
        guard let task = task(id) else { return }
        taskEditor = EditorRoute(targetID: id, draft: TaskDraft(task, calendar: appState.calendar))
    }

    private func editMilestone(_ id: UUID) {
        guard let milestone = milestone(id) else { return }
        milestoneEditor = EditorRoute(targetID: id, draft: MilestoneDraft(milestone))
    }

    private func toggle(_ milestone: Milestone) {
        withAnimation(reduceMotion ? nil : Motion.celebrate) {
            _ = PlannerCommit.save(modelContext) {
                milestone.isDone.toggle()
            }
        }
    }

    /// Deletes the task or milestone with this `id`.
    private func delete(_ id: UUID) {
        if selection == id { selection = nil }
        if let task = task(id) {
            actions.delete(task)
        } else if let milestone = milestone(id) {
            PlannerCommit.attempt {
                try DeletionService.delete(milestone, in: modelContext, undoManager: undoManager)
            }
        }
    }
}
