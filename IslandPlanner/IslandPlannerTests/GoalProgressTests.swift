import Foundation
import Observation
import SwiftData
import Testing
import os

@testable import IslandPlanner

@MainActor
@Suite("Goal progress from linked tasks")
struct GoalProgressTests {
    @MainActor
    private struct Store {
        let container: ModelContainer
        let undoManager = UndoManager()
        let goal: Goal
        let first = TaskItem(title: "first")
        let second = TaskItem(title: "second")
        var context: ModelContext { container.mainContext }

        init(target: Int = 5, progress: Int = 0) throws {
            container = try makeEmptyContainer()
            undoManager.groupsByEvent = false
            goal = Goal(
                title: "Emails", period: .week, periodStart: localTime(23),
                target: target, progress: progress
            )
            container.mainContext.insert(goal)
            container.mainContext.insert(first)
            container.mainContext.insert(second)
            goal.linkedTasks = [first, second]
            try container.mainContext.save()
        }

        func savedProgress() throws -> Int? {
            let reader = ModelContext(container)
            return try withExtendedLifetime(reader) {
                try reader.fetch(FetchDescriptor<Goal>()).first?.progress
            }
        }
    }

    @Test func finishingAndReopeningALinkedTaskMovesProgressByOne() throws {
        let store = try Store(progress: 2)
        store.first.setDone(true)
        #expect(store.goal.progress == 3)
        store.second.setDone(true)
        #expect(store.goal.progress == 4)
        store.first.setDone(true)
        #expect(store.goal.progress == 4)
        store.first.setDone(false)
        #expect(store.goal.progress == 3)
        try store.context.save()
        #expect(try store.savedProgress() == 3)
    }

    @Test func reopeningReversesExactlyEvenAtTarget() throws {
        let store = try Store(progress: 5)
        store.first.setDone(true)
        store.second.setDone(true)
        #expect(store.goal.progress == 5)
        store.first.setDone(false)
        store.second.setDone(false)
        #expect(store.goal.progress == 5)
        #expect(store.goal.manualProgress == 5)
    }

    @Test func theNumberCanStillBeSetByHand() throws {
        let store = try Store(progress: 1)
        store.first.setDone(true)
        store.goal.setProgress(4)
        #expect(store.goal.progress == 4)
        store.second.setDone(true)
        #expect(store.goal.progress == 5)
        store.second.setDone(false)
        store.first.setDone(false)
        #expect(store.goal.progress == 3)
    }

    @Test func savingTheShownNumberKeepsCompletionsAboveTarget() throws {
        let store = try Store(target: 1, progress: 1)
        store.first.setDone(true)
        store.goal.setTarget(1)
        store.goal.setProgress(1)
        store.first.setDone(false)
        #expect(store.goal.progress == 1)
    }

    @Test func steppingDownFromAboveTargetTakesEffect() throws {
        let store = try Store(target: 5, progress: 5)
        store.first.setDone(true)
        store.goal.setProgress(store.goal.progress - 1)
        #expect(store.goal.progress == 4)
    }

    @Test func settingBelowTheCompletedCountHolds() throws {
        let store = try Store()
        store.first.setDone(true)
        store.second.setDone(true)
        store.goal.setProgress(0)
        #expect(store.goal.progress == 0)
        store.second.setDone(false)
        #expect(store.goal.progress == 0)
        store.second.setDone(true)
        #expect(store.goal.progress == 0)
        store.goal.setProgress(1)
        #expect(store.goal.progress == 1)
    }

    /// A done task is linked, minus is pressed, and the task then leaves the goal.
    @Test(arguments: [false, true])
    func aStepDownDoesNotOutliveTheTaskItCancelled(byDeleting: Bool) throws {
        let store = try Store()
        store.goal.linkedTasks = []
        store.first.setDone(true)
        store.goal.linkedTasks = [store.first]
        try store.context.save()
        store.goal.setProgress(store.goal.progress - 1)
        try store.context.save()

        if byDeleting {
            try DeletionService.delete(store.first, in: store.context, undoManager: store.undoManager)
        } else {
            store.goal.linkedTasks = []
        }
        store.goal.linkedTasks = [store.second]
        store.second.setDone(true)
        try store.context.save()

        #expect(store.goal.progress == 1)
        #expect(try store.savedProgress() == 1)
    }

    @Test func aStepDownDoesNotSwallowLaterCompletions() throws {
        let store = try Store()
        store.first.setDone(true)
        store.goal.setProgress(0)
        store.first.setDone(false)
        store.second.setDone(true)
        #expect(store.goal.progress == 1)
        // The cancelled task stays cancelled.
        store.first.setDone(true)
        #expect(store.goal.progress == 1)
    }

    @Test func aStepDownHoldsWhileEnoughOfItsTasksRemain() throws {
        let store = try Store()
        store.first.setDone(true)
        store.second.setDone(true)
        store.goal.setProgress(1)
        store.goal.linkedTasks = [store.second]
        try store.context.save()
        #expect(store.goal.progress == 0)
        store.goal.linkedTasks = [store.first]
        try store.context.save()
        #expect(store.goal.progress == 0)
    }

