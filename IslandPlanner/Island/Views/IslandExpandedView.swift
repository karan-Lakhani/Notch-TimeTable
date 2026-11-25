import SwiftData
import SwiftUI

/// The opened Island: Now and Next, or the panel, over a glow in the current category colour.
struct IslandExpandedView: View {
    @Query private var tasks: [TaskItem]
    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    var body: some View {
        let now = model.currentDate
        let agenda = IslandAgenda(tasks: tasks, engine: appState.scheduleEngine, now: now)

        VStack(spacing: Spacing.xs) {
            switch model.openContent {
            case .summary:
                IslandSummaryView(agenda: agenda)
            case .panel:
                IslandPanelView(tasks: tasks, now: now)
            }
            if let message = model.errorMessage {
                IslandErrorBanner(message: message) { model.errorMessage = nil }
            }
        }
        .frame(width: IslandLayout.openWidth)
        .background {
            if let category = agenda.current?.category {
                IslandGlow(tint: Color(storedHex: category.colorHex))
                    .padding(.horizontal, -IslandLayout.notchContentInset)
                    .padding(.bottom, -IslandLayout.notchContentInset)
            }
        }
        .onExitCommand(perform: model.onDismiss)
        .modifier(IslandRefresh(tasks: tasks, now: now))
    }
}
