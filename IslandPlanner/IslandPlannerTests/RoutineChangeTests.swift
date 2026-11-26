import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

private enum HandChange: CaseIterable, Sendable {
    case title, start, end, newCategory, noCategory, deadline, project, goal
}

@MainActor
@Suite("Routine changes")
struct RoutineChangeTests {
    /// Gym every day 18:00-19:00, refreshed on Tuesday morning, looked at on Thursday noon:
    /// two past blocks (one done), then one renamed and one completed among the upcoming.
    private func makeStore() throws -> (RoutineTestStore, RoutineBlock) {
        let store = try RoutineTestStore()
        let routine = try store.routine("Gym", on: Array(1...7), from: 18, to: 19)
        try store.refresh(at: localTime(24, 8))
        try #require(try store.task(on: 24)).setDone(true, at: localTime(24, 19))
        try #require(try store.task(on: 28)).title = "Swim"
        try #require(try store.task(on: 29)).setDone(true, at: RoutineTestStore.now)
        try store.context.save()
        try store.refresh()
        return (store, routine)
    }

    private let untouchable = [
        "Gym 24.11 18:00-19:00", "Gym 25.11 18:00-19:00", "Swim 28.11 18:00-19:00",
        "Gym 29.11 18:00-19:00",
    ]

    private func kept(_ store: RoutineTestStore) throws -> [String] {
        try store.blocks().filter { untouchable.contains($0) }
    }

    @Test func editsReachOnlyUpcomingUntouchedBlocks() throws {
        let (store, routine) = try makeStore()
        let category = try store.category("Health")
        routine.title = "Run"
        routine.startMinutes = 20 * 60
        routine.endMinutes = 21 * 60
        routine.category = category
        let total = try store.tasks().count

        let result = try store.refresh()

        #expect(result == RoutineRefresh(updated: total - untouchable.count))
        #expect(try kept(store) == untouchable)
        #expect(try store.blocks().contains("Run 26.11 20:00-21:00"))
        #expect(try store.task(on: 27)?.category?.name == "Health")
        #expect(try store.task(on: 28)?.category == nil)
        #expect(try store.refresh() == RoutineRefresh())
    }

    @Test func weekdaysAddAndRemoveBlocks() throws {
        let (store, routine) = try makeStore()
        let before = try store.blocks()

        routine.weekdays = [6]
        try store.refresh()
        #expect(
            try store.blocks().filter { !untouchable.contains($0) }
                == ["Gym 27.11 18:00-19:00", "Gym 4.12 18:00-19:00"]
        )
        #expect(try kept(store) == untouchable)

