import Foundation

/// How a routine's days and times read in the list.
struct RoutineText {
    let calendar: Calendar

    /// All seven weekday numbers, starting with the calendar's first day.
    var orderedWeekdays: [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    func days(_ weekdays: [Int]) -> String {
        let chosen = Set(weekdays)
        if chosen.isEmpty { return "No days" }
        if chosen == Set(1...7) { return "Every day" }
        if chosen == Set(2...6) { return "Weekdays" }
        if chosen == [1, 7] { return "Weekends" }
        return orderedWeekdays
            .filter(chosen.contains)
            .map { calendar.shortWeekdaySymbols[$0 - 1] }
            .formatted(.list(type: .and, width: .narrow))
    }

    func times(start: Int, end: Int) -> String {
        let suffix = end < start ? " (next day)" : ""
        return "\(clock(start)) – \(clock(end))\(suffix)"
    }

    private func clock(_ minute: Int) -> String {
        let day = calendar.date(from: DateComponents(year: 2001, month: 1, day: 1)) ?? .now
        let wrapped = minute % ScheduleEngine.minutesPerDay
        let time = calendar.date(
            bySettingHour: wrapped / 60, minute: wrapped % 60, second: 0, of: day
        ) ?? day
        return time.formatted(date: .omitted, time: .shortened)
    }
}
