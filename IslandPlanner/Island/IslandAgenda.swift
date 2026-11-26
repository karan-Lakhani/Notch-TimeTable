import Foundation

/// What is happening at one moment, as `ScheduleEngine` answers it.
@MainActor
struct IslandAgenda {
    /// The moment the answers are for.
    let now: Date
    let progress: ProgressSummary
    private let foundCurrent: TaskItem?
    private let foundNext: TaskItem?
    private let foundDue: [TaskItem]

    /// Nil once deleted, even if that happened after this agenda was made.
    var current: TaskItem? {
        foundCurrent?.isLive == true ? foundCurrent : nil
    }

    var next: TaskItem? {
        foundNext?.isLive == true ? foundNext : nil
    }

    /// Open tasks with a deadline today, in the engine's order, leaving out whatever is
    /// already shown as Now or Next.
    var due: [TaskItem] {
        foundDue.filter { $0.isLive && !$0.isDone }
    }

    init(tasks: [TaskItem], engine: ScheduleEngine, now: Date) {
        let live = tasks.filter(\.isLive)
        let current = engine.currentTask(in: live, at: now)
        let next = engine.nextTask(in: live, at: now)
        self.now = now
        foundCurrent = current
        foundNext = next
        foundDue = engine.dueTasks(in: live, on: now)
            .filter { $0.id != current?.id && $0.id != next?.id }
        progress = engine.todayProgress(for: live, at: now)
    }
}
