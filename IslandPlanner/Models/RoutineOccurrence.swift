import Foundation
import SwiftData

/// The record that one routine has been materialised on one day, and what was generated.
///
/// It outlives its task, so a block the user deletes stays deleted. The task and routine
/// are held by `id`, not as relationships, so that delete and undo leave this untouched.
@Model
final class RoutineOccurrence {
    var routineID: UUID = UUID()
    /// The local calendar day as yyyymmdd, so it survives a change of time zone or week start.
    var day: Int = 0
    var taskID: UUID = UUID()

    // What was generated. A task that differs has been changed by hand. `categoryID` stays
    // when that category is deleted, so that undoing the deletion still matches.
    var title: String = ""
    var start: Date = Date.now
    var end: Date = Date.now
    var categoryID: UUID?

    init(_ block: PlannedBlock, taskID: UUID) {
        routineID = block.key.routineID
        day = block.key.day
        self.taskID = taskID
        record(block)
    }

    var key: OccurrenceKey {
        OccurrenceKey(routineID: routineID, day: day)
    }

    func record(_ block: PlannedBlock) {
        title = block.title
        start = block.start
        end = block.end
        categoryID = block.categoryID
    }

    /// Whether `task` is still as generated. Every field the user can edit on a task must
    /// be checked here.
    func matches(_ task: TaskItem, existingCategoryIDs: Set<UUID>) -> Bool {
        let taskCategoryID = task.category?.id
        // Deleting a category empties the tasks that had it: not a change by hand.
        let emptiedByDeletion = taskCategoryID == nil
            && categoryID.map { !existingCategoryIDs.contains($0) } == true
        return (taskCategoryID == categoryID || emptiedByDeletion)
            && task.title == title
            && task.scheduledStart == start
            && task.scheduledEnd == end
            && task.deadline == nil
            && task.project == nil
            && task.goals.isEmpty
    }
}
