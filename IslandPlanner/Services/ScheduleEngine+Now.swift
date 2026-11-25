import Foundation

/// What the Island shows at a given moment.
///
/// A *block* is a task with a start and a later end. A task with only a start can be
/// "next" but is never "current", because there is no time left to show for it.
extension ScheduleEngine {
    /// The open block running at `now`: `start <= now < end`, on whichever day it began.
    ///
    /// Where blocks overlap, the one that started last wins (a call inside a study block),
    /// then the one ending first. The outer block returns when the inner one ends or is
    /// completed.
    func currentTask(in tasks: [TaskItem], at now: Date) -> TaskItem? {
        tasks
            .filter { runningBlock($0, at: now) != nil }
            .min {
                // Starts are compared the other way round: latest first.
                ($1.scheduledStart ?? .distantPast, $0.scheduledEnd ?? .distantFuture,
                 $0.createdAt, $0.id.uuidString)
                    < ($0.scheduledStart ?? .distantPast, $1.scheduledEnd ?? .distantFuture,
                       $1.createdAt, $1.id.uuidString)
            }
    }

    /// The open task with the earliest start after `now` and before midnight. Among equal
    /// starts, the one ending first.
    func nextTask(in tasks: [TaskItem], at now: Date) -> TaskItem? {
        let midnight = interval(of: .day, containing: now).end
        return tasks
            .filter { task in
                guard !task.isDone, let start = task.scheduledStart else { return false }
                return start > now && start < midnight
            }
            .min {
                ($0.scheduledStart ?? .distantFuture, $0.scheduledEnd ?? .distantFuture,
                 $0.createdAt, $0.id.uuidString)
                    < ($1.scheduledStart ?? .distantFuture, $1.scheduledEnd ?? .distantFuture,
                       $1.createdAt, $1.id.uuidString)
            }
    }

    /// Nil unless `task` is an open block running at `now`.
    func timeLeft(on task: TaskItem, at now: Date) -> TimeLeft? {
        guard let block = runningBlock(task, at: now) else { return nil }
        let seconds = block.end.timeIntervalSince(now)
        return TimeLeft(
            seconds: seconds,
            fractionRemaining: seconds / block.end.timeIntervalSince(block.start)
        )
    }

    /// Today's tasks are those scheduled or due today, done or not, plus anything completed
    /// today. Open tasks left over from earlier days are not counted.
    func todayProgress(for tasks: [TaskItem], at now: Date) -> ProgressSummary {
        let day = interval(of: .day, containing: now)
        let todays = tasks.filter { task in
            if isForDay(task, day: day) { return true }
            guard let completedAt = task.completedAt else { return false }
            return completedAt >= day.start && completedAt < day.end
        }
        return ProgressSummary(completed: todays.count(where: \.isDone), total: todays.count)
    }

    /// The seven days of the week containing `date`, in the user's week order, including
    /// empty days.
    ///
    /// Each task, done or not, is listed once: on the day its schedule starts (the first
    /// day, if it runs over from last week), otherwise on the day it is due. Within a day,
    /// scheduled tasks come first in time order.
    func week(of tasks: [TaskItem], containing date: Date) -> [DaySchedule] {
        let week = interval(of: .weekOfYear, containing: date)
        var listed: [Date: [(task: TaskItem, time: Date)]] = [:]
        for task in tasks {
            if let range = scheduledRange(task), range.start < week.end,
               range.start >= week.start || range.end > week.start {
                let day = calendar.startOfDay(for: max(range.start, week.start))
                listed[day, default: []].append((task, range.start))
            } else if let deadline = task.deadline, deadline >= week.start, deadline < week.end {
                let day = calendar.startOfDay(for: deadline)
                listed[day, default: []].append((task, .distantFuture))
            }
        }
        return (0..<7).compactMap { offset in
            guard let shifted = calendar.date(byAdding: .day, value: offset, to: week.start)
            else { return nil }
            let day = calendar.startOfDay(for: shifted)
            let entries = (listed[day] ?? []).sorted {
                ($0.time, $0.task.deadline ?? .distantFuture, $0.task.createdAt)
                    < ($1.time, $1.task.deadline ?? .distantFuture, $1.task.createdAt)
            }
            return DaySchedule(date: day, tasks: entries.map(\.task))
        }
    }

    /// The first moment after `now` at which time alone changes an answer from this engine:
    /// a block starting or ending, a deadline passing, or midnight. Schedule one refresh
    /// for it, and recompute when tasks change. `TimeLeft` counts down continuously and is
    /// not covered. For a deadline this is one second after it, never at it, because a task
    /// is not overdue until the deadline is behind `now`.
    func nextChange(in tasks: [TaskItem], after now: Date) -> Date {
        var next = interval(of: .day, containing: now).end
        for task in tasks where !task.isDone {
            // Overdue begins just *after* the deadline, so refresh a second later.
            let overdueFrom = task.deadline?.addingTimeInterval(1)
            for moment in [task.scheduledStart, task.scheduledEnd, overdueFrom] {
                if let moment, moment > now, moment < next {
                    next = moment
                }
            }
        }
        return next
    }

    private func runningBlock(_ task: TaskItem, at now: Date) -> (start: Date, end: Date)? {
        guard !task.isDone,
              let start = task.scheduledStart,
              let end = task.scheduledEnd,
              start <= now, now < end
        else { return nil }
        return (start, end)
    }
}
