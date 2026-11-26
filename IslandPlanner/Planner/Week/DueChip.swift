import Foundation

/// A deadline in the Due row, copied out of its task so that the row never reads one that
/// has been deleted.
struct DueChip: Identifiable, Equatable {
    let id: UUID
    let dayIndex: Int
    let title: String
    let due: Date
    let isDone: Bool
    let categoryName: String?
    let categorySymbol: String?
    let colorHex: String?

    /// One list per day. A task whose block is drawn on its due day is left out of that day.
    static func columns(
        for tasks: [TaskItem],
        days: [Date],
        pieces: [WeekPiece],
        engine: ScheduleEngine
    ) -> [[DueChip]] {
        days.enumerated().map { dayIndex, day in
            let drawn = Set(pieces.lazy.filter { $0.dayIndex == dayIndex }.map(\.taskID))
            return engine.dueTasks(in: tasks, on: day).compactMap { task in
                guard let due = task.deadline, !drawn.contains(task.id) else { return nil }
                return DueChip(
                    id: task.id,
                    dayIndex: dayIndex,
                    title: task.title,
                    due: due,
                    isDone: task.isDone,
                    categoryName: task.category?.name,
                    categorySymbol: task.category?.symbol,
                    colorHex: task.category?.colorHex
                )
            }
        }
    }
}
