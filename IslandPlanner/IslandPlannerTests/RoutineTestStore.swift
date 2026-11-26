import Foundation
import SwiftData

@testable import IslandPlanner

/// A calendar in `zone`; weeks start on Monday unless `firstWeekday` says otherwise.
func testCalendar(_ zone: String = "Etc/GMT-8", firstWeekday: Int = 2) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: zone)!
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// A wall-clock time in the test zone (UTC+8). November 2026 unless a month is given: Thursday is the 26th.
func localTime(_ day: Int, _ hour: Int = 0, _ minute: Int = 0, month: Int = 11) -> Date {
    testCalendar().date(
        from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
    )!
}

/// An in-memory store with the routine operations the app performs.
@MainActor
struct RoutineTestStore {
    let container: ModelContainer
    var context: ModelContext { container.mainContext }
    let undoManager = UndoManager()
    let engine = ScheduleEngine(calendar: testCalendar())

    /// Thursday noon.
    static let now = localTime(26, 12)

    init(container: ModelContainer? = nil) throws {
        self.container = try container ?? makeEmptyContainer()
        undoManager.groupsByEvent = false
    }

    @discardableResult
    func routine(
        _ title: String,
        on weekdays: [Int],
        from start: Int,
        to end: Int,
        category: Category? = nil
    ) throws -> RoutineBlock {
        let routine = RoutineBlock(
            title: title, weekdays: weekdays, startMinutes: start * 60, endMinutes: end * 60
        )
        context.insert(routine)
        routine.category = category
        try context.save()
        return routine
    }

    func category(_ name: String) throws -> Category {
        let category = Category(name: name, colorHex: "#30D158", symbol: "briefcase")
        context.insert(category)
        try context.save()
        return category
    }

    @discardableResult
    func refresh(
        at now: Date = RoutineTestStore.now,
        engine: ScheduleEngine? = nil
    ) throws -> RoutineRefresh {
        try RoutineService.refresh(in: context, engine: engine ?? self.engine, now: now)
    }

    func tasks() throws -> [TaskItem] {
        try context.fetch(FetchDescriptor<TaskItem>()).sorted {
            ($0.scheduledStart ?? .distantFuture, $0.title)
                < ($1.scheduledStart ?? .distantFuture, $1.title)
        }
    }

    func task(_ title: String = "", on day: Int, month: Int = 11) throws -> TaskItem? {
        let key = 2026 * 10_000 + month * 100 + day
        return try tasks().first { task in
            guard let start = task.scheduledStart else { return false }
            return engine.dayKey(for: start) == key && (title.isEmpty || task.title == title)
        }
    }

    /// The saved blocks as "title day.month hh:mm-hh:mm" in the test zone, in time order.
    func blocks() throws -> [String] {
        let reader = ModelContext(container)
        let calendar = testCalendar()
        func clock(_ date: Date) -> String {
            let parts = calendar.dateComponents([.hour, .minute], from: date)
            return String(format: "%02d:%02d", parts.hour!, parts.minute!)
        }
        let tasks = try reader.fetch(FetchDescriptor<TaskItem>()).sorted {
            ($0.scheduledStart ?? .distantFuture, $0.title)
                < ($1.scheduledStart ?? .distantFuture, $1.title)
        }
        return withExtendedLifetime(reader) {
            tasks.map { task in
                guard let start = task.scheduledStart, let end = task.scheduledEnd else {
                    return "\(task.title) unscheduled"
                }
                let parts = calendar.dateComponents([.day, .month], from: start)
                return "\(task.title) \(parts.day!).\(parts.month!) \(clock(start))-\(clock(end))"
            }
        }
    }

    /// Everything routines touch, as saved, for comparing before and after undo.
    func savedState() throws -> [String] {
        let reader = ModelContext(container)
        var lines: [String] = []
        for r in try reader.fetch(FetchDescriptor<RoutineBlock>()) {
            lines.append(
                "routine \(r.id) \(r.title) \(r.weekdays) \(r.startMinutes)-\(r.endMinutes) "
                    + "\(r.isActive) category=\(r.category?.name ?? "-") "
                    + "tasks=\(r.generatedTasks.map(\.id.uuidString).sorted())"
            )
        }
        for t in try reader.fetch(FetchDescriptor<TaskItem>()) {
            lines.append(
                "task \(t.id) \(t.title) \(String(describing: t.scheduledStart)) "
                    + "\(String(describing: t.scheduledEnd)) \(t.isDone) \(t.createdAt) "
                    + "category=\(t.category?.name ?? "-") project=\(t.project?.name ?? "-") "
                    + "routine=\(t.sourceRoutine?.title ?? "-") goals=\(t.goals.map(\.title).sorted())"
            )
        }
        for o in try reader.fetch(FetchDescriptor<RoutineOccurrence>()) {
            lines.append(
                "record \(o.routineID) \(o.day) \(o.taskID) \(o.title) \(o.start) \(o.end) "
                    + "\(String(describing: o.categoryID))"
            )
        }
        return withExtendedLifetime(reader) { lines.sorted() }
    }

    func delete(_ task: TaskItem) throws {
        try DeletionService.delete(task, in: context, undoManager: undoManager)
    }

    func delete(_ routine: RoutineBlock, at now: Date = RoutineTestStore.now) throws {
        try DeletionService.delete(routine, in: context, undoManager: undoManager, now: now)
    }
}
