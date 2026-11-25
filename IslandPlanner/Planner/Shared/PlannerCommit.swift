import AppKit
import SwiftData
import os

/// Runs the Planner's writes and tells the user when one fails.
@MainActor
enum PlannerCommit {
    private static let logger = Logger(subsystem: "com.islandplanner", category: "planner")

    /// Applies `changes` and saves, rolling both back on failure.
    @discardableResult
    static func save(_ context: ModelContext, applying changes: () throws -> Void) -> Bool {
        attempt {
            do {
                try changes()
                try context.save()
            } catch {
                context.rollback()
                throw error
            }
        }
    }

    /// Presents any error app-modally, so it also shows above an open sheet.
    @discardableResult
    static func attempt(_ work: () throws -> Void) -> Bool {
        do {
            try work()
            return true
        } catch {
            logger.error("Planner write failed: \(error)")
            NSApplication.shared.presentError(error)
            return false
        }
    }
}
