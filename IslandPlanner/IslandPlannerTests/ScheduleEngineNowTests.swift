import Foundation
import Testing

@testable import IslandPlanner

private func zonedCalendar(firstWeekday: Int = 2) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Etc/GMT-8")!
    calendar.firstWeekday = firstWeekday
    return calendar
}

/// A wall-clock time in the test zone (UTC+8) in November 2026. Thursday is the 26th.
private func at(_ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    zonedCalendar().date(
        from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute)
    )!
}

private let engine = ScheduleEngine(calendar: zonedCalendar())

private func block(
    _ title: String,
    _ start: Date?,
    _ end: Date?,
    deadline: Date? = nil,
    done: Date? = nil,
    created: Date = at(1)
) -> TaskItem {
    TaskItem(
        title: title, scheduledStart: start, scheduledEnd: end, deadline: deadline,
        completedAt: done, createdAt: created
    )
}

@MainActor
@Suite("Current and next block")
struct CurrentAndNextTests {
    private func current(_ tasks: [TaskItem], _ now: Date) -> String? {
        let forwards = engine.currentTask(in: tasks, at: now)?.title
        #expect(engine.currentTask(in: tasks.reversed(), at: now)?.title == forwards)
        return forwards
    }

    private func next(_ tasks: [TaskItem], _ now: Date) -> String? {
        let forwards = engine.nextTask(in: tasks, at: now)?.title
        #expect(engine.nextTask(in: tasks.reversed(), at: now)?.title == forwards)
        return forwards
    }

    @Test func aBlockRunsFromItsStartUpToItsEnd() {
        let tasks = [block("study", at(26, 9), at(26, 11))]
        #expect(current(tasks, at(26, 8, 59)) == nil)
        #expect(current(tasks, at(26, 9)) == "study")
        #expect(current(tasks, at(26, 10, 59)) == "study")
        #expect(current(tasks, at(26, 11)) == nil)
    }

    @Test func doneAndIncompleteBlocksAreNeverCurrent() {
        let tasks = [
            block("done", at(26, 9), at(26, 11), done: at(26, 9, 30)),
            block("start only", at(26, 9), nil),
            block("end only", nil, at(26, 11)),
            block("empty", at(26, 10), at(26, 10)),
            block("backwards", at(26, 11), at(26, 9)),
            block("unscheduled", nil, nil, deadline: at(26, 11)),
        ]
        #expect(current(tasks, at(26, 10)) == nil)
    }

    @Test func theBlockThatStartedLastWinsAnOverlap() {
        let call = block("call", at(26, 10), at(26, 10, 30))
        let tasks = [block("study", at(26, 9), at(26, 13)), call]
        #expect(current(tasks, at(26, 9, 59)) == "study")
        #expect(current(tasks, at(26, 10)) == "call")
        #expect(current(tasks, at(26, 10, 30)) == "study")

        call.setDone(true, at: at(26, 10, 5))
        #expect(current(tasks, at(26, 10, 10)) == "study")
    }

    @Test func equalStartsGoToTheShorterThenTheOlderTask() {
        let shorter = [
            block("long", at(26, 9), at(26, 12)),
            block("short", at(26, 9), at(26, 10), created: at(5)),
        ]
        #expect(current(shorter, at(26, 9, 30)) == "short")
        #expect(next(shorter, at(26, 8)) == "short")

        let twins = [
            block("newer", at(26, 9), at(26, 10), created: at(5)),
            block("older", at(26, 9), at(26, 10), created: at(4)),
        ]
        #expect(current(twins, at(26, 9, 30)) == "older")
        #expect(next(twins, at(26, 8)) == "older")
    }

    @Test func aBlockCrossingMidnightStaysCurrent() {
        let tasks = [block("night", at(25, 23), at(26, 1))]
        #expect(current(tasks, at(25, 23, 30)) == "night")
        #expect(current(tasks, at(26, 0, 30)) == "night")
        #expect(current(tasks, at(26, 1)) == nil)
    }

