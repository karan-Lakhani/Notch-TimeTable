import SwiftUI

/// Click state: tabs for today, this week and goals, and a way into the Planner.
struct IslandPanelView: View {
    let tasks: [TaskItem]
    let now: Date

    @Environment(IslandModel.self) private var model

    var body: some View {
        VStack(spacing: Spacing.xs) {
            HStack(spacing: Spacing.xxs) {
                ForEach(IslandTab.allCases) { tab in
                    IslandTabButton(title: tab.title, isSelected: model.tab == tab) {
                        model.tab = tab
                    }
                }
                Spacer()
                IslandIconButton(title: "Open Planner", symbol: "macwindow", action: model.onOpenPlanner)
            }
            switch model.tab {
            case .today:
                IslandTodayList(tasks: tasks, now: now)
            case .week:
                IslandWeekList(tasks: tasks, now: now)
            case .goals:
                IslandGoalsList(now: now)
            }
        }
        // Fixed, so changing tab cannot move the Island out from under the pointer.
        .frame(height: IslandLayout.panelHeight, alignment: .top)
    }
}
