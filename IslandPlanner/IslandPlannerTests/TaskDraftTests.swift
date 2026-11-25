import Foundation
import Testing

@testable import IslandPlanner

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Etc/GMT-8")!
    return calendar
}()

/// A wall-clock time in the test zone (UTC+8) in November 2026.
private func at(_ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    calendar.date(
        from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
    )!
}

private func newDraft(title: String = "Essay") -> TaskDraft {
    var draft = TaskDraft(calendar: calendar, now: at(26, 14, 20))
    draft.title = title
    return draft
}

@MainActor
@Suite("Task draft")
struct TaskDraftTests {
    @Test func aNewDraftOffersTheNextHourAndTonight() {
        let draft = newDraft()
        #expect(!draft.hasSchedule)
        #expect(!draft.hasDeadline)
        #expect(draft.start == at(26, 15))
        #expect(draft.end == at(26, 16))
        #expect(draft.deadline == at(26, 23, 59))
    }

    @Test func movingTheStartKeepsTheBlockLength() {
        var draft = newDraft()
        draft.end = at(26, 17, 30)

        draft.start = at(28, 9)
        #expect(draft.end == at(28, 11, 30))

        draft.start = at(20, 8, 15)
        #expect(draft.end == at(20, 10, 45))
    }

    @Test func movingTheEndLeavesTheStart() {
        var draft = newDraft()
        draft.end = at(26, 18)
        #expect(draft.start == at(26, 15))
    }

    @Test(arguments: ["", "   ", "\n\t "])
    func aBlankTitleIsInvalid(title: String) {
        #expect(!newDraft(title: title).isValid)
    }

    @Test func aScheduledBlockMustEndAfterItStarts() {
        var draft = newDraft()
        draft.hasSchedule = true
        #expect(draft.isValid)

        draft.end = draft.start
        #expect(!draft.isValid)
        draft.end = draft.start.addingTimeInterval(-60)
        #expect(!draft.isValid)

        // The times are ignored while the schedule is off.
        draft.hasSchedule = false
        #expect(draft.isValid)
    }

    @Test func applyWritesTheSwitchedOnDatesAndATrimmedTitle() {
        var draft = newDraft(title: "  Essay \n")
        draft.hasSchedule = true
        draft.hasDeadline = true
        let task = TaskItem(title: "old")

        draft.apply(to: task)

        #expect(task.title == "Essay")
        #expect(task.scheduledStart == at(26, 15))
        #expect(task.scheduledEnd == at(26, 16))
        #expect(task.deadline == at(26, 23, 59))
    }

    @Test func applyClearsSwitchedOffDates() {
        let task = TaskItem(
            title: "Essay", scheduledStart: at(27, 9), scheduledEnd: at(27, 10),
            deadline: at(30), completedAt: at(26)
        )
        var draft = TaskDraft(task, calendar: calendar)
        draft.hasSchedule = false
        draft.hasDeadline = false

        draft.apply(to: task)

        #expect(task.scheduledStart == nil)
        #expect(task.scheduledEnd == nil)
        #expect(task.deadline == nil)
        #expect(task.completedAt == at(26))
    }

    @Test func editingAnExistingTaskKeepsItsValues() {
        let task = TaskItem(
            title: "Essay", scheduledStart: at(27, 9), scheduledEnd: at(27, 11), deadline: at(30)
        )
        let draft = TaskDraft(task, calendar: calendar)
        #expect(draft.hasSchedule)
        #expect(draft.hasDeadline)
        #expect(draft.isValid)

        draft.apply(to: task)

        #expect(task.title == "Essay")
        #expect(task.scheduledStart == at(27, 9))
        #expect(task.scheduledEnd == at(27, 11))
        #expect(task.deadline == at(30))
    }

    @Test func anUndatedTaskOpensWithBothSwitchesOff() {
        let draft = TaskDraft(TaskItem(title: "Essay"), calendar: calendar)
        #expect(!draft.hasSchedule)
        #expect(!draft.hasDeadline)
        #expect(draft.end > draft.start)
    }
}
