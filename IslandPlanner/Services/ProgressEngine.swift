/// A count of finished units out of a total.
struct ProgressSummary: Equatable, Sendable {
    let completed: Int
    let total: Int

    /// 0 to 1, and 0 when there is nothing to do.
    var fraction: Double {
        total > 0 ? Double(completed) / Double(total) : 0
    }
}

/// Progress arithmetic for goals and projects.
enum ProgressEngine {
    static func clampedTarget(_ target: Int) -> Int {
        max(target, 1)
    }

    /// Keeps goal progress within `0...target`.
    static func clampedProgress(_ progress: Int, target: Int) -> Int {
        min(max(progress, 0), clampedTarget(target))
    }

    static func goalProgress(_ goal: Goal) -> ProgressSummary {
        ProgressSummary(
            completed: clampedProgress(goal.progress, target: goal.target),
            total: clampedTarget(goal.target)
        )
    }

    /// Each linked task and each milestone counts as one unit.
    static func projectProgress(tasks: [TaskItem], milestones: [Milestone]) -> ProgressSummary {
        ProgressSummary(
            completed: tasks.count(where: \.isDone) + milestones.count(where: \.isDone),
            total: tasks.count + milestones.count
        )
    }
}
