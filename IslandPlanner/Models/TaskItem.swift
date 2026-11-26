import Foundation
import SwiftData

/// A field added here must also go into `TaskSnapshot`, and into
/// `RoutineOccurrence.matches(_:existingCategoryIDs:)` if the user can edit it.
@Model
final class TaskItem {
    var id: UUID = UUID()
    var title: String = ""
    var category: Category?
    var project: Project?
    var scheduledStart: Date?
    var scheduledEnd: Date?
    var deadline: Date?
    /// Change only through `setDone(_:at:)` so it never disagrees with `completedAt`.
    private(set) var isDone: Bool = false
    private(set) var completedAt: Date?
    var sourceRoutine: RoutineBlock?
    /// Stays true after the routine is deleted, which clears `sourceRoutine`. Set by the
    /// code that generates and deletes routines, never by hand.
    var wasGeneratedByRoutine: Bool = false
    var createdAt: Date = Date.now

    /// The inverse of `Goal.linkedTasks`.
    var goals: [Goal] = []

    /// Passing `completedAt` creates the task already done.
    init(
        id: UUID = UUID(),
        title: String,
        category: Category? = nil,
        project: Project? = nil,
        scheduledStart: Date? = nil,
        scheduledEnd: Date? = nil,
        deadline: Date? = nil,
        completedAt: Date? = nil,
        sourceRoutine: RoutineBlock? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.scheduledStart = scheduledStart
        self.scheduledEnd = scheduledEnd
        self.deadline = deadline
        self.isDone = completedAt != nil
        self.completedAt = completedAt
        self.createdAt = createdAt
        self.category = category
        self.project = project
        self.sourceRoutine = sourceRoutine
        self.wasGeneratedByRoutine = sourceRoutine != nil
    }

    /// Made by a routine, whether or not that routine still exists. False for copies.
    var isRoutineBlock: Bool {
        wasGeneratedByRoutine || sourceRoutine != nil
    }

    /// Completing an already completed task keeps the original time, so it does not
    /// move into a later week's summary.
    func setDone(_ done: Bool, at date: Date = .now) {
        guard done != isDone else { return }
        isDone = done
        completedAt = done ? date : nil
    }
}
