/// Open tasks split into three disjoint groups, plus the completed ones.
struct TaskBuckets {
    /// Past their deadline, or, with no deadline, scheduled before today. Oldest first.
    var overdue: [TaskItem] = []
    /// Scheduled or due today and not overdue. Timed blocks first, in order.
    var today: [TaskItem] = []
    /// Every other open task, soonest first and undated last.
    var otherOpen: [TaskItem] = []
    /// Most recently completed first.
    var done: [TaskItem] = []
}
