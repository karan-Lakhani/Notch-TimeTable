import SwiftUI

/// Overdue and today's tasks, undated ones, and what has been finished today.
struct IslandTodayList: View {
    let tasks: [TaskItem]
    let now: Date

    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    var body: some View {
        let engine = appState.scheduleEngine
        let buckets = engine.buckets(for: tasks.filter(\.isLive), now: now)
        let undated = buckets.otherOpen.filter {
            $0.scheduledStart == nil && $0.scheduledEnd == nil && $0.deadline == nil
        }
        // A finished task is listed if the engine counts it towards today.
        let doneToday = buckets.done.filter { engine.todayProgress(for: [$0], at: now).total > 0 }

        if buckets.overdue.isEmpty, buckets.today.isEmpty, undated.isEmpty, doneToday.isEmpty {
            EmptyStateView(
                symbol: "sun.max",
                message: "Nothing for today",
                actionTitle: "Open Planner",
                action: model.onOpenPlanner,
                isCompact: true
            )
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.xxs) {
                    IslandTaskSection(title: "Overdue", tasks: buckets.overdue, showsDay: true)
                    IslandTaskSection(title: "Today", tasks: buckets.today)
                    IslandTaskSection(title: "No date", tasks: undated)
                    IslandTaskSection(title: "Done today", tasks: doneToday)
                }
            }
        }
    }
}
