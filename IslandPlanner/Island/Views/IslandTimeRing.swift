import SwiftUI

/// The share of the running block that is left, emptying as it goes.
struct IslandTimeRing: View {
    let task: TaskItem
    let engine: ScheduleEngine

    var body: some View {
        TimelineView(.periodic(from: task.scheduledStart ?? .now, by: IslandTiming.ringStep)) { timeline in
            let left = engine.timeLeft(on: task, at: timeline.date)
            IslandRing(
                fraction: left?.fractionRemaining ?? 0,
                tint: task.category.map { Color(storedHex: $0.colorHex) }
                    ?? Palette.islandPrimaryText,
                diameter: IslandLayout.compactRingDiameter,
                lineWidth: IslandLayout.compactRingWidth
            )
            .accessibilityElement()
            .accessibilityLabel("Time in \(task.title)")
            .accessibilityValue(left.map { IslandText.timeLeft($0.seconds) } ?? "Finished")
        }
    }
}
