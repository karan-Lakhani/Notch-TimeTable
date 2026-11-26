import SwiftData

/// Every model the store holds.
enum AppSchema {
    static var models: [any PersistentModel.Type] {
        [
            Category.self, RoutineBlock.self, Project.self, Milestone.self,
            TaskItem.self, Goal.self, SeedRecord.self, RoutineOccurrence.self,
        ]
    }

    static var schema: Schema { Schema(models) }
}
