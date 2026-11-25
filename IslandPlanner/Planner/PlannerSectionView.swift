import SwiftUI

/// Detail column for one section. Sections from later phases show an empty state.
struct PlannerSectionView: View {
    let section: PlannerSection

    var body: some View {
        content
            .navigationTitle(section.title)
    }

    @ViewBuilder
    private var content: some View {
        switch section {
        case .today:
            TodayView()
        case .projects:
            ProjectsView()
        case .goals:
            GoalsView()
        case .categories:
            CategoriesView()
        case .week, .routines, .review, .settings:
            EmptyStateView(symbol: section.symbol, message: section.emptyMessage)
        }
    }
}
