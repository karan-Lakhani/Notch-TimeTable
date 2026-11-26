import AppKit
import SwiftData
import os

/// Deletes with Cmd-Z support (CLAUDE.md §1). Views delete through this, never through
/// `ModelContext.delete`.
///
/// SwiftData's own undo restores nothing once the context has saved, and can drop
/// unrelated relationships, so `ModelContext.undoManager` must stay nil. Instead the
/// object is snapshotted here and rebuilt on undo, relinking related objects by `id`.
/// The rebuilt object is a new instance with the same `id`, so views must not hold on
/// to a deleted reference.
///
/// A failed delete throws. A failed undo or redo has no caller to throw to, so it goes to
/// `onUndoFailure`, which by default shows the user an alert.
@MainActor
enum DeletionService {
    typealias UndoFailureHandler = @MainActor (UndoFailure) -> Void

    static func delete(
        _ category: Category,
        in context: ModelContext,
        undoManager: UndoManager?,
        onUndoFailure: @escaping UndoFailureHandler = DeletionService.presentUndoFailure
    ) throws {
        try perform(
            category, as: CategorySnapshot.self, in: context,
            undoManager: undoManager, onUndoFailure: onUndoFailure
        )
    }

    /// Also deletes the project's milestones. Its tasks stay, unassigned.
    static func delete(
        _ project: Project,
        in context: ModelContext,
        undoManager: UndoManager?,
        onUndoFailure: @escaping UndoFailureHandler = DeletionService.presentUndoFailure
    ) throws {
        try perform(
            project, as: ProjectSnapshot.self, in: context,
            undoManager: undoManager, onUndoFailure: onUndoFailure
        )
    }

    static func delete(
        _ milestone: Milestone,
        in context: ModelContext,
        undoManager: UndoManager?,
        onUndoFailure: @escaping UndoFailureHandler = DeletionService.presentUndoFailure
    ) throws {
        try perform(
            milestone, as: MilestoneSnapshot.self, in: context,
            undoManager: undoManager, onUndoFailure: onUndoFailure
        )
    }

    static func delete(
        _ task: TaskItem,
        in context: ModelContext,
        undoManager: UndoManager?,
        onUndoFailure: @escaping UndoFailureHandler = DeletionService.presentUndoFailure
    ) throws {
        try perform(
            task, as: TaskSnapshot.self, in: context,
            undoManager: undoManager, onUndoFailure: onUndoFailure
        )
    }

    static func delete(
        _ goal: Goal,
        in context: ModelContext,
        undoManager: UndoManager?,
        onUndoFailure: @escaping UndoFailureHandler = DeletionService.presentUndoFailure
    ) throws {
        try perform(
            goal, as: GoalSnapshot.self, in: context,
            undoManager: undoManager, onUndoFailure: onUndoFailure
        )
    }

    /// Also deletes the routine's upcoming blocks that are open and unchanged. Its other
    /// blocks stay as ordinary tasks. `now` is for tests.
    static func delete(
        _ routine: RoutineBlock,
        in context: ModelContext,
        undoManager: UndoManager?,
        now: Date? = nil,
        onUndoFailure: @escaping UndoFailureHandler = DeletionService.presentUndoFailure
    ) throws {
        try perform(
            routine, as: RoutineSnapshot.self, in: context,
            undoManager: undoManager, onUndoFailure: onUndoFailure,
            clock: { now ?? .now }
        )
    }

    static func presentUndoFailure(_ failure: UndoFailure) {
        // Deferred so the alert's modal run loop starts after the undo manager has finished.
        Task { @MainActor in
            _ = NSApplication.shared.presentError(failure)
        }
    }

    /// Saves pending edits, then applies and saves `changes`. A failure rolls back only
    /// `changes`.
    @discardableResult
    static func transaction<Result>(
        in context: ModelContext,
        _ changes: () throws -> Result
    ) throws -> Result {
        try context.save()
        do {
            let result = try changes()
            try context.save()
            return result
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Adds one step to `undoManager`. Not private so tests can make a step fail.
    static func register(
        _ actionName: String,
        on undoManager: UndoManager?,
        in context: ModelContext,
        onFailure: @escaping UndoFailureHandler,
        action: @escaping @MainActor (ModelContext, UndoManager) throws -> Void
    ) {
        guard let undoManager else { return }
        // An explicit group works whether or not the manager also groups by event.
        undoManager.beginUndoGrouping()
        undoManager.registerUndo(withTarget: context) { [weak undoManager] context in
            // Undo and redo are driven by the UI, on the main thread.
            nonisolated(unsafe) let context = context
            MainActor.assumeIsolated {
                guard let undoManager else { return }
                let isRedo = undoManager.isRedoing
                do {
                    try action(context, undoManager)
                } catch {
                    logger.error("\(actionName) \(isRedo ? "redo" : "undo") failed: \(error)")
                    onFailure(
                        UndoFailure(actionName: actionName, isRedo: isRedo, underlying: error)
                    )
                }
            }
        }
        undoManager.setActionName(actionName)
        undoManager.endUndoGrouping()
    }

    private static let logger = Logger(subsystem: "com.islandplanner", category: "deletion")

    private static func perform<Snapshot: ModelSnapshot>(
        _ model: Snapshot.Model,
        as _: Snapshot.Type,
        in context: ModelContext,
        undoManager: UndoManager?,
        onUndoFailure: @escaping UndoFailureHandler,
        clock: @escaping @MainActor () -> Date = { .now }
    ) throws {
        let snapshot = try transaction(in: context) {
            try Snapshot.delete(model, from: context, at: clock())
        }

        register(
            Snapshot.actionName, on: undoManager, in: context, onFailure: onUndoFailure
        ) { context, undoManager in
            try transaction(in: context) {
                try snapshot.restore(into: context)
            }

            register(
                Snapshot.actionName, on: undoManager, in: context, onFailure: onUndoFailure
            ) { context, undoManager in
                // Redo takes a fresh snapshot, keeping any edits made since the undo.
                guard let restored = try context.model(Snapshot.Model.self, id: snapshot.id) else {
                    return
                }
                try perform(
                    restored, as: Snapshot.self, in: context,
                    undoManager: undoManager, onUndoFailure: onUndoFailure, clock: clock
                )
            }
        }
    }
}
