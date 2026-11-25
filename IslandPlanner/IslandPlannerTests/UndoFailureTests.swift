import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

private struct Boom: LocalizedError {
    var errorDescription: String? { "The disk is full." }
}

/// Collects what would have been shown to the user.
private final class Reported {
    var failures: [UndoFailure] = []
}

@MainActor
@Suite("Undo failures")
struct UndoFailureTests {
    private func manualUndoManager() -> UndoManager {
        let undoManager = UndoManager()
        undoManager.groupsByEvent = false
        return undoManager
    }

    @Test func aFailedUndoReachesTheHandler() throws {
        let container = try makeEmptyContainer()
        let undoManager = manualUndoManager()
        let reported = Reported()

        DeletionService.register(
            "Delete Task", on: undoManager, in: container.mainContext,
            onFailure: { reported.failures.append($0) }
        ) { _, _ in throw Boom() }
        #expect(reported.failures.isEmpty)
        undoManager.undo()

        #expect(reported.failures.count == 1)
        let failure = try #require(reported.failures.first)
        #expect(failure.actionName == "Delete Task")
        #expect(!failure.isRedo)
        #expect(failure.underlying is Boom)
        #expect(failure.localizedDescription == "Couldn’t undo “Delete Task”.")
        #expect((failure as NSError).localizedRecoverySuggestion == "The disk is full.")
    }

    @Test func aFailedRedoIsReportedAsARedo() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        let undoManager = manualUndoManager()
        let reported = Reported()
        let handler: DeletionService.UndoFailureHandler = { reported.failures.append($0) }

        DeletionService.register(
            "Delete Goal", on: undoManager, in: context, onFailure: handler
        ) { context, undoManager in
            DeletionService.register(
                "Delete Goal", on: undoManager, in: context, onFailure: handler
            ) { _, _ in throw Boom() }
        }
        undoManager.undo()
        #expect(reported.failures.isEmpty)
        undoManager.redo()

        #expect(reported.failures.map(\.isRedo) == [true])
        #expect(reported.failures.first?.errorDescription == "Couldn’t redo “Delete Goal”.")
    }

    @Test func aFailedChangeLeavesNothingHalfDone() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        context.insert(TaskItem(title: "pending edit"))

        #expect(throws: Boom.self) {
            try DeletionService.transaction(in: context) {
                context.insert(TaskItem(title: "half restored"))
                throw Boom()
            }
        }

        #expect(!context.hasChanges)
        let (reader, tasks) = try fetchSaved(TaskItem.self, from: container)
        #expect(tasks.map(\.title) == ["pending edit"])
        #expect(try context.fetch(FetchDescriptor<TaskItem>()).map(\.title) == ["pending edit"])
        withExtendedLifetime(reader) {}
    }
}
