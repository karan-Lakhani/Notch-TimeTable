import Foundation
import SwiftData

/// A routine and the upcoming blocks deleted along with it. Its `RoutineOccurrence`
/// records are never deleted, so restoring the blocks under their old ids is enough.
struct RoutineSnapshot: ModelSnapshot {
    static let actionName = "Delete Routine"

    let id: UUID
    let title: String
    let weekdays: [Int]
    let startMinutes: Int
    let endMinutes: Int
    let isActive: Bool
    let categoryID: UUID?
    /// Blocks that outlive the routine.
    private(set) var keptTaskIDs: Set<UUID>
    private(set) var removedBlocks: [TaskSnapshot] = []

    init(_ routine: RoutineBlock) {
        id = routine.id
        title = routine.title
        weekdays = routine.weekdays
        startMinutes = routine.startMinutes
        endMinutes = routine.endMinutes
        isActive = routine.isActive
        categoryID = routine.category?.id
        keptTaskIDs = Set(routine.generatedTasks.map(\.id))
    }

    static func delete(
        _ routine: RoutineBlock,
        from context: ModelContext,
        at now: Date
    ) throws -> RoutineSnapshot {
        // Deleting clears `sourceRoutine`, so the blocks that stay must remember by themselves.
        RoutineService.markAsGenerated(routine.generatedTasks)
        let blocks = try RoutineService.replaceableTasks(of: routine, in: context, at: now)
        var snapshot = RoutineSnapshot(routine)
        snapshot.removedBlocks = blocks.map(TaskSnapshot.init)
        snapshot.keptTaskIDs.subtract(blocks.map(\.id))
        for block in blocks {
            context.delete(block)
        }
        context.delete(routine)
        return snapshot
    }

    func restore(into context: ModelContext) throws {
        let routine = RoutineBlock(
            id: id, title: title, weekdays: weekdays, startMinutes: startMinutes,
            endMinutes: endMinutes, isActive: isActive
        )
        context.insert(routine)
        routine.category = try context.model(Category.self, id: categoryID)
        for task in try context.models(TaskItem.self, ids: keptTaskIDs)
        where task.sourceRoutine == nil {
            task.sourceRoutine = routine
        }
        for block in removedBlocks where try context.model(TaskItem.self, id: block.id) == nil {
            try block.restore(into: context)
        }
    }
}
