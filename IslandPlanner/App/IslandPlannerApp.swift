import SwiftData
import SwiftUI

@main
struct IslandPlannerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // Declared first so the menu bar item, not the window, is the app's primary scene.
        MenuBarExtra {
            MenuBarMenu()
                .environment(appDelegate.appState)
        } label: {
            MenuBarLabel()
                .environment(appDelegate.appState)
        }

        Window("Island Planner", id: WindowID.planner) {
            PlannerRootView()
                .environment(appDelegate.appState)
                .environment(\.calendar, appDelegate.appState.calendar)
        }
        .modelContainer(appDelegate.modelContainer)
        .defaultSize(width: 960, height: 640)
    }
}
