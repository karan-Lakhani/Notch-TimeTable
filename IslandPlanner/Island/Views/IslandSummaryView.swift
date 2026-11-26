import SwiftUI

/// Hover state: today's progress, Now, Next and the complete button, then anything due
/// today. A click opens the panel.
struct IslandSummaryView: View {
    let agenda: IslandAgenda

    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let due = agenda.due

        VStack(spacing: Spacing.xs) {
            HStack(spacing: Spacing.s) {
                Button(action: model.onShowPanel) {
                    HStack(spacing: Spacing.s) {
                        IslandProgressBadge(progress: agenda.progress)

                        VStack(alignment: .leading, spacing: Spacing.xxs) {
                            IslandAgendaLine(
                                caption: "Now",
                                task: agenda.current,
                                emptyText: "Nothing scheduled",
                                isCurrent: true
                            ) {
                                if let current = agenda.current {
                                    IslandTimeLeftText(task: current, engine: appState.scheduleEngine)
                                }
                            }
                            IslandAgendaLine(
                                caption: "Next",
                                task: agenda.next,
                                emptyText: "Nothing else today",
                                isCurrent: false
                            ) {
                                if let start = agenda.next?.scheduledStart {
                                    Text(IslandText.time(start))
                                        .font(Typography.countdown)
                                        .foregroundStyle(Palette.islandSecondaryText)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Shows all tasks")

                if let current = agenda.current {
                    IslandCompleteButton(
                        name: current.title,
                        isDone: current.isDone,
                        tint: current.category.map { Color(storedHex: $0.colorHex) }
                            ?? Palette.islandPrimaryText
                    ) {
                        withAnimation(reduceMotion ? nil : Motion.celebrate) {
                            model.toggleDone(current)
                        }
                    }
                }
                IslandIconButton(title: "Show all tasks", symbol: "chevron.down", action: model.onShowPanel)
            }

            if let first = due.first {
                IslandDueLine(
                    task: first,
                    moreCount: due.count - 1,
                    isPassed: first.deadline.map { $0 < agenda.now } ?? false
                )
            }
        }
    }
}
