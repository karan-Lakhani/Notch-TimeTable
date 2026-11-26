import SwiftUI

/// This week's tasks under their days. Days with nothing are left out.
struct IslandWeekList: View {
    let tasks: [TaskItem]
    let now: Date

    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    var body: some View {
        let engine = appState.scheduleEngine
        let days = engine.week(of: tasks.filter(\.isLive), containing: now).filter { !$0.tasks.isEmpty }

        if days.isEmpty {
            EmptyStateView(
                symbol: "calendar",
                message: "Nothing planned this week",
                actionTitle: "Open Planner",
                action: model.onOpenPlanner,
                isCompact: true
            )
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.xxs) {
                    ForEach(days) { day in
                        IslandTaskSection(title: title(for: day.date), tasks: day.tasks)
                    }
                }
            }
        }
    }

    private func title(for date: Date) -> String {
        let name = date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated))
        return appState.calendar.isDate(date, inSameDayAs: now) ? "Today, \(name)" : name
    }
}
