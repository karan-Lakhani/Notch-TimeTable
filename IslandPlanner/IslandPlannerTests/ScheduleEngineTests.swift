import Foundation
import Testing

@testable import IslandPlanner

private enum Weekday: Int, Sendable {
    case sunday = 1
    case monday = 2
}

private func zonedCalendar(weekStart: Weekday = .monday) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Etc/GMT-8")!
    calendar.firstWeekday = weekStart.rawValue
    return calendar
}

/// A wall-clock time in the test zone (UTC+8) in November 2026 unless a month is given.
private func at(_ day: Int, _ hour: Int = 0, _ minute: Int = 0, month: Int = 11) -> Date {
    zonedCalendar().date(
        from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute)
    )!
}

/// Thursday 26 November 2026, noon.
private let now = at(26, 12)
private let engine = ScheduleEngine(calendar: zonedCalendar())

@MainActor
@Suite("Task buckets")
struct TaskBucketTests {
    private func bucket(of task: TaskItem) -> String {
        let buckets = engine.buckets(for: [task], now: now)
        let found = [
            ("overdue", buckets.overdue), ("today", buckets.today),
            ("other", buckets.otherOpen), ("done", buckets.done),
        ].filter { !$0.1.isEmpty }
        return found.map(\.0).joined(separator: "+")
    }

    @Test func deadlinesDecideOverdueByTheInstant() {
        #expect(bucket(of: TaskItem(title: "", deadline: at(26, 11, 59))) == "overdue")
        #expect(bucket(of: TaskItem(title: "", deadline: at(26, 12))) == "today")
        #expect(bucket(of: TaskItem(title: "", deadline: at(26, 23, 59))) == "today")
        #expect(bucket(of: TaskItem(title: "", deadline: at(27))) == "other")
        #expect(bucket(of: TaskItem(title: "", deadline: at(25, 23))) == "overdue")
    }

    @Test func scheduledBlocksFollowTheCalendarDay() {
        func scheduled(_ start: Date?, _ end: Date?) -> String {
            bucket(of: TaskItem(title: "", scheduledStart: start, scheduledEnd: end))
        }
        #expect(scheduled(at(26, 8), at(26, 9)) == "today")
        #expect(scheduled(at(26, 18), at(26, 19)) == "today")
        #expect(scheduled(at(26), nil) == "today")
        #expect(scheduled(nil, at(26, 9)) == "today")
        #expect(scheduled(at(25, 23), at(26, 1)) == "today")
        #expect(scheduled(at(25, 23), at(26)) == "overdue")
        #expect(scheduled(at(25, 9), nil) == "overdue")
        #expect(scheduled(at(27), at(27, 1)) == "other")
    }

    @Test func aFutureDeadlineKeepsAMissedBlockOpen() {
        let missed = TaskItem(title: "", scheduledStart: at(25, 9), scheduledEnd: at(25, 10), deadline: at(30))
        #expect(bucket(of: missed) == "other")
        let late = TaskItem(title: "", scheduledStart: at(26, 15), scheduledEnd: at(26, 16), deadline: at(26, 9))
        #expect(bucket(of: late) == "overdue")
    }

    @Test func undatedAndDoneTasks() {
        #expect(bucket(of: TaskItem(title: "")) == "other")
        #expect(bucket(of: TaskItem(title: "", deadline: at(1), completedAt: at(26, 9))) == "done")
    }

    @Test func eachBucketIsSorted() {
        let tasks = [
            TaskItem(title: "today-loose", deadline: at(26, 20)),
            TaskItem(title: "today-late", scheduledStart: at(26, 15)),
            TaskItem(title: "today-early", scheduledStart: at(26, 8)),
            TaskItem(title: "overdue-new", deadline: at(25)),
            TaskItem(title: "overdue-old", deadline: at(20)),
            TaskItem(title: "other-undated"),
            TaskItem(title: "other-far", deadline: at(30)),
            TaskItem(title: "other-near", scheduledStart: at(27)),
            TaskItem(title: "done-old", completedAt: at(20)),
            TaskItem(title: "done-new", completedAt: at(25)),
        ]
        let buckets = engine.buckets(for: tasks, now: now)

        #expect(buckets.today.map(\.title) == ["today-early", "today-late", "today-loose"])
        #expect(buckets.overdue.map(\.title) == ["overdue-old", "overdue-new"])
        #expect(buckets.otherOpen.map(\.title) == ["other-near", "other-far", "other-undated"])
        #expect(buckets.done.map(\.title) == ["done-new", "done-old"])
    }
}

