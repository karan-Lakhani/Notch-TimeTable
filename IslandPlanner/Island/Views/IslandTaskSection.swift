import SwiftUI

/// A heading and its tasks. Nothing at all when there are none.
struct IslandTaskSection: View {
    let title: String
    let tasks: [TaskItem]
    var showsDay = false

    var body: some View {
        // Filtered before ForEach, which reads each task's id.
        let live = tasks.filter(\.isLive)
        if !live.isEmpty {
            Section {
                ForEach(live) { task in
                    IslandTaskRow(task: task, showsDay: showsDay)
                }
            } header: {
                IslandSectionHeader(title: title)
            }
        }
    }
}
