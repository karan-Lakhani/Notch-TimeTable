import Foundation
import Testing

@testable import IslandPlanner

private let calendar = testCalendar()

/// `draft` with both clock times set, as the two time pickers would.
private func draft(from start: (Int, Int), to end: (Int, Int)) -> RoutineDraft {
    var draft = RoutineDraft(calendar: calendar)
    draft.title = "Gym"
    draft.weekdays = [2]
    draft.start = calendar.date(bySettingHour: start.0, minute: start.1, second: 0, of: draft.start)!
    draft.end = calendar.date(bySettingHour: end.0, minute: end.1, second: 0, of: draft.end)!
    return draft
}

@MainActor
@Suite("Routine draft")
struct RoutineDraftTests {
    @Test func aNewDraftIsNineToTenAndNeedsATitleAndADay() {
        var draft = RoutineDraft(calendar: calendar)
        #expect(draft.startMinutes == 540)
        #expect(draft.endMinutes == 600)
        #expect(draft.isActive)
        #expect(draft.categoryID == nil)
        #expect(!draft.isValid)

        draft.title = "Gym"
        #expect(!draft.isValid)
        draft[includes: 2] = true
        #expect(draft.isValid)
        draft.title = " \n "
        #expect(!draft.isValid)
    }

    @Test func weekdayTogglesAddAndRemove() {
        var draft = RoutineDraft(calendar: calendar)
        draft[includes: 6] = true
        draft[includes: 2] = true
        draft[includes: 2] = true
        #expect(draft[includes: 2])
        #expect(!draft[includes: 3])
        #expect(draft.weekdays == [2, 6])

        draft[includes: 2] = false
        draft[includes: 2] = false
        #expect(draft.weekdays == [6])
    }

    @Test func midnightAsAnEndMeansTheEndOfTheSameDay() {
        let evening = draft(from: (22, 0), to: (0, 0))
        #expect(evening.endMinutes == 1440)
        #expect(evening.hasLength)
        #expect(!evening.endsNextDay)
        #expect(evening.isValid)

        let early = draft(from: (0, 0), to: (6, 30))
        #expect(early.startMinutes == 0)
        #expect(early.endMinutes == 390)
        #expect(!early.endsNextDay)
    }

    @Test func anEarlierEndIsTheNextDay() {
        let night = draft(from: (23, 0), to: (1, 15))
        #expect(night.startMinutes == 1380)
        #expect(night.endMinutes == 75)
        #expect(night.endsNextDay)
        #expect(night.isValid)
    }

    @Test(arguments: [(9, 0), (0, 0), (23, 59)])
    func equalTimesAreInvalid(hour: Int, minute: Int) {
        let draft = draft(from: (hour, minute), to: (hour, minute))
        #expect(!draft.hasLength)
        #expect(!draft.isValid)
    }

    @Test(arguments: ["Etc/GMT-8", "Europe/London", "America/Santiago", "Asia/Kathmandu"])
    func storedMinutesSurviveEditingUnchanged(zone: String) {
        let calendar = testCalendar(zone)
        for (start, end) in [(0, 15), (420, 495), (1380, 60), (1425, 1440), (719, 721)] {
            let routine = RoutineBlock(title: "Gym", weekdays: [1], startMinutes: start, endMinutes: end)
            let draft = RoutineDraft(routine, calendar: calendar)
            #expect(draft.startMinutes == start)
            #expect(draft.endMinutes == end)
        }
    }

    @Test func editingCopiesTheRoutine() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let routine = try store.routine("Gym", on: [6, 2], from: 7, to: 8, category: category)
        routine.isActive = false

        let draft = RoutineDraft(routine, calendar: calendar)

        #expect(draft.title == "Gym")
        #expect(draft.categoryID == category.id)
        #expect(draft.weekdays == [2, 6])
        #expect(draft.startMinutes == 420)
        #expect(draft.endMinutes == 480)
        #expect(!draft.isActive)
    }

    @Test func applyWritesTrimmedSortedValuesAndLeavesTheCategory() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let routine = try store.routine("Old", on: [1], from: 1, to: 2, category: category)
        var edited = draft(from: (23, 30), to: (0, 0))
        edited.title = "  Read \n"
        edited.weekdays = [7, 1, 4]
        edited.isActive = false

        edited.apply(to: routine)

        #expect(routine.title == "Read")
        #expect(routine.weekdays == [1, 4, 7])
        #expect(routine.startMinutes == 1410)
        #expect(routine.endMinutes == 1440)
        #expect(!routine.isActive)
        #expect(routine.category?.id == category.id)
    }

    @Test func anAppliedDraftGeneratesTheTimesShown() throws {
        let engine = ScheduleEngine(calendar: calendar)
        let routine = RoutineBlock(title: "", startMinutes: 0, endMinutes: 1)
        draft(from: (23, 0), to: (1, 0)).apply(to: routine)

        // Monday the 30th.
        let block = try #require(engine.plannedBlock(for: routine, on: localTime(30)))

        #expect(block.start == localTime(30, 23))
        #expect(block.end == localTime(1, 1, month: 12))
    }
}
