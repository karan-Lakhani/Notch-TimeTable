import SwiftData
import SwiftUI

/// This week's and this month's goals. Progress is edited in the Planner.
struct IslandGoalsList: View {
    let now: Date

    @Query private var goals: [Goal]
    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    var body: some View {
        let engine = appState.scheduleEngine
        let weekly = engine.goals(goals, for: .week, containing: now)
        let monthly = engine.goals(goals, for: .month, containing: now)

        if weekly.isEmpty, monthly.isEmpty {
            EmptyStateView(
                symbol: "target",
                message: "No goals this week or month",
                actionTitle: "Open Planner",
                action: model.onOpenPlanner,
                isCompact: true
            )
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: Spacing.xs) {
                    IslandGoalSection(title: "This week", goals: weekly)
                    IslandGoalSection(title: "This month", goals: monthly)
                }
                .padding(.horizontal, Spacing.xs)
            }
        }
    }
}
