import Foundation

/// One routine on one local calendar day.
struct OccurrenceKey: Hashable, Sendable {
    let routineID: UUID
    /// yyyymmdd in the Gregorian calendar, from `ScheduleEngine.dayKey(for:)`.
    let day: Int
}
