import Foundation

/// A task as drawn in one day's column. Minutes are clock minutes after that day's midnight;
/// the fractions are of the column's height and width.
struct GridBlock: Identifiable {
    let task: TaskItem
    let startMinute: Int
    let endMinute: Int
    /// Overlapping blocks sit side by side: this one is in `column` of `columnCount`.
    let column: Int
    let columnCount: Int
    /// The block began on an earlier day, so its top is not its start.
    let continuesBefore: Bool
    /// The block runs into a later day, so its bottom is not its end.
    let continuesAfter: Bool
    /// False for a task with a start and no usable end, drawn at a default length.
    let hasEnd: Bool

    var id: UUID { task.id }

    var topFraction: Double { Double(startMinute) / Double(ScheduleEngine.minutesPerDay) }
    var heightFraction: Double {
        Double(endMinute - startMinute) / Double(ScheduleEngine.minutesPerDay)
    }
    var leftFraction: Double { Double(column) / Double(columnCount) }
    var widthFraction: Double { 1 / Double(columnCount) }
}