@MainActor
@Suite("Goal periods")
struct GoalPeriodTests {
    @Test func weekStartFollowsTheCalendar() {
        #expect(engine.periodStart(for: .week, containing: now) == at(23))
        let sunday = ScheduleEngine(calendar: zonedCalendar(weekStart: .sunday))
        #expect(sunday.periodStart(for: .week, containing: now) == at(22))
        #expect(engine.periodStart(for: .week, containing: at(29, 23, 59)) == at(23))
        #expect(sunday.periodStart(for: .week, containing: at(29)) == at(29))
    }

    @Test func monthStartIsTheFirst() {
        #expect(engine.periodStart(for: .month, containing: now) == at(1))
        #expect(engine.periodStart(for: .month, containing: at(30, 23, 59)) == at(1))
        #expect(engine.periodStart(for: .month, containing: at(1, month: 12)) == at(1, month: 12))
    }

    private func goal(_ title: String, _ period: GoalPeriod, _ start: Date) -> Goal {
        Goal(title: title, period: period, periodStart: start, target: 1)
    }

    @Test func goalsAreFilteredByPeriod() {
        let goals = [
            goal("this week", .week, at(23)),
            goal("last week", .week, at(16)),
            goal("next week", .week, at(30)),
            goal("this month", .month, at(1)),
            goal("next month", .month, at(1, month: 12)),
        ]
        #expect(engine.goals(goals, for: .week, containing: now).map(\.title) == ["this week"])
        #expect(engine.goals(goals, for: .month, containing: now).map(\.title) == ["this month"])
    }

    @Test(arguments: [(Weekday.monday, Weekday.sunday), (.sunday, .monday)])
    private func changingTheWeekStartKeepsGoalsInTheirWeek(before: Weekday, after: Weekday) {
        let old = ScheduleEngine(calendar: zonedCalendar(weekStart: before))
        let new = ScheduleEngine(calendar: zonedCalendar(weekStart: after))
        let goals = [
            goal("current", .week, old.periodStart(for: .week, containing: now)),
            goal("previous", .week, old.periodStart(for: .week, containing: at(19))),
        ]
        #expect(new.goals(goals, for: .week, containing: now).map(\.title) == ["current"])
    }

    @Test func aTimeZoneShiftKeepsGoalsInTheirPeriod() {
        var tokyo = zonedCalendar()
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let abroad = ScheduleEngine(calendar: tokyo)
        var delhi = zonedCalendar()
        delhi.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        for engine in [abroad, ScheduleEngine(calendar: delhi)] {
            let goals = [goal("week", .week, at(23)), goal("month", .month, at(1))]
            #expect(engine.goals(goals, for: .week, containing: now).map(\.title) == ["week"])
            #expect(engine.goals(goals, for: .month, containing: now).map(\.title) == ["month"])
        }
    }
}

@MainActor
@Suite("Progress and ordering")
struct ProgressTests {
    @Test(arguments: [(-1, 5, 0), (0, 5, 0), (3, 5, 3), (9, 5, 5), (2, 0, 1), (-2, -4, 0)])
    func goalProgressIsClamped(progress: Int, target: Int, expected: Int) {
        #expect(ProgressEngine.clampedProgress(progress, target: target) == expected)
    }

    @Test func goalSummary() {
        let goal = Goal(title: "", period: .week, periodStart: now, target: 15, progress: 9)
        let summary = ProgressEngine.goalProgress(goal)
        #expect(summary == ProgressSummary(completed: 9, total: 15))
        #expect(summary.fraction == 0.6)
    }

    @Test func projectProgressCountsTasksAndMilestones() {
        let progress = ProgressEngine.projectProgress(
            tasks: [TaskItem(title: "", completedAt: now), TaskItem(title: ""), TaskItem(title: "")],
            milestones: [Milestone(title: "", isDone: true)]
        )
        #expect(progress == ProgressSummary(completed: 2, total: 4))
        #expect(progress.fraction == 0.5)
        #expect(ProgressEngine.projectProgress(tasks: [], milestones: []).fraction == 0)
    }

    @Test func milestonesSortByDateThenCreation() {
        let milestones = [
            Milestone(title: "undated-second", createdAt: at(2)),
            Milestone(title: "later", dueDate: at(30), createdAt: at(1)),
            Milestone(title: "undated-first", createdAt: at(1)),
            Milestone(title: "sooner", dueDate: at(27), createdAt: at(3)),
        ]
        #expect(
            engine.sortedMilestones(milestones).map(\.title)
                == ["sooner", "later", "undated-first", "undated-second"]
        )
    }

    @Test func newCategoriesSortLast() {
        #expect(Category.nextSortOrder(after: []) == 0)
        let existing = [2, 7, 4].map { Category(name: "", colorHex: "", symbol: "", sortOrder: $0) }
        #expect(Category.nextSortOrder(after: existing) == 8)
    }
}
