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
        case .categories:
            CategoriesView()
        case .today, .week, .routines, .projects, .goals, .review, .settings:
            EmptyStateView(symbol: section.symbol, message: section.emptyMessage)
        }
    }
}
