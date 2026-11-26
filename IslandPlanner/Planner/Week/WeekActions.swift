import Foundation
import SwiftData

/// The week grid's writes. All take ids and do nothing if the block has gone.
@MainActor
struct WeekActions {
    let context: ModelContext
    let engine: ScheduleEngine
    let undoManager: UndoManager?

    /// Writes a dragged span. Moving a block with no end writes only its start; resizing it
    /// gives it both. An unchanged span writes nothing.
    func place(_ span: DateInterval, taskID: UUID, isResize: Bool) {
        PlannerCommit.save(context) {
            guard let task = try context.model(TaskItem.self, id: taskID),
                  let current = engine.gridSpan(for: task),
                  current != span
            else { return }
            let hasEnd = task.scheduledEnd.map { $0 > current.start } ?? false
            task.scheduledStart = span.start
            if hasEnd || isResize {
                task.scheduledEnd = span.end
            }
        }
    }

    /// Applies a non-drag step and returns where the block now starts.
    func perform(_ step: WeekStep, taskID: UUID) -> Date? {
        var newStart: Date?
        PlannerCommit.attempt {
            guard let task = try context.model(TaskItem.self, id: taskID),
                  let span = engine.gridSpan(for: task)
            else { return }
            let moved = step.apply(to: span, engine: engine)
            place(moved, taskID: taskID, isResize: step.isResize)
            newStart = moved.start
        }
        return newStart
    }

    /// A copy at the same time. It is an ordinary block: not done, not tied to a routine and
    /// not counted towards the original's goals.
    func duplicate(taskID: UUID) {
        PlannerCommit.save(context) {
            guard let original = try context.model(TaskItem.self, id: taskID) else { return }
            let copy = TaskItem(
                title: original.title,
                scheduledStart: original.scheduledStart,
                scheduledEnd: original.scheduledEnd,
                deadline: original.deadline
            )
            context.insert(copy)
            copy.category = original.category
            copy.project = original.project
        }
    }

    func delete(taskID: UUID) {
        PlannerCommit.attempt {
            guard let task = try context.model(TaskItem.self, id: taskID) else { return }
            try DeletionService.delete(task, in: context, undoManager: undoManager)
        }
    }

    func toggleDone(taskID: UUID) {
        PlannerCommit.save(context) {
            guard let task = try context.model(TaskItem.self, id: taskID) else { return }
            task.setDone(!task.isDone)
        }
    }
}
