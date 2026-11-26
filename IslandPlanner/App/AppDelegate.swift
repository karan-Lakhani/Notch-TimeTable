import AppKit
import SwiftData
import os

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    /// Owned here so it exists before any scene and can be saved on quit.
    let modelContainer: ModelContainer = {
        do {
            return try DataStore.makeContainer(inMemory: DataStore.isRunningUnitTests)
        } catch {
            // Stop rather than carry on without storage; the store file is left untouched.
            fatalError("Could not open the Island Planner store: \(error)")
        }
    }()

    /// Shared by the Planner window and the Island.
    let appState = AppState()

    private var islandController: IslandController?
    private var routineScheduler: RoutineScheduler?
    private let logger = Logger(subsystem: "com.islandplanner", category: "app")

    func applicationDidFinishLaunching(_ notification: Notification) {
        // The test host must not put anything on screen.
        guard !DataStore.isRunningUnitTests else { return }
        let scheduler = RoutineScheduler(context: modelContainer.mainContext, appState: appState)
        scheduler.start()
        routineScheduler = scheduler
        let controller = IslandController(modelContainer: modelContainer, appState: appState)
        controller.start()
        islandController = controller
    }

    /// The app lives in the menu bar, so closing the planner must not quit it.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// Autosave may not have run yet when the user quits straight after an edit.
    func applicationWillTerminate(_ notification: Notification) {
        do {
            try modelContainer.mainContext.save()
        } catch {
            logger.error("Saving on quit failed: \(error)")
        }
    }
}
