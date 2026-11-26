import Foundation

/// Pure date logic over model arrays. All calendar questions go through `calendar`,
/// whose `firstWeekday` is the user's week start.
struct ScheduleEngine: Sendable {
    let calendar: Calendar

    /// Deadlines are instants: a task due at 17:00 is overdue at 17:01.
    func buckets(for tasks: [TaskItem], now: Date) -> TaskBuckets {
        let day = interval(of: .day, containing: now)
        var buckets = TaskBuckets()
        for task in tasks {
            if task.isDone {
                buckets.done.append(task)
            } else if isMissed(task, today: day) {
                buckets.missed.append(task)
            } else if isOverdue(task, now: now, today: day) {
                buckets.overdue.append(task)
            } else if isForDay(task, day: day) {
                buckets.today.append(task)
            } else {
                buckets.otherOpen.append(task)
            }
        }
        let last = Date.distantFuture
        buckets.overdue.sort {
            (dueDate($0) ?? last, $0.createdAt) < (dueDate($1) ?? last, $1.createdAt)
        }
        buckets.today.sort {
            ($0.scheduledStart ?? last, $0.deadline ?? last, $0.createdAt)
                < ($1.scheduledStart ?? last, $1.deadline ?? last, $1.createdAt)
        }
        buckets.otherOpen.sort {
            ($0.scheduledStart ?? $0.deadline ?? last, $0.createdAt)
                < ($1.scheduledStart ?? $1.deadline ?? last, $1.createdAt)
        }
        buckets.missed.sort {
            ($0.scheduledStart ?? last, $0.createdAt) < ($1.scheduledStart ?? last, $1.createdAt)
        }
        buckets.done.sort {
            ($0.completedAt ?? .distantPast, $0.createdAt)
                > ($1.completedAt ?? .distantPast, $1.createdAt)
        }
        return buckets
    }

    /// A routine block left undone whose time was entirely before today. It is not overdue,
    /// because the routine will come round again. One the user gave a deadline follows the
    /// deadline instead.
    func isMissed(_ task: TaskItem, at now: Date) -> Bool {
        isMissed(task, today: interval(of: .day, containing: now))
    }

    /// Every task, done or not, whose deadline falls on the calendar day containing `day`,
    /// from its midnight up to but not including the next. Earliest first.
    func dueTasks(in tasks: [TaskItem], on day: Date) -> [TaskItem] {
        let bounds = interval(of: .day, containing: day)
        return tasks
            .filter { task in
                guard let deadline = task.deadline else { return false }
                return deadline >= bounds.start && deadline < bounds.end
            }
            .sorted {
                ($0.deadline ?? .distantFuture, $0.createdAt, $0.id.uuidString)
                    < ($1.deadline ?? .distantFuture, $1.createdAt, $1.id.uuidString)
            }
    }

    /// Midnight starting the week or month that contains `date`.
    func periodStart(for period: GoalPeriod, containing date: Date) -> Date {
        interval(of: period == .week ? .weekOfYear : .month, containing: date).start
    }

    /// The goals of one week or month, oldest first.
    func goals(_ goals: [Goal], for period: GoalPeriod, containing date: Date) -> [Goal] {
        let wanted = periodStart(for: period, containing: date)
        // Judge a stored goal by the middle of its period, so changing the week start or
        // time zone does not push it into the neighbouring week or month.
        let toMiddle = period == .week ? 3 : 14
        return goals
            .filter { goal in
                guard goal.period == period,
                      let middle = calendar.date(byAdding: .day, value: toMiddle, to: goal.periodStart)
                else { return false }
                return periodStart(for: period, containing: middle) == wanted
            }
            .sorted { $0.createdAt < $1.createdAt }
    }

    /// Dated milestones in date order, then undated ones in the order they were added.
    func sortedMilestones(_ milestones: [Milestone]) -> [Milestone] {
        milestones.sorted {
            ($0.dueDate ?? .distantFuture, $0.createdAt) < ($1.dueDate ?? .distantFuture, $1.createdAt)
        }
    }

    func interval(of component: Calendar.Component, containing date: Date) -> DateInterval {
        // Nil only for components a calendar cannot divide time into; not these.
        calendar.dateInterval(of: component, for: date)
            ?? DateInterval(start: calendar.startOfDay(for: date), duration: 86_400)
    }

    private func dueDate(_ task: TaskItem) -> Date? {
        task.deadline ?? task.scheduledEnd ?? task.scheduledStart
    }

    func scheduledRange(_ task: TaskItem) -> (start: Date, end: Date)? {
        guard let start = task.scheduledStart ?? task.scheduledEnd else { return nil }
        return (start, task.scheduledEnd ?? start)
    }

    private func isOverdue(_ task: TaskItem, now: Date, today: DateInterval) -> Bool {
        if let deadline = task.deadline { return deadline < now }
        return isEarlierDay(task, than: today)
    }

    private func isMissed(_ task: TaskItem, today: DateInterval) -> Bool {
        !task.isDone && task.deadline == nil && task.isRoutineBlock
            && isEarlierDay(task, than: today)
    }

    /// Scheduled, and over before `today` began.
    private func isEarlierDay(_ task: TaskItem, than today: DateInterval) -> Bool {
        guard let range = scheduledRange(task) else { return false }
        return range.start < today.start && range.end <= today.start
    }

    /// A block ending exactly at midnight belongs to the day it started.
    func isForDay(_ task: TaskItem, day: DateInterval) -> Bool {
        if let deadline = task.deadline, deadline >= day.start, deadline < day.end { return true }
        guard let range = scheduledRange(task) else { return false }
        return range.start < day.end && (range.start >= day.start || range.end > day.start)
    }
}
