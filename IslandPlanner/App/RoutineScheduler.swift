import AppKit
import SwiftData
import os

/// Runs routine generation whenever time or the calendar moves on. The Planner also
/// refreshes after saving a routine.
@MainActor
final class RoutineScheduler {
    private let context: ModelContext
    private let appState: AppState
    private let logger = Logger(subsystem: "com.islandplanner", category: "routines")

    init(context: ModelContext, appState: AppState) {
        self.context = context
        self.appState = appState
    }

    /// Refreshes now, then on a new day, on wake and when the calendar changes.
    func start() {
        // Called after the calendar has been replaced, so the new time zone applies.
        appState.calendarDidChangeHandler = { [weak self] in self?.refresh() }
        observe(.NSCalendarDayChanged, in: .default)
        observe(NSWorkspace.didWakeNotification, in: NSWorkspace.shared.notificationCenter)
        refresh()
    }

    private func observe(_ name: Notification.Name, in center: NotificationCenter) {
        center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.refresh() }
        }
    }

    private func refresh() {
        do {
            try RoutineService.refresh(in: context, engine: appState.scheduleEngine)
        } catch {
            // The next trigger tries again.
            logger.error("Generating routine blocks failed: \(error)")
        }
    }
}
