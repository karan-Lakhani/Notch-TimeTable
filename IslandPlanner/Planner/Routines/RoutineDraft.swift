import Foundation

/// The editable values of a routine. The category is held by `id`.
struct RoutineDraft {
    var title = ""
    var categoryID: UUID?
    /// `Calendar` weekday numbers: 1 is Sunday.
    var weekdays: Set<Int> = []
    /// Only the time of day of `start` and `end` is used.
    var start: Date
    var end: Date
    var isActive = true

    private let calendar: Calendar

    /// A new routine, offered as 09:00 to 10:00 with no days chosen yet.
    init(calendar: Calendar) {
        self.calendar = calendar
        start = Self.time(atMinute: 9 * 60, calendar: calendar)
        end = Self.time(atMinute: 10 * 60, calendar: calendar)
    }

    init(_ routine: RoutineBlock, calendar: Calendar) {
        self.calendar = calendar
        title = routine.title
        categoryID = routine.category?.id
        weekdays = Set(routine.weekdays)
        start = Self.time(atMinute: routine.startMinutes, calendar: calendar)
        end = Self.time(atMinute: routine.endMinutes, calendar: calendar)
        isActive = routine.isActive
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var startMinutes: Int {
        minutes(of: start)
    }

    /// An end of 00:00 is stored as 1440, the end of the same day.
    var endMinutes: Int {
        let minute = minutes(of: end)
        return minute == 0 ? ScheduleEngine.minutesPerDay : minute
    }

    /// Equal clock times would generate nothing.
    var hasLength: Bool {
        minutes(of: start) != minutes(of: end)
    }

    /// The block runs past midnight into the following day.
    var endsNextDay: Bool {
        endMinutes < startMinutes
    }

    var isValid: Bool {
        !trimmedTitle.isEmpty && !weekdays.isEmpty && hasLength
    }

    /// Lets a toggle bind to one weekday.
    subscript(includes weekday: Int) -> Bool {
        get { weekdays.contains(weekday) }
        set {
            if newValue {
                weekdays.insert(weekday)
            } else {
                weekdays.remove(weekday)
            }
        }
    }

    /// Sets the plain values. The caller resolves `categoryID`.
    func apply(to routine: RoutineBlock) {
        routine.title = trimmedTitle
        routine.weekdays = weekdays.sorted()
        routine.startMinutes = startMinutes
        routine.endMinutes = endMinutes
        routine.isActive = isActive
    }

    private func minutes(of date: Date) -> Int {
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return (time.hour ?? 0) * 60 + (time.minute ?? 0)
    }

    /// A time on a fixed winter day, so no daylight saving gap can move it.
    private static func time(atMinute minute: Int, calendar: Calendar) -> Date {
        let day = calendar.date(from: DateComponents(year: 2001, month: 1, day: 1)) ?? .now
        let clock = minute % ScheduleEngine.minutesPerDay
        return calendar.date(
            bySettingHour: clock / 60, minute: clock % 60, second: 0, of: day
        ) ?? day
    }
}
