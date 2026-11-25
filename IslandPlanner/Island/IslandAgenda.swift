import Foundation

/// What is happening at one moment, as `ScheduleEngine` answers it.
@MainActor
struct IslandAgenda {
    let current: TaskItem?
    let next: TaskItem?
    let progress: ProgressSummary

    init(tasks: [TaskItem], engine: ScheduleEngine, now: Date) {
        current = engine.currentTask(in: tasks, at: now)
        next = engine.nextTask(in: tasks, at: now)
        progress = engine.todayProgress(for: tasks, at: now)
    }
}
