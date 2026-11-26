import Foundation
import SwiftData

/// Keeps the tasks generated from routines in step with them.
@MainActor
enum RoutineService {
    /// Creates the missing blocks for this week and next, and brings upcoming blocks the
    /// user has not touched in line with their routine, removing those it no longer wants.
    /// Past, completed, hand-changed and deleted blocks are left as they are.
    ///
    /// Safe to call at any time and any number of times. Call it at launch, on a new day,
    /// on wake, when the calendar changes, and after saving a routine. Saves.
    @discardableResult
    static func refresh(
        in context: ModelContext,
        engine: ScheduleEngine,
        now: Date = .now
    ) throws -> RoutineRefresh {
        try DeletionService.transaction(in: context) {
            let routines = try context.fetch(FetchDescriptor<RoutineBlock>())
            let routinesByID = Dictionary(routines.map { ($0.id, $0) }) { first, _ in first }
            let records = try context.fetch(FetchDescriptor<RoutineOccurrence>())
            let tasks = try context.models(TaskItem.self, ids: Set(records.map(\.taskID)))
            let tasksByID = Dictionary(tasks.map { ($0.id, $0) }) { first, _ in first }

            let categoryIDs = try existingCategoryIDs(in: context)
            // Fills in the mark for blocks made before it existed, while a record or the
            // routine still says where they came from.
            markAsGenerated(tasks)
            markAsGenerated(routines.flatMap(\.generatedTasks))

            var result = RoutineRefresh()
            var materialised: Set<OccurrenceKey> = []
            for record in records {
                // A deleted routine or task leaves its record alone.
                guard let routine = routinesByID[record.routineID],
                      let task = tasksByID[record.taskID],
                      isReplaceable(task, record: record, categoryIDs: categoryIDs, now: now)
                else {
                    materialised.insert(record.key)
                    continue
                }
                let wanted = engine.day(forKey: record.day)
                    .flatMap { engine.plannedBlock(for: routine, on: $0) }
                guard let wanted, wanted.end > now else {
                    // Forgetting the record lets the block return if the routine wants it again.
                    context.delete(task)
                    context.delete(record)
                    result.removed += 1
                    continue
                }
                materialised.insert(record.key)
                let changesCategory = wanted.categoryID != task.category?.id
                if wanted.title != record.title || wanted.start != record.start
                    || wanted.end != record.end || changesCategory {
                    // Unless the block's category changes now, keep the one it was last
                    // given, which may be deleted and waiting for an undo.
                    let givenCategoryID = changesCategory ? wanted.categoryID : record.categoryID
                    task.title = wanted.title
                    task.scheduledStart = wanted.start
                    task.scheduledEnd = wanted.end
                    if changesCategory {
                        task.category = routine.category
                    }
                    record.record(wanted)
                    record.categoryID = givenCategoryID
                    result.updated += 1
                }
            }

            // An older build opening the store drops the records but keeps each block's link
            // to its routine. Such a block still counts, so it is not created twice.
            let recordedTaskIDs = Set(records.map(\.taskID))
            for routine in routines {
                for task in routine.generatedTasks where !recordedTaskIDs.contains(task.id) {
                    guard let start = task.scheduledStart else { continue }
                    materialised.insert(
                        OccurrenceKey(routineID: routine.id, day: engine.dayKey(for: start))
                    )
                }
            }

            let nextWeek = engine.calendar.date(byAdding: .weekOfYear, value: 1, to: now) ?? now
            for week in [now, nextWeek] {
                for block in engine.generateWeek(
                    from: routines, containing: week, now: now, skipping: materialised
                ) {
                    guard let routine = routinesByID[block.key.routineID] else { continue }
                    let task = TaskItem(
                        title: block.title,
                        scheduledStart: block.start,
                        scheduledEnd: block.end,
                        createdAt: now
                    )
                    context.insert(task)
                    task.category = routine.category
                    task.sourceRoutine = routine
                    task.wasGeneratedByRoutine = true
                    context.insert(RoutineOccurrence(block, taskID: task.id))
                    materialised.insert(block.key)
                    result.added += 1
                }
            }
            return result
        }
    }

    static func markAsGenerated(_ tasks: [TaskItem]) {
        for task in tasks where !task.wasGeneratedByRoutine {
            task.wasGeneratedByRoutine = true
        }
    }

    /// The routine's blocks that it still owns: open, not over, and not changed by hand.
    static func replaceableTasks(
        of routine: RoutineBlock,
        in context: ModelContext,
        at now: Date
    ) throws -> [TaskItem] {
        let routineID = routine.id
        let records = try context.fetch(
            FetchDescriptor<RoutineOccurrence>(predicate: #Predicate { $0.routineID == routineID })
        )
        let tasks = try context.models(TaskItem.self, ids: Set(records.map(\.taskID)))
        let tasksByID = Dictionary(tasks.map { ($0.id, $0) }) { first, _ in first }
        let categoryIDs = try existingCategoryIDs(in: context)
        return records.compactMap { record in
            guard let task = tasksByID[record.taskID],
                  isReplaceable(task, record: record, categoryIDs: categoryIDs, now: now)
            else { return nil }
            return task
        }
    }

    private static func isReplaceable(
        _ task: TaskItem,
        record: RoutineOccurrence,
        categoryIDs: Set<UUID>,
        now: Date
    ) -> Bool {
        !task.isDone
            && record.end > now
            && record.matches(task, existingCategoryIDs: categoryIDs)
    }

    private static func existingCategoryIDs(in context: ModelContext) throws -> Set<UUID> {
        Set(try context.fetch(FetchDescriptor<Category>()).map(\.id))
    }
}
