import Foundation
import SwiftData

struct TaskSnapshot: ModelSnapshot {
    static let actionName = "Delete Task"

    let id: UUID
    let title: String
    let scheduledStart: Date?
    let scheduledEnd: Date?
    let deadline: Date?
    let completedAt: Date?
    let createdAt: Date
    let categoryID: UUID?
    let projectID: UUID?
    let routineID: UUID?
    let wasGeneratedByRoutine: Bool
    let goalIDs: Set<UUID>

    init(_ task: TaskItem) {
        id = task.id
        title = task.title
        scheduledStart = task.scheduledStart
        scheduledEnd = task.scheduledEnd
        deadline = task.deadline
        completedAt = task.completedAt
        createdAt = task.createdAt
        categoryID = task.category?.id
        projectID = task.project?.id
        routineID = task.sourceRoutine?.id
        wasGeneratedByRoutine = task.wasGeneratedByRoutine
        goalIDs = Set(task.goals.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let task = TaskItem(
            id: id, title: title, scheduledStart: scheduledStart, scheduledEnd: scheduledEnd,
            deadline: deadline, completedAt: completedAt, createdAt: createdAt
        )
        context.insert(task)
        task.category = try context.model(Category.self, id: categoryID)
        task.project = try context.model(Project.self, id: projectID)
        task.sourceRoutine = try context.model(RoutineBlock.self, id: routineID)
        task.wasGeneratedByRoutine = wasGeneratedByRoutine
        task.goals = try context.models(Goal.self, ids: goalIDs)
    }
}
