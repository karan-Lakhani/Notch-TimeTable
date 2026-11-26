import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

private let everyDay = Array(1...7)

@MainActor
@Suite("Week generation")
struct WeekGenerationTests {
    private let engine = ScheduleEngine(calendar: testCalendar())
    private let now = RoutineTestStore.now

    private func days(_ blocks: [PlannedBlock]) -> [Int] {
        blocks.map { $0.key.day % 100 }
    }

    private func routine(_ weekdays: [Int], _ start: Int, _ end: Int) -> RoutineBlock {
        RoutineBlock(title: "Gym", weekdays: weekdays, startMinutes: start, endMinutes: end)
    }

    @Test func onlyOccurrencesThatHaveNotEndedAreWanted() {
        let morning = routine(everyDay, 540, 600)
        func wanted(at now: Date) -> [Int] {
            days(engine.generateWeek(from: [morning], containing: now, now: now))
        }
        #expect(wanted(at: localTime(26, 8)) == [26, 27, 28, 29])
        #expect(wanted(at: localTime(26, 9, 30)) == [26, 27, 28, 29])
        #expect(wanted(at: localTime(26, 10)) == [27, 28, 29])
    }

    @Test func aBlockCarriesTheRoutinesTimesAndTrimmedTitle() throws {
        let gym = RoutineBlock(title: " Gym \n", weekdays: [6], startMinutes: 420, endMinutes: 495)
        let block = try #require(engine.generateWeek(from: [gym], containing: now, now: now).first)
        #expect(block.title == "Gym")
        #expect(block.key == OccurrenceKey(routineID: gym.id, day: 20261127))
        #expect(block.start == localTime(27, 7))
        #expect(block.end == localTime(27, 8, 15))
    }

    @Test func materialisedOccurrencesAreSkipped() {
        let gym = routine(everyDay, 540, 600)
        let first = engine.generateWeek(from: [gym], containing: now, now: now)
        let again = engine.generateWeek(
            from: [gym], containing: now, now: now, skipping: Set(first.map(\.key))
        )
        #expect(!first.isEmpty)
        #expect(again.isEmpty)
    }

    @Test func anEndBeforeTheStartIsTheNextDay() throws {
        let night = routine([6], 1380, 60)
        let block = try #require(engine.generateWeek(from: [night], containing: now, now: now).first)
        #expect(block.start == localTime(27, 23))
        #expect(block.end == localTime(28, 1))

        let toMidnight = routine([6], 1380, 1440)
        let other = try #require(
            engine.generateWeek(from: [toMidnight], containing: now, now: now).first
        )
        #expect(other.end == localTime(28))
    }

    @Test func unusableRoutinesMakeNothing() {
        let inactive = routine(everyDay, 540, 600)
        inactive.isActive = false
        let routines = [
            inactive, routine([], 540, 600), routine(everyDay, 540, 540),
            routine(everyDay, -60, 600), routine(everyDay, 1440, 60), routine(everyDay, 540, 1500),
        ]
        #expect(engine.generateWeek(from: routines, containing: now, now: now).isEmpty)
    }

    @Test func dayKeysRoundTripWhateverTheSystemCalendar() {
        var buddhist = Calendar(identifier: .buddhist)
        buddhist.timeZone = TimeZone(identifier: "Etc/GMT-8")!
        let engine = ScheduleEngine(calendar: buddhist)
        #expect(engine.dayKey(for: now) == 20261126)
        #expect(engine.day(forKey: 20261126) == localTime(26))
    }
}

@MainActor
@Suite("Routine refresh")
struct RoutineRefreshTests {
    @Test func fillsThisWeekAndNextWithoutCreatingOverdueBlocks() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let gym = try store.routine("Gym", on: [2, 6], from: 7, to: 8, category: category)

