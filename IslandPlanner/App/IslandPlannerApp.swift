import SwiftData
import SwiftUI

enum WindowID {
    static let planner = "planner"
}

@main
struct IslandPlannerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var appState = AppState()

    var body: some Scene {
        // Declared first so the menu bar item, not the window, is the app's primary scene.
        MenuBarExtra("Island Planner", systemImage: "capsule.tophalf.filled") {
            MenuBarMenu()
                .environment(appState)
        }

        Window("Island Planner", id: WindowID.planner) {
            PlannerRootView()
                .environment(appState)
                .environment(\.calendar, appState.calendar)
        }
        .modelContainer(appDelegate.modelContainer)
        .defaultSize(width: 960, height: 640)
    }
}
