import SwiftUI

/// Root of the Planner window: a sidebar of sections and the selected section's content.
struct PlannerRootView: View {
    @State private var selection: PlannerSection? = .today

    var body: some View {
        NavigationSplitView {
            List(PlannerSection.allCases, selection: $selection) { section in
                Label(section.title, systemImage: section.symbol)
            }
            .accessibilityLabel("Planner sections")
        } detail: {
            // A sidebar selection can be cleared with a Command-click, so fall back to Today.
            PlannerSectionView(section: selection ?? .today)
        }
    }
}
