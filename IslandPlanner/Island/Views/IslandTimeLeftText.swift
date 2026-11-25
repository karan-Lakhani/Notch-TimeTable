import SwiftUI

/// "25 min left" for the running block, kept up to date.
struct IslandTimeLeftText: View {
    let task: TaskItem
    let engine: ScheduleEngine

    var body: some View {
        TimelineView(.periodic(from: task.scheduledStart ?? .now, by: IslandTiming.ringStep)) { timeline in
            if let left = engine.timeLeft(on: task, at: timeline.date) {
                Text(IslandText.timeLeft(left.seconds))
                    .font(Typography.countdown)
                    .foregroundStyle(Palette.islandSecondaryText)
            }
        }
    }
}
