import Foundation
import SwiftData

/// Routine writes. Every save is followed by a refresh of the generated blocks.
@MainActor
struct RoutineActions {
    let context: ModelContext
    let engine: ScheduleEngine
    let undoManager: UndoManager?

    /// Returns whether `changes` were saved.
    @discardableResult
    func save(_ changes: () throws -> Void) -> Bool {
        let saved = PlannerCommit.save(context, applying: changes)
        if saved {
            PlannerCommit.attempt {
                try RoutineService.refresh(in: context, engine: engine)
            }
        }
        return saved
    }

    func toggleActive(_ routine: RoutineBlock) {
        save { routine.isActive.toggle() }
    }

    /// Also removes the routine's untouched upcoming blocks; undo brings both back.
    /// Clear any selection of the routine before calling.
    func delete(_ routine: RoutineBlock) {
        PlannerCommit.attempt {
            try DeletionService.delete(routine, in: context, undoManager: undoManager)
        }
    }
}
