import Foundation
import Observation
import SwiftData
import os

/// State the Island's views share, and the one write they make.
@MainActor
@Observable
final class IslandModel {
    var openContent = IslandOpenContent.summary
    var tab = IslandTab.today
    /// Shown in the Island until dismissed or a later save succeeds.
    var errorMessage: String?
    private(set) var refreshCount = 0

    @ObservationIgnored var onShowPanel: () -> Void = {}
    @ObservationIgnored var onOpenPlanner: () -> Void = {}

    @ObservationIgnored private let modelContext: ModelContext
    @ObservationIgnored private let logger = Logger(subsystem: "com.islandplanner", category: "island")

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// The real time. Reading it in a view body also redraws that view on `refresh()`.
    var currentDate: Date {
        _ = refreshCount
        return .now
    }

    func refresh() {
        refreshCount += 1
    }

    /// Completes or reopens a task and saves at once, so the Planner updates immediately.
    func toggleDone(_ task: TaskItem) {
        // A routine refresh can delete the block between the last redraw and the click.
        guard task.isLive else { return }
        let wasDone = task.isDone
        let completedAt = task.completedAt
        task.setDone(!wasDone)
        do {
            try modelContext.save()
            errorMessage = nil
        } catch {
            // Undo just this change; a rollback would also drop anything else pending.
            task.setDone(wasDone, at: completedAt ?? .now)
            logger.error("Saving from the Island failed: \(error)")
            errorMessage = "Couldn’t save: \(error.localizedDescription)"
        }
    }
}
