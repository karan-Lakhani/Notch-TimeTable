import Foundation

/// One day's part of a block, copied out of its task. The grid draws and drags these, so it
/// never touches a task that a routine refresh or a delete has removed.
struct WeekPiece: Identifiable, Equatable {
    struct ID: Hashable {
        let taskID: UUID
        /// Counts a task's pieces across the week, so a block moved to another day keeps
        /// its identity, and with it keyboard focus.
        let part: Int
    }

    let id: ID
    let dayIndex: Int
    let title: String
    let categoryName: String?
    let colorHex: String?
    let isDone: Bool
    let isFromRoutine: Bool
    /// The whole block, not just this day's part. Moves and resizes start from it.
    let span: DateInterval
    let hasEnd: Bool
    let continuesBefore: Bool
    let continuesAfter: Bool
    let startMinute: Int
    let topFraction: Double
    let heightFraction: Double
    let leftFraction: Double
    let widthFraction: Double

    var taskID: UUID { id.taskID }

    /// The pieces of every day in `days`, in day then time order.
    static func pieces(
        for tasks: [TaskItem],
        days: [Date],
        engine: ScheduleEngine
    ) -> [WeekPiece] {
        var parts: [UUID: Int] = [:]
        return days.enumerated().flatMap { dayIndex, day in
            engine.gridBlocks(for: tasks, on: day).compactMap { block -> WeekPiece? in
                guard let span = engine.gridSpan(for: block.task) else { return nil }
                let part = parts[block.id, default: 0]
                parts[block.id] = part + 1
                return WeekPiece(
                    id: ID(taskID: block.id, part: part),
                    dayIndex: dayIndex,
                    title: block.task.title,
                    categoryName: block.task.category?.name,
                    colorHex: block.task.category?.colorHex,
                    isDone: block.task.isDone,
                    isFromRoutine: block.task.sourceRoutine != nil,
                    span: span,
                    hasEnd: block.hasEnd,
                    continuesBefore: block.continuesBefore,
                    continuesAfter: block.continuesAfter,
                    startMinute: block.startMinute,
                    topFraction: block.topFraction,
                    heightFraction: block.heightFraction,
                    leftFraction: block.leftFraction,
                    widthFraction: block.widthFraction
                )
            }
        }
    }
}
