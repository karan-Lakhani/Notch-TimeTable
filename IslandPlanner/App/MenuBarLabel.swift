import SwiftUI

/// The menu bar icon. It exists from launch, so it is where `openWindow` is captured for
/// parts of the app that are not hosted by a SwiftUI scene.
struct MenuBarLabel: View {
    @Environment(AppState.self) private var appState
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Label("Island Planner", systemImage: "capsule.tophalf.filled")
            .labelStyle(.iconOnly)
            .task {
                appState.openPlannerHandler = { [openWindow] in
                    NSApplication.shared.activate()
                    openWindow(id: WindowID.planner)
                }
            }
    }
}
