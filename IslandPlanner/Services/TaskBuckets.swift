/// Every task in exactly one list: three of open work, the missed routine blocks, and the
/// completed ones.
struct TaskBuckets {
    /// Past their deadline, or, with no deadline, scheduled before today. Oldest first.
    var overdue: [TaskItem] = []
    /// Scheduled or due today and not overdue. Timed blocks first, in order.
    var today: [TaskItem] = []
    /// Every other open task, soonest first and undated last.
    var otherOpen: [TaskItem] = []
    /// Routine blocks left undone on an earlier day (`ScheduleEngine.isMissed`). They are
    /// not open work: leave them out of to-do lists. Oldest first.
    var missed: [TaskItem] = []
    /// Most recently completed first.
    var done: [TaskItem] = []
}