    @Test func nextIsTheEarliestLaterStartToday() {
        let tasks = [
            block("running", at(26, 9), at(26, 11)),
            block("done", at(26, 11), at(26, 12), done: at(26, 8)),
            block("later", at(26, 15), at(26, 16)),
            block("soon", at(26, 13), at(26, 14)),
            block("tomorrow", at(27, 9), at(27, 10)),
        ]
        #expect(next(tasks, at(26, 10)) == "soon")
        #expect(next(tasks, at(26, 13)) == "later")
        #expect(next(tasks, at(26, 15)) == nil)
    }

    @Test func midnightBelongsToTomorrow() {
        let tasks = [block("midnight", at(27), at(27, 1))]
        #expect(next(tasks, at(26, 23, 59)) == nil)
        #expect(current(tasks, at(27)) == "midnight")
    }

    @Test func aTaskWithOnlyAStartCanBeNext() {
        let tasks = [block("start only", at(26, 14), nil)]
        #expect(next(tasks, at(26, 10)) == "start only")
        #expect(next(tasks, at(26, 14)) == nil)
        #expect(current(tasks, at(26, 14)) == nil)
    }

    @Test func timeLeftCountsDownFromOne() {
        let task = block("study", at(26, 9), at(26, 11))
        #expect(
            engine.timeLeft(on: task, at: at(26, 9))
                == TimeLeft(seconds: 7200, fractionRemaining: 1)
        )
        #expect(
            engine.timeLeft(on: task, at: at(26, 10, 30))
                == TimeLeft(seconds: 1800, fractionRemaining: 0.25)
        )
        #expect(engine.timeLeft(on: task, at: at(26, 8, 59)) == nil)
        #expect(engine.timeLeft(on: task, at: at(26, 11)) == nil)

        task.setDone(true, at: at(26, 10))
        #expect(engine.timeLeft(on: task, at: at(26, 10)) == nil)
        #expect(engine.timeLeft(on: block("start only", at(26, 9), nil), at: at(26, 10)) == nil)
    }

    @Test func timeLeftSpansMidnight() {
        let task = block("night", at(25, 23), at(26, 1))
        #expect(
            engine.timeLeft(on: task, at: at(26))
                == TimeLeft(seconds: 3600, fractionRemaining: 0.5)
        )
    }
}

@MainActor
@Suite("Today's progress and the week")
struct TodayAndWeekTests {
    private let now = at(26, 12)

    @Test func countsTodaysTasksAndAnythingCompletedToday() {
        let counted = [
            block("scheduled", at(26, 15), at(26, 16)),
            block("due", nil, nil, deadline: at(26, 23)),
            block("missed deadline this morning", nil, nil, deadline: at(26, 8)),
            block("runs over from yesterday", at(25, 23), at(26, 1)),
        ]
        let countedDone = [
            block("done today", at(26, 9), at(26, 10), done: at(26, 10)),
            block("done in advance", at(26, 18), at(26, 19), done: at(25, 10)),
            block("old overdue, cleared today", nil, nil, deadline: at(20), done: at(26, 9)),
            block("undated, done at midnight", nil, nil, done: at(26)),
        ]
        let ignored = [
            block("old overdue", nil, nil, deadline: at(20)),
            block("ended at midnight", at(25, 23), at(26)),
            block("tomorrow", at(27, 9), at(27, 10)),
            block("undated", nil, nil),
            block("done yesterday", nil, nil, done: at(25, 23, 59)),
        ]
        let progress = engine.todayProgress(for: counted + countedDone + ignored, at: now)
        #expect(progress == ProgressSummary(completed: 4, total: 8))
    }

    @Test func anEmptyDayIsZero() {
        let progress = engine.todayProgress(for: [], at: now)
        #expect(progress == ProgressSummary(completed: 0, total: 0))
        #expect(progress.fraction == 0)
    }

    @Test func theWeekHasSevenDaysFromTheChosenStart() {
        #expect(engine.week(of: [], containing: now).map(\.date) == (23...29).map { at($0) })
        let sunday = ScheduleEngine(calendar: zonedCalendar(firstWeekday: 1))
        #expect(sunday.week(of: [], containing: now).map(\.date) == (22...28).map { at($0) })
    }

