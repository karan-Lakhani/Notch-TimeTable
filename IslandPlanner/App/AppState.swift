import Foundation
import Observation

/// State shared between the Island and the Planner window.
@MainActor
@Observable
final class AppState {
    /// The one calendar all date logic uses: system time zone, configurable week start.
    private(set) var calendar: Calendar

    /// - Parameter firstWeekday: 1 is Sunday, 2 is Monday. Settings will make this editable.
    init(firstWeekday: Int = 2) {
        var calendar = Calendar.current
        calendar.firstWeekday = firstWeekday
        self.calendar = calendar
    }

    var scheduleEngine: ScheduleEngine {
        ScheduleEngine(calendar: calendar)
    }
}