    @Test(arguments: [0, 1, 2], ["first", "second"])
    func deletingAndUndoingALinkedTaskReturnsTheSameNumber(shown: Int, title: String) throws {
        let store = try Store(progress: 1)
        store.first.setDone(true)
        store.goal.setProgress(shown)
        store.second.setDone(true)
        try store.context.save()
        let before = store.goal.progress
        let task = title == "first" ? store.first : store.second

        try DeletionService.delete(task, in: store.context, undoManager: store.undoManager)
        let without = store.goal.progress
        store.undoManager.undo()
        #expect(store.goal.progress == before)
        #expect(try store.savedProgress() == before)
        store.undoManager.redo()
        #expect(store.goal.progress == without)
        store.undoManager.undo()
        #expect(store.goal.progress == before)
    }

    @Test func aRestoredGoalKeepsWhatItsStepDownCancels() throws {
        let store = try Store()
        store.first.setDone(true)
        store.goal.setProgress(0)
        try store.context.save()

        try DeletionService.delete(store.goal, in: store.context, undoManager: store.undoManager)
        store.undoManager.undo()
        let goal = try #require(try store.context.fetch(FetchDescriptor<Goal>()).first)
        #expect(goal.progress == 0)
        store.second.setDone(true)
        #expect(goal.progress == 1)
        store.first.setDone(false)
        #expect(goal.progress == 1)
        #expect(try ModelContext(store.container).fetch(FetchDescriptor<Goal>()).count == 1)
    }

    @Test func linkingAndUnlinkingFollowTheTasksState() throws {
        let store = try Store(progress: 1)
        let done = TaskItem(title: "done earlier", completedAt: localTime(24))
        store.context.insert(done)
        store.goal.linkedTasks.append(done)
        try store.context.save()
        #expect(store.goal.progress == 2)

        store.goal.linkedTasks.removeAll { $0.id == done.id }
        try store.context.save()
        #expect(store.goal.progress == 1)

        done.goals = [store.goal]
        try store.context.save()
        #expect(store.goal.progress == 2)
    }

    @Test func deletingAndRestoringACompletedTaskKeepsTheNumberConsistent() throws {
        let store = try Store(progress: 5)
        store.first.setDone(true)
        store.goal.setTarget(5)
        try store.context.save()

        try DeletionService.delete(store.first, in: store.context, undoManager: store.undoManager)
        #expect(store.goal.completedLinkedTasks == 0)
        #expect(store.goal.progress == 5)
        store.undoManager.undo()
        #expect(store.goal.completedLinkedTasks == 1)
        #expect(store.goal.manualProgress == 5)
        #expect(try store.savedProgress() == 5)
    }

    @Test func deletingACompletedTaskTakesItsOneBack() throws {
        let store = try Store(progress: 1)
        store.first.setDone(true)
        try store.context.save()

        try DeletionService.delete(store.first, in: store.context, undoManager: store.undoManager)
        #expect(store.goal.progress == 1)
        #expect(try store.savedProgress() == 1)
        store.undoManager.undo()
        #expect(store.goal.progress == 2)
        store.undoManager.redo()
        #expect(store.goal.progress == 1)
    }

    @Test(arguments: [5, 0])
    func restoringADeletedGoalRestoresTheHandSetPart(shown: Int) throws {
        let store = try Store(target: 5, progress: 5)
        store.first.setDone(true)
        store.second.setDone(true)
        store.goal.setProgress(shown)
        let manual = store.goal.manualProgress
        try store.context.save()

        try DeletionService.delete(store.goal, in: store.context, undoManager: store.undoManager)
        store.first.setDone(true)
        store.undoManager.undo()

        let restored = try #require(try store.context.fetch(FetchDescriptor<Goal>()).first)
        #expect(restored.manualProgress == manual)
        #expect(restored.progress == shown)
    }

    @Test func oneTaskCountsTowardEveryLinkedGoal() throws {
        let store = try Store()
        let other = Goal(title: "Month", period: .month, periodStart: localTime(1), target: 20)
        store.context.insert(other)
        other.linkedTasks = [store.first]
        try store.context.save()

        store.first.setDone(true)

        #expect(store.goal.progress == 1)
        #expect(other.progress == 1)
    }

    @Test func changingTheTargetKeepsLinkedCompletions() throws {
        let store = try Store(target: 5)
        store.first.setDone(true)
        store.second.setDone(true)
        store.goal.setTarget(1)
        #expect(store.goal.progress == 1)
        store.second.setDone(false)
        #expect(store.goal.progress == 1)
        store.goal.setTarget(5)
        #expect(store.goal.progress == 1)
    }

    /// SwiftUI redraws on this: `progress` is computed, so reading it must track the tasks.
    @Test func observersOfProgressHearAboutCompletionAndLinking() throws {
        let store = try Store()
        func changesProgress(_ change: () -> Void) -> Bool {
            let heard = OSAllocatedUnfairLock(initialState: false)
            withObservationTracking {
                _ = store.goal.progress
            } onChange: {
                heard.withLock { $0 = true }
            }
            change()
            return heard.withLock { $0 }
        }
        #expect(changesProgress { store.first.setDone(true) })
        #expect(changesProgress { store.goal.linkedTasks = [store.second] })
        #expect(changesProgress { store.second.setDone(true) })
        #expect(changesProgress { store.goal.setProgress(3) })
        #expect(!changesProgress { store.first.setDone(false) })
    }

    @Test func theProgressSummaryIncludesLinkedTasks() throws {
        let store = try Store(target: 4, progress: 1)
        store.first.setDone(true)
        #expect(ProgressEngine.goalProgress(store.goal) == ProgressSummary(completed: 2, total: 4))
    }
}
