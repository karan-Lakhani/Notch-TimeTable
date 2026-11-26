import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

private let engine = ScheduleEngine(calendar: testCalendar())
/// Tuesday's and Wednesday's blocks, seen on Thursday.
private let missedStarts: [Date?] = [localTime(24, 18), localTime(25, 18)]

/// The names of the lists `task` is in at `now`.
@MainActor
private func lists(_ task: TaskItem, at now: Date = RoutineTestStore.now) -> [String] {
    let buckets = engine.buckets(for: [task], now: now)
    return [
        ("overdue", buckets.overdue), ("today", buckets.today), ("other", buckets.otherOpen),
        ("missed", buckets.missed), ("done", buckets.done),
    ]
    .filter { !$0.1.isEmpty }
    .map(\.0)
}

@MainActor
@Suite("Missed routine blocks")
struct MissedBlockTests {
    /// A daily 18:00 block generated on Tuesday morning and looked at on Thursday.
    private func makeStore() throws -> (RoutineTestStore, TaskItem) {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: Array(1...7), from: 18, to: 19)
        try store.refresh(at: localTime(24, 8))
        return (store, try #require(try store.task(on: 24)))
    }

    private func missed(_ store: RoutineTestStore, at now: Date = RoutineTestStore.now) throws -> [Date?] {
        engine.buckets(for: try store.tasks(), now: now).missed.map(\.scheduledStart)
    }

