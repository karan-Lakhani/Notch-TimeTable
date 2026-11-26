import Foundation

/// What is happening at one moment, as `ScheduleEngine` answers it.
@MainActor
struct IslandAgenda {
    let progress: ProgressSummary
    private let foundCurrent: TaskItem?
    private let foundNext: TaskItem?

    /// Nil once deleted, even if that happened after this agenda was made.
    var current: TaskItem? {
        foundCurrent?.isLive == true ? foundCurrent : nil
    }

    var next: TaskItem? {
        foundNext?.isLive == true ? foundNext : nil
    }

    init(tasks: [TaskItem], engine: ScheduleEngine, now: Date) {
        let live = tasks.filter(\.isLive)
        foundCurrent = engine.currentTask(in: live, at: now)
        foundNext = engine.nextTask(in: live, at: now)
        progress = engine.todayProgress(for: live, at: now)
    }
}
