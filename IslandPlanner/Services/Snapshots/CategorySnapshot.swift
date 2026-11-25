import Foundation
import SwiftData

struct CategorySnapshot: ModelSnapshot {
    static let actionName = "Delete Category"

    let id: UUID
    let name: String
    let colorHex: String
    let symbol: String
    let sortOrder: Int
    let taskIDs: Set<UUID>
    let routineIDs: Set<UUID>
    let goalIDs: Set<UUID>

    init(_ category: Category) {
        id = category.id
        name = category.name
        colorHex = category.colorHex
        symbol = category.symbol
        sortOrder = category.sortOrder
        taskIDs = Set(category.tasks.map(\.id))
        routineIDs = Set(category.routines.map(\.id))
        goalIDs = Set(category.goals.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let category = Category(
            id: id, name: name, colorHex: colorHex, symbol: symbol, sortOrder: sortOrder
        )
        context.insert(category)
        for task in try context.models(TaskItem.self, ids: taskIDs) where task.category == nil {
            task.category = category
        }
        for routine in try context.models(RoutineBlock.self, ids: routineIDs)
        where routine.category == nil {
            routine.category = category
        }
        for goal in try context.models(Goal.self, ids: goalIDs) where goal.category == nil {
            goal.category = category
        }
    }
}
