import SwiftUI

/// A heading and its tasks. Nothing at all when there are none.
struct IslandTaskSection: View {
    let title: String
    let tasks: [TaskItem]
    var showsDay = false

    var body: some View {
        if !tasks.isEmpty {
            Section {
                ForEach(tasks) { task in
                    IslandTaskRow(task: task, showsDay: showsDay)
                }
            } header: {
                IslandSectionHeader(title: title)
            }
        }
    }
}
