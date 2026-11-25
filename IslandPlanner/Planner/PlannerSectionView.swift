import SwiftUI

/// Detail column for one section. Only empty states until data arrives in Phase 1.
struct PlannerSectionView: View {
    let section: PlannerSection

    var body: some View {
        EmptyStateView(symbol: section.symbol, message: section.emptyMessage)
            .navigationTitle(section.title)
    }
}
