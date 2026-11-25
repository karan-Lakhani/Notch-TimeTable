import AppKit
import SwiftData
import os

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

    private let logger = Logger(subsystem: "com.islandplanner", category: "app")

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
