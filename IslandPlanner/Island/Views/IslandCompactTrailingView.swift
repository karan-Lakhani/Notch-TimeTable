import SwiftData
import SwiftUI

/// Right of the notch: the time-left ring, or when the next block starts, or today's progress.
struct IslandCompactTrailingView: View {
    @Query private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    var body: some View {
        let engine = appState.scheduleEngine
        let agenda = IslandAgenda(tasks: tasks, engine: engine, now: model.currentDate)

        Button(action: model.onShowPanel) {
            Group {
                if model.errorMessage != nil {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(Palette.alert)
                        .accessibilityLabel("A change could not be saved")
                } else if let current = agenda.current {
                    IslandTimeRing(task: current, engine: engine)
                } else if let start = agenda.next?.scheduledStart {
                    Text(IslandText.time(start))
                        .font(Typography.countdown)
                        .foregroundStyle(Palette.islandSecondaryText)
                        .accessibilityLabel("Starts at \(IslandText.time(start))")
                } else {
                    IslandRing(
                        fraction: agenda.progress.fraction,
                        tint: Palette.islandPrimaryText,
                        diameter: IslandLayout.compactRingDiameter,
                        lineWidth: IslandLayout.compactRingWidth
                    )
                    .accessibilityElement()
                    .accessibilityLabel("Today’s progress")
                    .accessibilityValue("\(agenda.progress.completed) of \(agenda.progress.total) done")
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows your tasks")
    }
}
