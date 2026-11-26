import SwiftData
import SwiftUI

/// Lists the recurring blocks, with add, edit, pause and delete.
struct RoutinesView: View {
    @Query(sort: [SortDescriptor(\RoutineBlock.startMinutes), SortDescriptor(\RoutineBlock.title)])
    private var routines: [RoutineBlock]
    @Environment(AppState.self) private var appState
    @Environment(\.modelContext) private var modelContext
    @Environment(\.undoManager) private var undoManager

    @State private var selection: UUID?
    @State private var editor: EditorRoute<RoutineDraft>?

    private var actions: RoutineActions {
        RoutineActions(
            context: modelContext,
            engine: appState.scheduleEngine,
            undoManager: undoManager
        )
    }

    var body: some View {
        // Stays put while the branch inside changes, so the toolbar and sheet do too.
        ZStack {
            if routines.isEmpty {
                EmptyStateView(
                    symbol: PlannerSection.routines.symbol,
                    message: PlannerSection.routines.emptyMessage,
                    actionTitle: "New Routine",
                    action: add
                )
            } else {
                list
            }
        }
        .toolbar {
            Button("New Routine", systemImage: "plus", action: add)
                .keyboardShortcut("n")
                .help("New Routine (Command-N)")
        }
        .sheet(item: $editor, content: RoutineEditorSheet.init)
    }

    private var list: some View {
        List(selection: $selection) {
            ForEach(routines) { routine in
                RoutineRow(
                    routine: routine,
                    isSelected: selection == routine.id,
                    onToggleActive: { actions.toggleActive(routine) },
                    onEdit: { edit(routine.id) },
                    onDelete: { delete(routine.id) }
                )
                .tag(routine.id)
            }
        }
        .contextMenu(forSelectionType: UUID.self) { ids in
            if let id = ids.first, let routine = routine(id) {
                Button(routine.isActive ? "Pause" : "Resume") { actions.toggleActive(routine) }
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

    private func routine(_ id: UUID) -> RoutineBlock? {
        routines.first { $0.id == id }
    }

    private func add() {
        editor = EditorRoute(draft: RoutineDraft(calendar: appState.calendar))
    }

    private func edit(_ id: UUID) {
        guard let routine = routine(id) else { return }
        editor = EditorRoute(targetID: id, draft: RoutineDraft(routine, calendar: appState.calendar))
    }

    private func delete(_ id: UUID) {
        guard let routine = routine(id) else { return }
        if selection == id { selection = nil }
        actions.delete(routine)
    }
}
