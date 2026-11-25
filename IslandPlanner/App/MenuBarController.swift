import SwiftUI

/// Contents of the menu bar item's drop-down menu.
struct MenuBarMenu: View {
    @Environment(AppState.self) private var appState

    var body: some View {
        Button("Open Planner") {
            appState.openPlanner()
        }
        .keyboardShortcut("o")

        Divider()

        Button("Quit Island Planner") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
