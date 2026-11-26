import Foundation
import SwiftData

struct GoalSnapshot: ModelSnapshot {
    static let actionName = "Delete Goal"

    let id: UUID
    let title: String
    let period: GoalPeriod
    let periodStart: Date
    let target: Int
    let manualProgress: Int
    let cancelledTaskIDs: [UUID]
    let createdAt: Date
    let categoryID: UUID?
    let taskIDs: Set<UUID>

    init(_ goal: Goal) {
        id = goal.id
        title = goal.title
        period = goal.period
        periodStart = goal.periodStart
        target = goal.target
        manualProgress = goal.manualProgress
        cancelledTaskIDs = goal.cancelledTaskIDs
        createdAt = goal.createdAt
        categoryID = goal.category?.id
        taskIDs = Set(goal.linkedTasks.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let goal = Goal(
            id: id, title: title, period: period, periodStart: periodStart,
            target: target, createdAt: createdAt
        )
        context.insert(goal)
        goal.restoreManualProgress(manualProgress, cancelledTaskIDs: cancelledTaskIDs)
        goal.category = try context.model(Category.self, id: categoryID)
        goal.linkedTasks = try context.models(TaskItem.self, ids: taskIDs)
    }
}
