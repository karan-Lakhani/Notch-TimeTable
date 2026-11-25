import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    /// The app lives in the menu bar, so closing the planner must not quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }
}
