import Foundation

/// The editable values of a task. Relationships are held by `id`.
struct TaskDraft {
    var title = ""
    var categoryID: UUID?
    var projectID: UUID?
    var hasSchedule = false
    /// Moving the start keeps the block's length.
    var start: Date {
        didSet { end = end.addingTimeInterval(start.timeIntervalSince(oldValue)) }
    }
    var end: Date
    var hasDeadline = false
    var deadline: Date

    /// A new task. The dates are what the pickers offer once switched on: a one-hour block
    /// from the next full hour, and a deadline at the end of today.
    init(calendar: Calendar, now: Date = .now, projectID: UUID? = nil) {
        let nextHour = calendar.nextDate(
            after: now,
            matching: DateComponents(minute: 0),
            matchingPolicy: .nextTime
        ) ?? now
        start = nextHour
        end = calendar.date(byAdding: .hour, value: 1, to: nextHour) ?? nextHour
        deadline = calendar.date(bySettingHour: 23, minute: 59, second: 0, of: now) ?? now
        self.projectID = projectID
    }

    /// A new block on the week grid.
    init(calendar: Calendar, scheduled span: DateInterval) {
        self.init(calendar: calendar)
        hasSchedule = true
        // Setting the start moves the end, so the end is set second.
        start = span.start
        end = span.end
    }

    init(_ task: TaskItem, calendar: Calendar) {
        let defaults = TaskDraft(calendar: calendar)
        let storedStart = task.scheduledStart ?? task.scheduledEnd
        let taskStart = storedStart ?? defaults.start
        title = task.title
        categoryID = task.category?.id
        projectID = task.project?.id
        hasSchedule = storedStart != nil
        start = taskStart
        end = task.scheduledEnd
            ?? calendar.date(byAdding: .hour, value: 1, to: taskStart)
            ?? taskStart
        hasDeadline = task.deadline != nil
        deadline = task.deadline ?? defaults.deadline
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool {
        !trimmedTitle.isEmpty && (!hasSchedule || end > start)
    }

    /// Sets the plain values. The caller resolves `categoryID` and `projectID`.
    func apply(to task: TaskItem) {
        task.title = trimmedTitle
        task.scheduledStart = hasSchedule ? start : nil
        task.scheduledEnd = hasSchedule ? end : nil
        task.deadline = hasDeadline ? deadline : nil
    }
}
