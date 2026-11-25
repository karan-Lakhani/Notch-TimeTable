import SwiftUI

/// A heading and its goals. Nothing at all when there are none.
struct IslandGoalSection: View {
    let title: String
    let goals: [Goal]

    var body: some View {
        if !goals.isEmpty {
            Section {
                ForEach(goals) { goal in
                    IslandGoalRow(goal: goal)
                }
            } header: {
                IslandSectionHeader(title: title)
            }
        }
    }
}
