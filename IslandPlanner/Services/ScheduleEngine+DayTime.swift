import Foundation

/// Wall-clock times within a day, shared by routines and the week grid.
extension ScheduleEngine {
    static let minutesPerDay = 24 * 60

    /// The time `minute` minutes after midnight, as a clock would show it, on the day
    /// containing `day`. 0 is that midnight and 1440 the next.
    func date(atMinute minute: Int, of day: Date) -> Date {
        let bounds = interval(of: .day, containing: day)
        if minute <= 0 { return bounds.start }
        if minute >= Self.minutesPerDay { return bounds.end }
        // A time skipped by daylight saving resolves to the next one that exists.
        return calendar.date(
            bySettingHour: minute / 60, minute: minute % 60, second: 0, of: bounds.start
        ) ?? bounds.start.addingTimeInterval(TimeInterval(minute * 60))
    }

    /// Clock minutes after midnight of `date` on the day containing `day`, held to
    /// `0...1440` for times outside that day.
    func minute(of date: Date, onDay day: Date) -> Int {
        let bounds = interval(of: .day, containing: day)
        if date <= bounds.start { return 0 }
        if date >= bounds.end { return Self.minutesPerDay }
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return (time.hour ?? 0) * 60 + (time.minute ?? 0)
    }
}
