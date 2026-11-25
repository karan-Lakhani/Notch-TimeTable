import Foundation

/// One day of the week and the tasks listed under it.
struct DaySchedule: Identifiable {
    /// Midnight starting the day.
    let date: Date
    let tasks: [TaskItem]

    var id: Date { date }
}