    @Test func eachTaskIsListedOnceOnItsDay() {
        let tasks = [
            block("due thursday", nil, nil, deadline: at(26, 17)),
            block("thursday late", at(26, 15), at(26, 16)),
            block("thursday early", at(26, 8), at(26, 9), done: at(26, 9)),
            block("scheduled wins", at(24, 9), at(24, 10), deadline: at(27)),
            block("from last week's schedule", at(18, 9), at(18, 10), deadline: at(25)),
            block("over from last sunday", at(22, 23), at(23, 1)),
            block("friday night", at(27, 23), at(28, 1)),
            block("start only", at(29, 10), nil),
            block("ended as the week began", at(22, 23), at(23)),
            block("next week", at(30, 9), at(30, 10)),
            block("undated", nil, nil),
            block("undated done", nil, nil, done: at(26)),
        ]
        let titles = engine.week(of: tasks, containing: now).map { $0.tasks.map(\.title) }

        #expect(
            titles == [
                ["over from last sunday"],
                ["scheduled wins"],
                ["from last week's schedule"],
                ["thursday early", "thursday late", "due thursday"],
                ["friday night"],
                [],
                ["start only"],
            ]
        )
    }
}

@MainActor
@Suite("Next change")
struct NextChangeTests {
    @Test func picksTheEarliestStartEndOrDeadline() {
        let tasks = [
            block("study", at(26, 9), at(26, 11)),
            block("due", nil, nil, deadline: at(26, 10)),
            block("done", at(26, 8, 30), at(26, 8, 45), done: at(26, 8)),
        ]
        func change(after now: Date) -> Date { engine.nextChange(in: tasks, after: now) }

        #expect(change(after: at(26, 8)) == at(26, 9))
        #expect(change(after: at(26, 9)) == at(26, 10).addingTimeInterval(1))
        #expect(change(after: at(26, 10)) == at(26, 10).addingTimeInterval(1))
        #expect(change(after: at(26, 10, 30)) == at(26, 11))
        #expect(change(after: at(26, 11)) == at(27))
    }

    @Test func isMidnightWhenNothingElseIsComing() {
        #expect(engine.nextChange(in: [], after: at(26, 12)) == at(27))
        #expect(engine.nextChange(in: [], after: at(27)) == at(28))
        let later = [block("tomorrow", at(27, 9), at(27, 10))]
        #expect(engine.nextChange(in: later, after: at(26, 12)) == at(27))
    }

    /// Everything the Island derives from the clock, other than the countdown.
    private func state(_ tasks: [TaskItem], _ now: Date) -> [String] {
        let buckets = engine.buckets(for: tasks, now: now)
        let progress = engine.todayProgress(for: tasks, at: now)
        return [
            engine.currentTask(in: tasks, at: now)?.title ?? "-",
            engine.nextTask(in: tasks, at: now)?.title ?? "-",
            "\(progress.completed)/\(progress.total)",
            buckets.overdue.map(\.title).joined(separator: ","),
            buckets.today.map(\.title).joined(separator: ","),
            engine.week(of: tasks, containing: now).map { "\($0.date)" }.joined(),
        ]
    }

    /// Walking from change to change must never miss a difference between them.
    @Test func nothingChangesBetweenOneChangeAndTheNext() {
        let tasks = [
            block("night", at(25, 23), at(26, 1)),
            block("study", at(26, 9), at(26, 13)),
            block("call", at(26, 10), at(26, 10, 30)),
            block("start only", at(26, 14), nil),
            block("end only", nil, at(26, 16)),
            block("due", nil, nil, deadline: at(26, 17, 45)),
            block("block with deadline", at(26, 20), at(26, 21), deadline: at(26, 20, 30)),
            block("sunday night", at(29, 23), at(30, 1)),
            block("tomorrow", at(27), at(27, 2), done: at(26, 3)),
        ]
        var moment = at(26)
        var steps = 0
        while moment < at(31) {
            let change = engine.nextChange(in: tasks, after: moment)
            #expect(change > moment)
            let expected = state(tasks, moment)
            var probe = moment.addingTimeInterval(60)
            while probe < change {
                #expect(state(tasks, probe) == expected, "missed a change before \(change)")
                probe.addTimeInterval(60)
            }
            // A deadline's refresh lands a second after it, so this is the last safe instant.
            #expect(state(tasks, change.addingTimeInterval(-1)) == expected)
            moment = change
            steps += 1
        }
        #expect(steps > 10)
    }
}
