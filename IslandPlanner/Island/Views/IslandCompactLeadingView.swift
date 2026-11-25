import SwiftData
import SwiftUI

/// Left of the notch: the category dot and the title of the running block, or of the next one.
struct IslandCompactLeadingView: View {
    @Query private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    var body: some View {
        let now = model.currentDate
        let agenda = IslandAgenda(tasks: tasks, engine: appState.scheduleEngine, now: now)
        let featured = agenda.current ?? agenda.next

        Button(action: model.onShowPanel) {
            HStack(spacing: Spacing.xxs) {
                if let featured {
                    IslandCategoryDot(category: featured.category, isFilled: agenda.current != nil)
                }
                WidthCapLayout(maxWidth: IslandLayout.compactTitleMaxWidth) {
                    Text(featured?.title ?? "Free")
                        .font(Typography.islandTitle)
                        .lineLimit(1)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spokenLabel(agenda))
        .accessibilityHint("Shows your tasks")
        .modifier(IslandRefresh(tasks: tasks, now: now))
    }

    private func spokenLabel(_ agenda: IslandAgenda) -> String {
        if let current = agenda.current { return "Now: \(current.title)" }
        if let next = agenda.next { return "Next: \(next.title)" }
        return "Nothing else scheduled today"
    }
}