        routine.weekdays = Array(1...7)
        try store.refresh()
        #expect(try store.blocks() == before)
    }

    @Test func deactivatingRemovesAndReactivatingRestores() throws {
        let (store, routine) = try makeStore()
        try store.delete(#require(try store.task(on: 27)))
        let before = try store.blocks()

        routine.isActive = false
        try store.refresh()
        #expect(try store.blocks() == untouchable)

        routine.isActive = true
        try store.refresh()
        #expect(try store.blocks() == before)
        #expect(try store.task(on: 27) == nil)
    }

    @Test func aNewTimeAlreadyPastRemovesTheBlockRatherThanMakingItOverdue() throws {
        let (store, routine) = try makeStore()
        routine.startMinutes = 7 * 60
        routine.endMinutes = 8 * 60
        try store.refresh()

        #expect(try store.task(on: 26) == nil)
        // Wednesday's unfinished block is missed, not overdue.
        let buckets = store.engine.buckets(for: try store.tasks(), now: RoutineTestStore.now)
        #expect(buckets.overdue.isEmpty)
        #expect(buckets.missed.map(\.scheduledStart) == [localTime(25, 18)])

        routine.startMinutes = 18 * 60
        routine.endMinutes = 19 * 60
        try store.refresh()
        #expect(try store.task(on: 26)?.scheduledStart == localTime(26, 18))
    }

    @Test func aRunningBlockStillFollowsItsRoutine() throws {
        let (store, routine) = try makeStore()
        routine.endMinutes = 20 * 60

        try store.refresh(at: localTime(26, 18, 30))

        #expect(try store.task(on: 26)?.scheduledEnd == localTime(26, 20))
    }

    @Test(arguments: HandChange.allCases)
    private func anyHandChangeTakesABlockOutOfTheRoutinesHands(change: HandChange) throws {
        let store = try RoutineTestStore()
        let routine = try store.routine(
            "Gym", on: [6], from: 7, to: 8, category: store.category("Health")
        )
        try store.refresh()
        let task = try #require(try store.task(on: 27))
        switch change {
        case .title: task.title = "Swim"
        case .start: task.scheduledStart = localTime(27, 7, 30)
        case .end: task.scheduledEnd = localTime(27, 9)
        case .newCategory: task.category = try store.category("Personal")
        case .noCategory: task.category = nil
        case .deadline: task.deadline = localTime(30)
        case .project:
            let project = Project(name: "Marathon", colorHex: "#FF375F")
            store.context.insert(project)
            task.project = project
        case .goal:
            let goal = Goal(title: "Train", period: .week, periodStart: localTime(23), target: 3)
            store.context.insert(goal)
            goal.linkedTasks = [task]
        }
        try store.context.save()
        let id = task.id

        routine.title = "Run"
        #expect(try store.refresh() == RoutineRefresh(updated: 1))
        routine.isActive = false
        #expect(try store.refresh() == RoutineRefresh(removed: 1))
        #expect(try store.tasks().map(\.id) == [id])
    }

    /// Blocks in "Health" from a daily routine, with the category deleted, refreshed while it
    /// is gone and, if asked, restored.
    private func storeAfterACategoryDelete(
        editWhileGone: (RoutineBlock) -> Void = { _ in },
        undo: Bool = true
    ) throws -> (RoutineTestStore, RoutineBlock, [String]) {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let routine = try store.routine("Gym", on: Array(1...7), from: 18, to: 19, category: category)
        try store.refresh()
        let original = try store.savedState()

        try DeletionService.delete(category, in: store.context, undoManager: store.undoManager)
        try store.refresh()
        editWhileGone(routine)
        try store.refresh()
        if undo { store.undoManager.undo() }
        return (store, routine, original)
    }

    @Test func undoingACategoryDeleteAfterARefreshRestoresEverything() throws {
        let (store, routine, original) = try storeAfterACategoryDelete()
        #expect(try store.savedState() == original)
        #expect(try store.refresh() == RoutineRefresh())
        let count = try store.tasks().count

        routine.startMinutes = 20 * 60
        routine.endMinutes = 21 * 60
        #expect(try store.refresh() == RoutineRefresh(updated: count))
        routine.isActive = false
        #expect(try store.refresh() == RoutineRefresh(removed: count))
    }

    @Test func blocksRenamedWhileTheirCategoryWasGoneAreStillTheRoutines() throws {
        let (store, routine, _) = try storeAfterACategoryDelete(editWhileGone: { $0.title = "Run" })
        #expect(try store.tasks().allSatisfy { $0.title == "Run" && $0.category?.name == "Health" })
        #expect(try store.refresh() == RoutineRefresh())

        routine.isActive = false
        #expect(try store.refresh().removed == 11)
        #expect(try store.tasks().isEmpty)
    }

    @Test func blocksAddedWhileTheCategoryWasGoneGetItBack() throws {
        let (store, _, _) = try storeAfterACategoryDelete(undo: false)
        let later = localTime(30, 6)
        try store.refresh(at: later)

        store.undoManager.undo()
        try store.refresh(at: later)

        #expect(try store.tasks().allSatisfy { $0.category?.name == "Health" })
        #expect(try store.refresh(at: later) == RoutineRefresh())
    }

    @Test func aRoutineGivenANewCategoryAfterADeleteTakesItsBlocksWithIt() throws {
        let (store, routine, _) = try storeAfterACategoryDelete(undo: false)
        routine.category = try store.category("Personal")
        let count = try store.tasks().count

        #expect(try store.refresh() == RoutineRefresh(updated: count))
        store.undoManager.undo()

        #expect(try store.tasks().allSatisfy { $0.category?.name == "Personal" })
        #expect(try store.refresh() == RoutineRefresh())
    }

    /// The routine adopting the category a block was moved to does not hand it back.
    @Test func aBlockMovedToAnotherCategoryStaysTheUsers() throws {
        let store = try RoutineTestStore()
        let health = try store.category("Health")
        let personal = try store.category("Personal")
        let routine = try store.routine("Gym", on: [6], from: 7, to: 8, category: health)
        try store.refresh()
        let changed = try #require(try store.task(on: 27))
        changed.category = personal
        try store.context.save()

        routine.category = personal
        #expect(try store.refresh() == RoutineRefresh(updated: 1))
        routine.isActive = false
        #expect(try store.refresh() == RoutineRefresh(removed: 1))

        #expect(try store.tasks().map(\.id) == [changed.id])
    }

    @Test func deletingACategoryDoesNotCountAsChangingItsBlocks() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let routine = try store.routine("Gym", on: [6], from: 7, to: 8, category: category)
        try store.refresh()

        try DeletionService.delete(category, in: store.context, undoManager: store.undoManager)
        try store.refresh()
        routine.title = "Run"

        #expect(try store.refresh() == RoutineRefresh(updated: 2))
        #expect(try store.tasks().map(\.title) == ["Run", "Run"])
    }

    @Test func deletingARoutineRemovesOnlyUpcomingUntouchedBlocks() throws {
        let (store, routine) = try makeStore()

        try store.delete(routine)

        #expect(try store.blocks() == untouchable)
        #expect(try store.tasks().allSatisfy { $0.sourceRoutine == nil })
        #expect(try store.context.fetchCount(FetchDescriptor<RoutineBlock>()) == 0)
        #expect(store.undoManager.undoActionName == "Delete Routine")
        #expect(try store.refresh() == RoutineRefresh())
    }

    @Test func undoRestoresTheRoutineItsBlocksAndItsRecords() throws {
        let (store, routine) = try makeStore()
        routine.category = try store.category("Health")
        try store.refresh()
        try store.delete(#require(try store.task(on: 30)))
        let original = try store.savedState()

        try store.delete(#require(try store.context.fetch(FetchDescriptor<RoutineBlock>()).first))
        let deleted = try store.savedState()
        store.undoManager.undo()
        #expect(try store.savedState() == original)
        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.savedState() == original)

        store.undoManager.redo()
        #expect(try store.savedState() == deleted)
        store.undoManager.undo()
        #expect(try store.savedState() == original)
        #expect(try store.task(on: 30) == nil)
    }

    @Test func aDeletedGeneratedBlockComesBackWithItsLinks() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        try store.routine("Gym", on: [6], from: 7, to: 8, category: category)
        try store.refresh()
        let task = try #require(try store.task(on: 27))
        let project = Project(name: "Marathon", colorHex: "#FF375F")
        let goal = Goal(title: "Train", period: .week, periodStart: localTime(23), target: 3)
        store.context.insert(project)
        store.context.insert(goal)
        task.project = project
        goal.linkedTasks = [task]
        try store.context.save()
        let original = try store.savedState()

        try store.delete(task)
        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.task(on: 27) == nil)

        store.undoManager.undo()
        #expect(try store.savedState() == original)
        #expect(try store.refresh() == RoutineRefresh())
    }

    @Test func stackedDeletesOfBlocksAndRoutineUnwind() throws {
        let (store, routine) = try makeStore()
        let original = try store.savedState()

        try store.delete(#require(try store.task(on: 30)))
        try store.delete(#require(try store.task(on: 28)))
        try store.delete(routine)
        store.undoManager.undo()
        store.undoManager.undo()
        store.undoManager.undo()

        #expect(try store.savedState() == original)
        #expect(try store.refresh() == RoutineRefresh())
    }

    @Test func deletingTheRoutineThenItsCategoryUnwinds() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let routine = try store.routine("Gym", on: Array(1...7), from: 18, to: 19, category: category)
        try store.refresh()
        try #require(try store.task(on: 28)).title = "Swim"
        try store.context.save()
        let original = try store.savedState()

        try store.delete(routine)
        try DeletionService.delete(category, in: store.context, undoManager: store.undoManager)
        store.undoManager.undo()
        store.undoManager.undo()

        #expect(try store.savedState() == original)
        #expect(try store.refresh() == RoutineRefresh())
    }
}
