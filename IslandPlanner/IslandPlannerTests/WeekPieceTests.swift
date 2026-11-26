import Foundation
import Testing

@testable import IslandPlanner

private let engine = ScheduleEngine(calendar: testCalendar())
/// Monday 23 to Sunday 29 November 2026.
private let days = (23...29).map { localTime($0) }

@MainActor
@Suite("Week piece")
struct WeekPieceTests {
    @Test func copiesWhatTheGridDraws() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        try store.routine("Gym", on: [6], from: 6, to: 12, category: category)
        try store.refresh()
        let task = try #require(try store.task(on: 27))
        task.setDone(true, at: localTime(27, 12))

        let pieces = WeekPiece.pieces(for: try store.tasks(), days: days, engine: engine)

        let piece = try #require(pieces.first)
        #expect(pieces.count == 1)
        #expect(piece.id == WeekPiece.ID(taskID: task.id, part: 0))
        #expect(piece.taskID == task.id)
        #expect(piece.dayIndex == 4)
        #expect(piece.title == "Gym")
        #expect(piece.categoryName == "Health")
        #expect(piece.colorHex == category.colorHex)
        #expect(piece.isDone)
        #expect(piece.isFromRoutine)
        #expect(piece.span == DateInterval(start: localTime(27, 6), end: localTime(27, 12)))
        #expect(piece.hasEnd)
        #expect(!piece.continuesBefore)
        #expect(!piece.continuesAfter)
        #expect(piece.startMinute == 360)
        #expect(piece.topFraction == 0.25)
        #expect(piece.heightFraction == 0.25)
        #expect(piece.leftFraction == 0)
        #expect(piece.widthFraction == 1)
    }

    @Test func aPlainOpenEndedTaskHasNoCategoryOrRoutine() throws {
        let task = TaskItem(title: "Call", scheduledStart: localTime(23, 9))

        let piece = try #require(WeekPiece.pieces(for: [task], days: days, engine: engine).first)

        #expect(piece.categoryName == nil)
        #expect(piece.colorHex == nil)
        #expect(!piece.isDone)
        #expect(!piece.isFromRoutine)
        #expect(!piece.hasEnd)
        #expect(piece.span.duration == 30 * 60)
    }

    @Test func aBlockOverSeveralDaysHasOnePiecePerDayWithTheWholeSpan() {
        let trip = TaskItem(
            title: "Trip", scheduledStart: localTime(24, 18),
            scheduledEnd: localTime(26, 6)
        )

        let pieces = WeekPiece.pieces(for: [trip], days: days, engine: engine)

        #expect(pieces.map(\.id.part) == [0, 1, 2])
        #expect(pieces.map(\.dayIndex) == [1, 2, 3])
        #expect(pieces.map(\.startMinute) == [1080, 0, 0])
        #expect(pieces.map(\.continuesBefore) == [false, true, true])
        #expect(pieces.map(\.continuesAfter) == [true, true, false])
        #expect(Set(pieces.map(\.span)).count == 1)
        #expect(pieces.first?.span.end == localTime(26, 6))
    }

    @Test func aBlockBegunLastWeekStartsAtPartZero() {
        let night = TaskItem(
            title: "Night", scheduledStart: localTime(22, 23), scheduledEnd: localTime(23, 1)
        )

        let pieces = WeekPiece.pieces(for: [night], days: days, engine: engine)

        #expect(pieces.map(\.id.part) == [0])
        #expect(pieces.map(\.continuesBefore) == [true])
        #expect(pieces.first?.span.start == localTime(22, 23))
    }

    /// Keyboard focus follows the id, so a move to another day must not change it.
    @Test func movingABlockToAnotherDayKeepsItsIdentity() {
        let task = TaskItem(
            title: "Study", scheduledStart: localTime(24, 9), scheduledEnd: localTime(24, 10)
        )
        let before = WeekPiece.pieces(for: [task], days: days, engine: engine)

        task.scheduledStart = localTime(27, 9)
        task.scheduledEnd = localTime(27, 10)
        let after = WeekPiece.pieces(for: [task], days: days, engine: engine)

        #expect(before.map(\.id) == after.map(\.id))
        #expect(before.map(\.dayIndex) == [1])
        #expect(after.map(\.dayIndex) == [4])
        #expect(before != after)
    }

    @Test func piecesRunInDayThenTimeOrderWithUniqueIDs() {
        func task(_ title: String, _ day: Int, _ hour: Int) -> TaskItem {
            TaskItem(
                title: title, scheduledStart: localTime(day, hour),
                scheduledEnd: localTime(day, hour + 1)
            )
        }
        let tasks = [
            task("fri", 27, 8), task("mon late", 23, 15), task("mon early", 23, 8),
            task("next week", 30, 8), TaskItem(title: "loose"),
        ]

        let pieces = WeekPiece.pieces(for: tasks, days: days, engine: engine)

        #expect(pieces.map(\.title) == ["mon early", "mon late", "fri"])
        #expect(Set(pieces.map(\.id)).count == 3)
        #expect(WeekPiece.pieces(for: tasks, days: [], engine: engine).isEmpty)
    }

    /// The grid draws these after a routine refresh or delete may have removed the task.
    @Test func piecesOutliveTheirTask() throws {
        let store = try RoutineTestStore()
        let task = TaskItem(
            title: "Study", scheduledStart: localTime(24, 9), scheduledEnd: localTime(24, 10)
        )
        store.context.insert(task)
        try store.context.save()
        let pieces = WeekPiece.pieces(for: try store.tasks(), days: days, engine: engine)
        let copy = pieces

        try store.delete(task)

        #expect(pieces == copy)
        #expect(pieces.first?.title == "Study")
    }
}