    @Test func anEarlierDaysBlockIsInNoOpenList() throws {
        let (store, task) = try makeStore()

        #expect(lists(task) == ["missed"])
        #expect(engine.isMissed(task, at: RoutineTestStore.now))
        let buckets = engine.buckets(for: try store.tasks(), now: RoutineTestStore.now)
        #expect(buckets.overdue.isEmpty)
        #expect(buckets.missed.map(\.scheduledStart) == missedStarts)
        #expect(buckets.today.map(\.scheduledStart) == [localTime(26, 18)])
        #expect(buckets.otherOpen.allSatisfy { $0.scheduledStart! > localTime(27) })
        #expect(
            buckets.overdue.count + buckets.today.count + buckets.otherOpen.count
                + buckets.missed.count + buckets.done.count == (try store.tasks().count)
        )
    }

    @Test func onItsOwnDayABlockBehavesAsBefore() throws {
        let (store, task) = try makeStore()
        defer { withExtendedLifetime(store) {} }

        #expect(lists(task, at: localTime(24, 12)) == ["today"])
        #expect(lists(task, at: localTime(24, 23, 59)) == ["today"])
        #expect(lists(task, at: localTime(25)) == ["missed"])
        #expect(!engine.isMissed(task, at: localTime(24, 23, 59)))
        #expect(lists(task, at: localTime(23)) == ["other"])
    }

    @Test func aBlockCrossingMidnightIsMissedTheDayAfterItEnds() throws {
        let store = try RoutineTestStore()
        try store.routine("Night", on: [4], from: 23, to: 1)
        try store.refresh(at: localTime(25, 8))
        let night = try #require(try store.task(on: 25))

        #expect(lists(night, at: localTime(26, 0, 30)) == ["today"])
        #expect(lists(night, at: localTime(26, 12)) == ["today"])
        #expect(lists(night, at: localTime(27)) == ["missed"])
    }

    @Test func itStaysOnItsDayInTheWeek() throws {
        let (store, task) = try makeStore()

        let week = engine.week(of: try store.tasks(), containing: RoutineTestStore.now)
        let tuesday = try #require(week.first { $0.date == localTime(24) })

        #expect(tuesday.tasks.map(\.id) == [task.id])
        #expect(engine.gridBlocks(for: try store.tasks(), on: localTime(24)).map(\.id) == [task.id])
    }

    @Test func tickingItOffLateCountsAsDone() throws {
        let (store, task) = try makeStore()
        let before = engine.todayProgress(for: try store.tasks(), at: RoutineTestStore.now)

        task.setDone(true, at: RoutineTestStore.now)

        #expect(lists(task) == ["done"])
        #expect(!engine.isMissed(task, at: RoutineTestStore.now))
        let after = engine.todayProgress(for: try store.tasks(), at: RoutineTestStore.now)
        #expect(after == ProgressSummary(completed: before.completed + 1, total: before.total + 1))

        task.setDone(false)
        #expect(lists(task) == ["missed"])
    }

    @Test func missedBlocksDoNotCountTowardToday() throws {
        let (store, _) = try makeStore()
        let progress = engine.todayProgress(for: try store.tasks(), at: RoutineTestStore.now)
        #expect(progress == ProgressSummary(completed: 0, total: 1))
    }

    @Test func aDeadlineGivenByTheUserStillApplies() throws {
        let (store, task) = try makeStore()
        defer { withExtendedLifetime(store) {} }

        task.deadline = localTime(25)
        #expect(lists(task) == ["overdue"])
        task.deadline = localTime(26, 20)
        #expect(lists(task) == ["today"])
        task.deadline = localTime(30)
        #expect(lists(task) == ["other"])
        #expect(!engine.isMissed(task, at: RoutineTestStore.now))
    }

    @Test func movingItToALaterDayMakesItOpenAgain() throws {
        let (store, task) = try makeStore()
        defer { withExtendedLifetime(store) {} }
        task.scheduledStart = localTime(28, 9)
        task.scheduledEnd = localTime(28, 10)
        #expect(lists(task) == ["other"])
    }

    @Test func ordinaryTasksAndCopiesStillBecomeOverdue() throws {
        let (store, task) = try makeStore()
        let ordinary = TaskItem(
            title: "Essay", scheduledStart: localTime(24, 9), scheduledEnd: localTime(24, 10)
        )
        store.context.insert(ordinary)
        try store.context.save()
        WeekActions(context: store.context, engine: engine, undoManager: nil)
            .duplicate(taskID: task.id)
        let copy = try #require(try store.tasks().first {
            $0.id != task.id && $0.scheduledStart == task.scheduledStart
        })

        #expect(lists(ordinary) == ["overdue"])
        #expect(!copy.isRoutineBlock)
        #expect(lists(copy) == ["overdue"])
        try store.refresh()
        #expect(lists(copy) == ["overdue"])
    }

    @Test func deletingTheRoutineDoesNotBringThemBack() throws {
        let (store, _) = try makeStore()
        let original = try store.savedState()
        let routine = try #require(try store.context.fetch(FetchDescriptor<RoutineBlock>()).first)

        try store.delete(routine)
        #expect(try store.tasks().allSatisfy { $0.sourceRoutine == nil && $0.isRoutineBlock })
        #expect(try missed(store) == missedStarts)
        try store.refresh()
        #expect(try missed(store) == missedStarts)

        store.undoManager.undo()
        #expect(try store.savedState() == original)
        #expect(try missed(store) == missedStarts)
        store.undoManager.redo()
        #expect(try missed(store) == missedStarts)
    }

    @Test func deletingAndUndoingABlockKeepsItMissed() throws {
        let (store, task) = try makeStore()
        let routine = try #require(try store.context.fetch(FetchDescriptor<RoutineBlock>()).first)
        try store.delete(routine)

        try store.delete(task)
        store.undoManager.undo()

        #expect(try missed(store) == missedStarts)
    }

    /// Blocks made before the mark existed have it filled in while their origin is known.
    @Test(arguments: [false, true])
    func olderBlocksAreMarkedByARefresh(routineAlreadyGone: Bool) throws {
        let (store, _) = try makeStore()
        for task in try store.tasks() {
            task.wasGeneratedByRoutine = false
        }
        let routine = try #require(try store.context.fetch(FetchDescriptor<RoutineBlock>()).first)
        if routineAlreadyGone {
            // As the earlier build left things: unlinked, but still recorded.
            store.context.delete(routine)
        }
        try store.context.save()

        try store.refresh()

        #expect(try store.tasks().filter { $0.scheduledStart! < localTime(26) }.count == 2)
        #expect(try missed(store) == missedStarts)
        #expect(try store.tasks().allSatisfy(\.wasGeneratedByRoutine))
        #expect(try store.refresh() == RoutineRefresh())
    }

    /// Deleting the routine before any refresh has filled the mark in.
    @Test func deletingTheRoutineMarksOlderBlocksFirst() throws {
        let (store, _) = try makeStore()
        for task in try store.tasks() {
            task.wasGeneratedByRoutine = false
        }
        try store.context.save()

        try store.delete(#require(try store.context.fetch(FetchDescriptor<RoutineBlock>()).first))

        #expect(try missed(store) == missedStarts)
    }

    @Test func nextChangeCoversTheMomentABlockBecomesMissed() throws {
        let (store, task) = try makeStore()
        defer { withExtendedLifetime(store) {} }
        #expect(engine.nextChange(in: [task], after: localTime(24, 20)) == localTime(25))
    }
}
