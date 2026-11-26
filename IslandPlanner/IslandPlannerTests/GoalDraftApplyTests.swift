import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

/// A saved goal with one done and one open task linked, and one of each not linked.
@MainActor
private struct GoalStore {
    let container: ModelContainer
    let goal: Goal
    let linkedDone = TaskItem(title: "linked done", completedAt: localTime(24))
    let linkedOpen = TaskItem(title: "linked open")
    let spareDone = TaskItem(title: "spare done", completedAt: localTime(25))
    let spareOpen = TaskItem(title: "spare open")
    var context: ModelContext { container.mainContext }

    init(target: Int = 10, manual: Int = 2) throws {
        container = try makeEmptyContainer()
        goal = Goal(
            title: "Emails", period: .week, periodStart: localTime(23),
            target: target, progress: manual
        )
        let context = container.mainContext
        context.insert(goal)
        for task in [linkedDone, linkedOpen, spareDone, spareOpen] {
            context.insert(task)
        }
        goal.linkedTasks = [linkedDone, linkedOpen]
        try context.save()
    }

    func draft() -> GoalDraft {
        GoalDraft(goal, anchor: localTime(26))
    }

    /// Saves `draft` as the editor sheet does.
    func save(_ draft: GoalDraft) throws {
        let added = try context.models(TaskItem.self, ids: draft.addedTaskIDs)
        draft.apply(to: goal, adding: added)
        try context.save()
    }

    func savedLinks() throws -> [String] {
        let reader = ModelContext(container)
        return try withExtendedLifetime(reader) {
            try reader.fetch(FetchDescriptor<Goal>()).flatMap { $0.linkedTasks.map(\.title) }.sorted()
        }
    }
}

@MainActor
@Suite("Applying a goal draft")
struct GoalDraftApplyTests {
    @Test func theDraftStartsFromTheShownNumberAndLinks() throws {
        let store = try GoalStore()
        let draft = store.draft()

        #expect(draft.progressText == "3")
        #expect(!draft.isProgressEdited)
        #expect(draft.linkedTaskIDs == [store.linkedDone.id, store.linkedOpen.id])
        #expect(draft.addedTaskIDs.isEmpty)
        #expect(draft.removedTaskIDs.isEmpty)
    }

    @Test func tickingBoxesRecordsOnlyTheChanges() throws {
        let store = try GoalStore()
        var draft = store.draft()

        draft[isLinked: store.spareOpen.id] = true
        draft[isLinked: store.linkedOpen.id] = false
        #expect(draft[isLinked: store.spareOpen.id])
        #expect(!draft[isLinked: store.linkedOpen.id])
        #expect(draft.addedTaskIDs == [store.spareOpen.id])
        #expect(draft.removedTaskIDs == [store.linkedOpen.id])

        draft[isLinked: store.spareOpen.id] = false
        draft[isLinked: store.linkedOpen.id] = true
        #expect(draft.addedTaskIDs.isEmpty)
        #expect(draft.removedTaskIDs.isEmpty)
    }

    @Test func savingUnchangedKeepsTheHandSetPartAndLinks() throws {
        let store = try GoalStore(target: 3, manual: 3)
        #expect(store.goal.progress == 3)

        try store.save(store.draft())

        #expect(store.goal.manualProgress == 3)
        #expect(try store.savedLinks() == ["linked done", "linked open"])
    }

    @Test func titleAndTargetAreWrittenWithoutRetypingProgress() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft.title = "  Cold emails \n"
        draft.targetText = " 2 "
        #expect(draft.isValid)

        try store.save(draft)

