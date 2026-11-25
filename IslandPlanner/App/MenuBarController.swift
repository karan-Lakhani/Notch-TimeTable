import SwiftUI

/// Contents of the menu bar item's drop-down menu.
struct MenuBarMenu: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Open Planner") {
            // An LSUIElement app is not activated automatically, so bring it forward first.
            NSApplication.shared.activate()
            openWindow(id: WindowID.planner)
        }
        .keyboardShortcut("o")

        Divider()

        Button("Quit Island Planner") {
            NSApplication.shared.terminate(nil)
        }
        .keyboardShortcut("q")
    }
}
