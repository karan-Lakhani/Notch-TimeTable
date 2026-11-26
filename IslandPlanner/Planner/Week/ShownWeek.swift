import Foundation

/// The week on screen, counted from the current one. It starts on the calendar's first day.
struct ShownWeek {
    let offset: Int
    let now: Date
    let engine: ScheduleEngine

    var start: Date {
        let current = engine.periodStart(for: .week, containing: now)
        return engine.calendar.date(byAdding: .weekOfYear, value: offset, to: current) ?? current
    }

    var days: [Date] {
        let start = start
        return (0..<7).compactMap { engine.calendar.date(byAdding: .day, value: $0, to: start) }
    }

    var label: String {
        let start = start
        let lastDay = engine.calendar.date(byAdding: .day, value: 6, to: start) ?? start
        return (start..<lastDay).formatted(date: .abbreviated, time: .omitted)
    }

    /// The offset of the week containing `date`.
    func offset(containing date: Date) -> Int {
        let current = engine.periodStart(for: .week, containing: now)
        let wanted = engine.periodStart(for: .week, containing: date)
        let distance = engine.calendar.dateComponents([.weekOfYear], from: current, to: wanted)
        return distance.weekOfYear ?? 0
    }

    /// Where to follow a block stepped from `old` to `new`, or nil to stay: when its start
    /// did not change, or when part of it is still on this week.
    func offset(following new: DateInterval, from old: DateInterval) -> Int? {
        let start = start
        guard new.start != old.start,
              let end = engine.calendar.date(byAdding: .day, value: 7, to: start),
              new.start >= end || new.end <= start
        else { return nil }
        return offset(containing: new.start)
    }

    /// The hour offered by a "new block" button: the next full hour today, otherwise 09:00.
    func defaultSpan(on day: Date) -> DateInterval {
        var minute = 9 * 60
        if engine.calendar.isDate(day, inSameDayAs: now) {
            let hour = engine.calendar.component(.hour, from: now)
            minute = min(hour + 1, 23) * 60
        }
        return DateInterval(
            start: engine.date(atMinute: minute, of: day),
            end: engine.date(atMinute: minute + 60, of: day)
        )
    }

    /// Today if it is on screen, otherwise the first day.
    var defaultDay: Date {
        offset == 0 ? now : start
    }
}
