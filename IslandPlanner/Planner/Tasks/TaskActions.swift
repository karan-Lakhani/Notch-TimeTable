import SwiftData
import SwiftUI

/// Completing and deleting tasks, shared by every task list.
@MainActor
struct TaskActions {
    let context: ModelContext
    let undoManager: UndoManager?
    let reduceMotion: Bool

    func toggleDone(_ task: TaskItem) {
        withAnimation(reduceMotion ? nil : Motion.celebrate) {
            _ = PlannerCommit.save(context) {
                task.setDone(!task.isDone)
            }
        }
    }

    /// Clear any selection of the task before calling.
    func delete(_ task: TaskItem) {
        PlannerCommit.attempt {
            try DeletionService.delete(task, in: context, undoManager: undoManager)
        }
    }
}