        #expect(store.goal.title == "Cold emails")
        #expect(store.goal.target == 2)
        #expect(store.goal.progress == 2)
    }

    @Test func aCompletionMadeWhileTheSheetWasOpenIsKept() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft.title = "Renamed"

        store.linkedOpen.setDone(true)
        try store.save(draft)

        #expect(store.goal.progress == 4)
    }

    @Test func aTypedNumberIsWritten() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft.progressText = "7"

        try store.save(draft)

        #expect(store.goal.progress == 7)
        #expect(store.goal.manualProgress == 6)
    }

    @Test func aTypedNumberOverTheTargetIsInvalid() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft.progressText = "11"
        #expect(!draft.isValid)
        draft.progressText = "10"
        #expect(draft.isValid)
    }

    @Test func linkingAndUnlinkingMoveTheNumberByTheDoneTasks() throws {
        let store = try GoalStore()
        var adding = store.draft()
        adding[isLinked: store.spareDone.id] = true
        adding[isLinked: store.spareOpen.id] = true
        try store.save(adding)
        #expect(store.goal.progress == 4)
        #expect(
            try store.savedLinks() == ["linked done", "linked open", "spare done", "spare open"]
        )

        var removing = store.draft()
        removing[isLinked: store.linkedDone.id] = false
        removing[isLinked: store.spareOpen.id] = false
        try store.save(removing)
        #expect(store.goal.progress == 3)
        #expect(try store.savedLinks() == ["linked open", "spare done"])
    }

    /// Done tasks ticked or unticked in the same save do not move a number the user typed.
    /// The field opens showing 3, so every value here is an edit.
    @Test(arguments: [0, 1, 2, 4, 7, 10])
    func aTypedNumberSavesAsTypedWhateverTheLinksDo(typed: Int) throws {
        for unticking in [false, true] {
            let store = try GoalStore()
            var draft = store.draft()
            draft.progressText = String(typed)
            draft[isLinked: store.spareDone.id] = true
            draft[isLinked: store.linkedDone.id] = !unticking

            try store.save(draft)

            #expect(store.goal.progress == typed, "unticking: \(unticking)")
            let reader = ModelContext(store.container)
            let saved = try reader.fetch(FetchDescriptor<Goal>()).map(\.progress)
            #expect(saved == [typed])
            withExtendedLifetime(reader) {}
        }
    }

    @Test func typedThreeWithTwoDoneTasksTickedIsThree() throws {
        let store = try GoalStore(manual: 0)
        store.goal.linkedTasks = []
        try store.context.save()
        var draft = store.draft()
        draft.progressText = "3"
        draft[isLinked: store.linkedDone.id] = true
        draft[isLinked: store.spareDone.id] = true

        try store.save(draft)
        #expect(store.goal.progress == 3)

        // The ticked tasks are among the three.
        store.spareDone.setDone(false)
        #expect(store.goal.progress == 2)
        store.spareDone.setDone(true)
        #expect(store.goal.progress == 3)
    }

    @Test func aNumberTypedBelowTheCompletedCountDoesNotHoldBackLaterWork() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft.progressText = "1"
        draft[isLinked: store.spareDone.id] = true
        draft[isLinked: store.spareOpen.id] = true
        try store.save(draft)
        #expect(store.goal.progress == 1)

        store.spareOpen.setDone(true)
        #expect(store.goal.progress == 2)
    }

    @Test(arguments: [false, true])
    func anUntouchedNumberStillGainsNewlyTickedDoneTasks(retypedTheSameNumber: Bool) throws {
        let store = try GoalStore()
        var draft = store.draft()
        if retypedTheSameNumber {
            draft.progressText = "3"
        }
        draft[isLinked: store.spareDone.id] = true

        try store.save(draft)

        #expect(store.goal.progress == 4)
        #expect(store.goal.manualProgress == 2)
    }

    @Test func aTaskAlreadyLinkedElsewhereIsNotAddedTwice() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft[isLinked: store.spareDone.id] = true
        store.goal.linkedTasks.append(store.spareDone)
        try store.context.save()

        try store.save(draft)

        #expect(store.goal.linkedTasks.count == 3)
        #expect(store.goal.progress == 4)
    }

    @Test func deletedTasksAreSkipped() throws {
        let store = try GoalStore()
        var draft = store.draft()
        draft[isLinked: store.spareDone.id] = true
        draft[isLinked: store.linkedDone.id] = false
        try DeletionService.delete(store.spareDone, in: store.context, undoManager: nil)
        try DeletionService.delete(store.linkedDone, in: store.context, undoManager: nil)

        try store.save(draft)

        #expect(try store.savedLinks() == ["linked open"])
        #expect(store.goal.progress == 2)
    }

    @Test func aNewGoalTakesItsNumberAndLinks() throws {
        let store = try GoalStore()
        var draft = GoalDraft(period: .week, anchor: localTime(26))
        draft.title = "New"
        draft.targetText = "5"
        draft.progressText = "2"
        draft[isLinked: store.spareDone.id] = true
        let goal = Goal(title: "", period: .week, periodStart: localTime(23), target: 1)
        store.context.insert(goal)

        draft.apply(to: goal, adding: [store.spareDone])
        try store.context.save()

        #expect(goal.title == "New")
        #expect(goal.target == 5)
        #expect(goal.progress == 2)
        #expect(goal.linkedTasks.map(\.id) == [store.spareDone.id])
    }
}
