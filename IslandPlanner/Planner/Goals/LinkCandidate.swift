import Foundation

/// A task offered for linking to a goal, copied out so that the list never reads a task a
/// routine refresh has removed.
struct LinkCandidate: Identifiable, Equatable {
    /// How far back history is offered, at the least.
    static let recentDays = 14

    let id: UUID
    let title: String
    let date: Date?
    let isDone: Bool
    let isMissed: Bool

    /// History older than this is left out: the start of the goal's period, and never less
    /// than `recentDays` ago.
    static func cutoff(
        period: GoalPeriod,
        anchor: Date,
        engine: ScheduleEngine,
        now: Date
    ) -> Date {
        let recent = engine.calendar.date(byAdding: .day, value: -recentDays, to: now) ?? now
        return min(engine.periodStart(for: period, containing: anchor), recent)
    }

    /// `linked` tasks first, whatever their age, then overdue, today, other open, missed and
    /// done.
    /// Left out: tasks done before `cutoff`, and open blocks with no deadline that ended
    /// before it.
    static func candidates(
        from tasks: [TaskItem],
        linked: Set<UUID>,
        cutoff: Date,
        engine: ScheduleEngine,
        now: Date
    ) -> [LinkCandidate] {
        let offered = tasks.filter { task in
            if linked.contains(task.id) { return true }
            if let completedAt = task.completedAt { return completedAt >= cutoff }
            if task.deadline == nil, let blockEnd = task.scheduledEnd ?? task.scheduledStart {
                return blockEnd >= cutoff
            }
            return true
        }
        let buckets = engine.buckets(for: offered, now: now)
        let open = buckets.overdue + buckets.today + buckets.otherOpen
        let ordered = open + buckets.missed + buckets.done
        let missed = Set(buckets.missed.map(\.id))
        let first = ordered.filter { linked.contains($0.id) }
        let rest = ordered.filter { !linked.contains($0.id) }
        return (first + rest).map { task in
            LinkCandidate(
                id: task.id,
                title: task.title,
                date: task.scheduledStart ?? task.deadline,
                isDone: task.isDone,
                isMissed: missed.contains(task.id)
            )
        }
    }
}
