import SwiftUI

/// Redraws the Island at the next moment time alone changes what it shows.
struct IslandRefresh: ViewModifier {
    private struct Key: Equatable {
        let next: Date
        let refreshCount: Int
    }

    let tasks: [TaskItem]
    let now: Date

    @Environment(AppState.self) private var appState
    @Environment(IslandModel.self) private var model

    func body(content: Content) -> some View {
        let next = appState.scheduleEngine.nextChange(in: tasks.filter(\.isLive), after: now)
        content.task(id: Key(next: next, refreshCount: model.refreshCount)) {
            do { try await Task.sleep(for: .seconds(next.timeIntervalSinceNow)) } catch { return }
            model.refresh()
        }
    }
}
