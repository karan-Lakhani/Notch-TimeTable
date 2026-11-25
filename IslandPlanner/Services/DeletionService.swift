import Foundation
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
@MainActor
enum DeletionService {
    static func delete(
        _ category: Category,
        in context: ModelContext,
        undoManager: UndoManager?
    ) throws {
        try perform(category, as: CategorySnapshot.self, in: context, undoManager: undoManager)
    }

    /// Also deletes the project's milestones. Its tasks stay, unassigned.
    static func delete(
        _ project: Project,
        in context: ModelContext,
        undoManager: UndoManager?
    ) throws {
        try perform(project, as: ProjectSnapshot.self, in: context, undoManager: undoManager)
    }

    static func delete(
        _ milestone: Milestone,
        in context: ModelContext,
        undoManager: UndoManager?
    ) throws {
        try perform(milestone, as: MilestoneSnapshot.self, in: context, undoManager: undoManager)
    }

    static func delete(
        _ task: TaskItem,
        in context: ModelContext,
        undoManager: UndoManager?
    ) throws {
        try perform(task, as: TaskSnapshot.self, in: context, undoManager: undoManager)
    }

    static func delete(
        _ goal: Goal,
        in context: ModelContext,
        undoManager: UndoManager?
    ) throws {
        try perform(goal, as: GoalSnapshot.self, in: context, undoManager: undoManager)
    }

    private static let logger = Logger(subsystem: "com.islandplanner", category: "deletion")

    private static func perform<Snapshot: ModelSnapshot>(
        _ model: Snapshot.Model,
        as _: Snapshot.Type,
        in context: ModelContext,
        undoManager: UndoManager?
    ) throws {
        // Save pending edits first, so a failed delete can be rolled back on its own.
        try context.save()
        let snapshot = Snapshot(model)
        context.delete(model)
        try saveOrRollBack(context)

        register(Snapshot.actionName, on: undoManager, in: context) { context, undoManager in
            try snapshot.restore(into: context)
            try saveOrRollBack(context)

            register(Snapshot.actionName, on: undoManager, in: context) { context, undoManager in
                // Redo takes a fresh snapshot, keeping any edits made since the undo.
                guard let restored = try context.model(Snapshot.Model.self, id: snapshot.id) else {
                    return
                }
                try perform(restored, as: Snapshot.self, in: context, undoManager: undoManager)
            }
        }
    }

    private static func register(
        _ actionName: String,
        on undoManager: UndoManager?,
        in context: ModelContext,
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
                do {
                    try action(context, undoManager)
                } catch {
                    logger.error("\(actionName) undo failed: \(error)")
                }
            }
        }
        undoManager.setActionName(actionName)
        undoManager.endUndoGrouping()
    }

    private static func saveOrRollBack(_ context: ModelContext) throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