        #expect(try store.refresh() == RoutineRefresh(added: 3))
        #expect(
            try store.blocks()
                == ["Gym 27.11 07:00-08:00", "Gym 30.11 07:00-08:00", "Gym 4.12 07:00-08:00"]
        )
        let tasks = try store.tasks()
        #expect(tasks.allSatisfy { $0.sourceRoutine?.id == gym.id && $0.category?.name == "Health" })
        #expect(store.engine.buckets(for: tasks, now: RoutineTestStore.now).overdue.isEmpty)
    }

    @Test func runningAgainChangesNothing() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: everyDay, from: 18, to: 19)
        try store.refresh()
        let first = try store.savedState()

        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.savedState() == first)
    }

    @Test func aRelaunchDoesNotDuplicate() throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "routines-\(UUID().uuidString)", directoryHint: .isDirectory)
        let url = folder.appending(path: "test.store", directoryHint: .notDirectory)
        defer { try? FileManager.default.removeItem(at: folder) }

        let before: [String]
        do {
            let store = try RoutineTestStore(container: DataStore.makeContainer(storeURL: url))
            try store.routine("Gym", on: everyDay, from: 18, to: 19)
            try store.refresh()
            try store.delete(#require(try store.task(on: 28)))
            before = try store.savedState()
        }
        let reopened = try RoutineTestStore(container: DataStore.makeContainer(storeURL: url))

        #expect(try reopened.refresh() == RoutineRefresh())
        #expect(try reopened.savedState() == before)
    }

    @Test func blocksTheUserChangedAreNeverCreatedAgain() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: everyDay, from: 18, to: 19)
        try store.refresh()
        let count = try store.tasks().count

        try #require(try store.task(on: 26)).scheduledStart = localTime(26, 17)
        try #require(try store.task(on: 27)).scheduledEnd = localTime(27, 20)
        try #require(try store.task(on: 28)).title = "Swim"
        try #require(try store.task(on: 29)).setDone(true, at: RoutineTestStore.now)
        try store.delete(#require(try store.task(on: 30)))
        let moved = try #require(try store.task(on: 1, month: 12))
        moved.scheduledStart = localTime(15, 18, month: 12)
        moved.scheduledEnd = localTime(15, 19, month: 12)
        try #require(try store.task(on: 2, month: 12)).scheduledStart = nil
        try store.context.save()
        let edited = try store.blocks()

        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.blocks() == edited)
        #expect(try store.tasks().count == count - 1)
        #expect(try store.task(on: 30) == nil)
    }

    @Test func changingTheWeekStartDoesNotDuplicate() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: everyDay, from: 18, to: 19)
        try store.refresh()
        let monday = try store.blocks()
        try store.delete(#require(try store.task(on: 6, month: 12)))

        let sunday = ScheduleEngine(calendar: testCalendar(firstWeekday: 1))
        #expect(try store.refresh(engine: sunday) == RoutineRefresh())
        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.blocks() == Array(monday.dropLast()))
    }

    @Test func aTimeZoneChangeMovesUntouchedBlocksWithoutDuplicating() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: [6, 7], from: 18, to: 19)
        try store.refresh()
        let changed = try #require(try store.task(on: 28))
        changed.title = "Swim"
        try store.context.save()
        let swimStart = changed.scheduledStart
        let london = ScheduleEngine(calendar: testCalendar("Europe/London"))

        #expect(try store.refresh(engine: london) == RoutineRefresh(updated: 3))
        // 18:00 in London is 02:00 the next day in the test zone.
        #expect(
            try store.blocks() == [
                "Gym 28.11 02:00-03:00", "Swim 28.11 18:00-19:00",
                "Gym 5.12 02:00-03:00", "Gym 6.12 02:00-03:00",
            ]
        )
        #expect(changed.scheduledStart == swimStart)
        #expect(try store.refresh(engine: london) == RoutineRefresh())

        #expect(try store.refresh() == RoutineRefresh(updated: 3))
        #expect(try store.tasks().count == 4)
    }

    @Test func overlappingWeeksAddOnlyWhatIsNew() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: [2, 6], from: 7, to: 8)
        try store.refresh()

        // The following Monday morning, last week's "next week" is now this week.
        let monday = localTime(30, 6)
        #expect(try store.refresh(at: monday) == RoutineRefresh(added: 2))
        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.refresh(at: monday) == RoutineRefresh())
        #expect(
            try store.blocks() == [
                "Gym 27.11 07:00-08:00", "Gym 30.11 07:00-08:00", "Gym 4.12 07:00-08:00",
                "Gym 7.12 07:00-08:00", "Gym 11.12 07:00-08:00",
            ]
        )
    }

    @Test func daysMissedWhileTheAppWasShutStayEmpty() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: everyDay, from: 7, to: 8)

        try store.refresh(at: localTime(29, 12))

        #expect(try store.blocks().first == "Gym 30.11 07:00-08:00")
    }

    @Test func blocksThatLostTheirRecordsAreNotDuplicated() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: everyDay, from: 18, to: 19)
        try store.refresh()
        let before = try store.blocks()
        // As an older build opening the store would leave it.
        try store.context.delete(model: RoutineOccurrence.self)
        try store.context.save()

        #expect(try store.refresh() == RoutineRefresh())
        #expect(try store.blocks() == before)
    }
}
