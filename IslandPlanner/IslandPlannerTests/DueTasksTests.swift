import Foundation
import Testing

@testable import IslandPlanner

private let engine = ScheduleEngine(calendar: testCalendar())

private func due(_ title: String, _ deadline: Date?, created: Date = localTime(1)) -> TaskItem {
    TaskItem(title: title, deadline: deadline, createdAt: created)
}

@MainActor
@Suite("Tasks due on a day")
struct DueTasksTests {
    private func titles(
        _ tasks: [TaskItem],
        on day: Date,
        engine: ScheduleEngine = engine
    ) -> [String] {
        engine.dueTasks(in: tasks, on: day).map(\.title)
    }

    @Test func theDayRunsFromItsMidnightUpToTheNext() {
        let tasks = [
            due("last second before", localTime(26).addingTimeInterval(-1)),
            due("midnight", localTime(26)),
            due("noon", localTime(26, 12)),
            due("last second", localTime(27).addingTimeInterval(-1)),
            due("next midnight", localTime(27)),
        ]

        #expect(titles(tasks, on: localTime(26)) == ["midnight", "noon", "last second"])
        #expect(titles(tasks, on: localTime(25)) == ["last second before"])
        #expect(titles(tasks, on: localTime(27)) == ["next midnight"])
    }

    @Test(arguments: [0, 9, 23])
    func anyTimeOfDayNamesTheDay(hour: Int) {
        let tasks = [due("essay", localTime(26, 17))]
        #expect(titles(tasks, on: localTime(26, hour, 59)) == ["essay"])
    }

    @Test func theCalendarsTimeZoneDecidesTheDay() {
        // 02:00 on the 27th in the test zone is 18:00 on the 26th in London.
        let tasks = [due("call", localTime(27, 2))]
        let london = ScheduleEngine(calendar: testCalendar("Europe/London"))

        #expect(titles(tasks, on: localTime(27, 12)) == ["call"])
        #expect(titles(tasks, on: localTime(26, 12)) == [])
        #expect(titles(tasks, on: localTime(26, 20), engine: london) == ["call"])
        #expect(titles(tasks, on: localTime(27, 20), engine: london) == [])
    }

    @Test func aShortDaylightSavingDayEndsAtItsOwnMidnight() throws {
        // London's clocks go forward on 29 March 2026, so that day has 23 hours.
        let calendar = testCalendar("Europe/London")
        func london(_ day: Int, _ hour: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour)))
        }
        let tasks = [due("late", try london(29, 23)), due("after", try london(30, 0))]
        let engine = ScheduleEngine(calendar: calendar)

        #expect(titles(tasks, on: try london(29, 12), engine: engine) == ["late"])
    }

    @Test func includesDoneScheduledAndOverdueTasksButNotUndatedOnes() {
        let done = TaskItem(
            title: "done", deadline: localTime(26, 9), completedAt: localTime(25)
        )
        let scheduledElsewhere = TaskItem(
            title: "scheduled another day", scheduledStart: localTime(24, 9),
            scheduledEnd: localTime(24, 10), deadline: localTime(26, 10)
        )
        let scheduledOnly = TaskItem(
            title: "scheduled only", scheduledStart: localTime(26, 9),
            scheduledEnd: localTime(26, 10)
        )
        let tasks = [done, scheduledElsewhere, scheduledOnly, due("none", nil)]

        #expect(titles(tasks, on: localTime(26)) == ["done", "scheduled another day"])
    }

    @Test func sortsByDeadlineThenCreation() {
        let tasks = [
            due("later", localTime(26, 18), created: localTime(1)),
            due("same time, newer", localTime(26, 9), created: localTime(5)),
            due("same time, older", localTime(26, 9), created: localTime(4)),
            due("earliest", localTime(26, 8), created: localTime(20)),
        ]
        let expected = ["earliest", "same time, older", "same time, newer", "later"]

        #expect(titles(tasks, on: localTime(26)) == expected)
        #expect(titles(tasks.reversed(), on: localTime(26)) == expected)
    }
}
