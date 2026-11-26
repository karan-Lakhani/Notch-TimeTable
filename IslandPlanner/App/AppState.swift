import Foundation
import Observation

/// State shared between the Island and the Planner window.
@MainActor
@Observable
final class AppState {
    /// The one calendar all date logic uses: system time zone, configurable week start.
    private(set) var calendar: Calendar

    /// Set by `App/` once SwiftUI can open windows; the Island's hosting panel cannot.
    @ObservationIgnored var openPlannerHandler: (() -> Void)?

    /// Set by `App/` to regenerate routine blocks once `calendar` has changed.
    @ObservationIgnored var calendarDidChangeHandler: (() -> Void)?

    /// - Parameter firstWeekday: 1 is Sunday, 2 is Monday. Settings will make this editable.
    init(firstWeekday: Int = 2) {
        calendar = Self.systemCalendar(firstWeekday: firstWeekday)
        // The app stays running for weeks, so follow a change of time zone.
        NotificationCenter.default.addObserver(
            forName: .NSSystemTimeZoneDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.calendar = Self.systemCalendar(firstWeekday: self.calendar.firstWeekday)
                self.calendarDidChangeHandler?()
            }
        }
    }

    var scheduleEngine: ScheduleEngine {
        ScheduleEngine(calendar: calendar)
    }

    func openPlanner() {
        openPlannerHandler?()
    }

    private static func systemCalendar(firstWeekday: Int) -> Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = firstWeekday
        return calendar
    }
}
