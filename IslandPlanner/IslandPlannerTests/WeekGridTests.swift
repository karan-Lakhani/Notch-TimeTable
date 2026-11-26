import Foundation
import Testing

@testable import IslandPlanner

private let engine = ScheduleEngine(calendar: testCalendar())
private let thursday = localTime(26)

private func at(_ hour: Int, _ minute: Int = 0, day: Int = 26) -> Date {
    localTime(day, hour, minute)
}

private func block(_ title: String, _ start: Date?, _ end: Date?) -> TaskItem {
    TaskItem(title: title, scheduledStart: start, scheduledEnd: end, createdAt: localTime(1))
}

private func span(_ start: Date, _ end: Date) -> DateInterval {
    DateInterval(start: start, end: end)
}

@MainActor
@Suite("Week grid layout")
struct WeekGridLayoutTests {
    private func layout(_ tasks: [TaskItem], on day: Date = thursday) -> [String] {
        let forwards = engine.gridBlocks(for: tasks, on: day).map(describe)
        #expect(engine.gridBlocks(for: tasks.reversed(), on: day).map(describe) == forwards)
        return forwards
    }

    private func describe(_ block: GridBlock) -> String {
        "\(block.task.title) \(block.startMinute)-\(block.endMinute) "
            + "\(block.column)/\(block.columnCount)"
            + (block.continuesBefore ? " from-before" : "")
            + (block.continuesAfter ? " to-after" : "")
            + (block.hasEnd ? "" : " open")
    }

    @Test func separateAndTouchingBlocksUseTheFullWidth() {
        let tasks = [block("a", at(9), at(10)), block("b", at(10), at(11)), block("c", at(13), at(14))]
        #expect(layout(tasks) == ["a 540-600 0/1", "b 600-660 0/1", "c 780-840 0/1"])
    }

    @Test func overlapsSitSideBySideAndReuseFreeColumns() {
        let tasks = [
            block("a", at(9), at(11)), block("b", at(10), at(12)), block("c", at(11), at(13)),
            block("later", at(14), at(15)),
        ]
        #expect(
            layout(tasks) == [
                "a 540-660 0/2", "b 600-720 1/2", "c 660-780 0/2", "later 840-900 0/1",
            ]
        )
    }

    @Test func aLongerBlockTakesTheLeftColumn() {
        let tasks = [
            block("short", at(9), at(10)), block("long", at(9), at(12)),
            block("inner", at(9, 30), at(10, 30)),
        ]
        #expect(layout(tasks) == ["long 540-720 0/3", "short 540-600 1/3", "inner 570-630 2/3"])
    }

    @Test func veryShortBlocksAreDrawnAtTheMinimum() {
        let tasks = [block("ping", at(9), at(9, 5)), block("call", at(9, 10), at(10))]
        #expect(layout(tasks) == ["ping 540-555 0/2", "call 550-600 1/2"])
        #expect(layout([block("late", at(23, 55), at(23, 59))]) == ["late 1425-1440 0/1"])
    }

    @Test func aBlockCrossingMidnightAppearsOnBothDays() {
        let night = [block("night", at(23, day: 25), at(1))]
        #expect(layout(night, on: localTime(25)) == ["night 1380-1440 0/1 to-after"])
        #expect(layout(night) == ["night 0-60 0/1 from-before"])
        #expect(layout(night, on: localTime(27)) == [])

        let long = [block("trip", at(12, day: 25), at(12, day: 27))]
        #expect(layout(long) == ["trip 0-1440 0/1 from-before to-after"])
    }

    @Test func aBlockEndingAtMidnightStaysOnItsDay() {
        let tasks = [block("late", at(22, day: 25), at(0))]
        #expect(layout(tasks, on: localTime(25)) == ["late 1320-1440 0/1"])
        #expect(layout(tasks) == [])
    }

    @Test func aStartWithoutAnEndIsDrawnShortOnItsDayOnly() {
        #expect(layout([block("open", at(9), nil)]) == ["open 540-570 0/1 open"])
        #expect(layout([block("empty", at(9), at(9))]) == ["empty 540-570 0/1 open"])
        let late = [block("late", at(23, 50), nil)]
        #expect(layout(late) == ["late 1425-1440 0/1 open"])
        #expect(layout(late, on: localTime(27)) == [])
        #expect(engine.gridSpan(for: late[0]) == span(at(23, 50), at(0, day: 27)))
    }

    @Test func tasksWithoutAStartAreNotOnTheGrid() {
        #expect(layout([block("loose", nil, nil), block("end only", nil, at(9))]) == [])
        #expect(engine.gridSpan(for: block("loose", nil, at(9))) == nil)
        #expect(engine.gridSpan(for: block("open", at(9), nil)) == span(at(9), at(9, 30)))
    }

    @Test func fractionsDescribeTheFrame() throws {
        let tasks = [block("a", at(6), at(12)), block("b", at(6), at(9))]
        let second = try #require(engine.gridBlocks(for: tasks, on: thursday).last)
        #expect(second.topFraction == 0.25)
        #expect(second.heightFraction == 0.125)
        #expect(second.leftFraction == 0.5)
        #expect(second.widthFraction == 0.5)
    }
}

@MainActor
@Suite("Week grid drags")
struct WeekGridDragTests {
    @Test(arguments: [
        (0.0, 0), (7.4, 0), (7.5, 15), (547.0, 540), (548.0, 555), (-90.0, 0), (1439.0, 1440),
        (2000.0, 1440),
    ])
    func snapsToQuarterHours(minute: Double, expected: Int) {
        #expect(engine.snappedMinute(minute) == expected)
    }

    @Test func draggingEmptySpaceMakesABlockEitherWay() {
        let expected = span(at(9), at(10, 30))
        #expect(engine.newBlockSpan(on: thursday, fromMinute: 542, toMinute: 628) == expected)
        #expect(engine.newBlockSpan(on: thursday, fromMinute: 628, toMinute: 542) == expected)
        // Any time of day names the column.
        #expect(engine.newBlockSpan(on: at(17), fromMinute: 540, toMinute: 630) == expected)
    }

    @Test func aNewBlockHasAMinimumLengthAndStaysInItsDay() {
        #expect(engine.newBlockSpan(on: thursday, fromMinute: 540, toMinute: 541) == span(at(9), at(9, 15)))
        let bottom = span(at(23, 45), at(0, day: 27))
        #expect(engine.newBlockSpan(on: thursday, fromMinute: 1440, toMinute: 1500) == bottom)
        #expect(engine.newBlockSpan(on: thursday, fromMinute: -50, toMinute: 30) == span(at(0), at(0, 30)))
    }

    private let lesson = span(at(9, 10), at(10, 40))

    @Test func movingSnapsTheStartAndKeepsTheLength() {
        #expect(engine.movedSpan(lesson, byDays: 0, minutes: 60) == span(at(10, 15), at(11, 45)))
        #expect(engine.movedSpan(lesson, byDays: 0, minutes: -25) == span(at(8, 45), at(10, 15)))
    }

    @Test func aSmallVerticalDragKeepsTheTime() {
        #expect(engine.movedSpan(lesson, byDays: 0, minutes: 6) == lesson)
        #expect(
            engine.movedSpan(lesson, byDays: 2, minutes: 6)
                == span(at(9, 10, day: 28), at(10, 40, day: 28))
        )
        #expect(
            engine.movedSpan(lesson, byDays: -1, minutes: 30)
                == span(at(9, 45, day: 25), at(11, 15, day: 25))
        )
    }

    @Test func movingStopsAtTheEdgesOfTheDay() {
        #expect(engine.movedSpan(lesson, byDays: 0, minutes: -2000) == span(at(0), at(1, 30)))
        #expect(
            engine.movedSpan(lesson, byDays: 0, minutes: 2000) == span(at(22, 30), at(0, day: 27))
        )
    }

    @Test func aBlockCrossingMidnightMayKeepCrossingIt() {
        let night = span(at(23), at(1, day: 27))
        #expect(
            engine.movedSpan(night, byDays: 1, minutes: 0) == span(at(23, day: 27), at(1, day: 28))
        )
        #expect(
            engine.movedSpan(night, byDays: 0, minutes: 500)
                == span(at(23, 45), at(1, 45, day: 27))
        )
        #expect(engine.movedSpan(night, byDays: 0, minutes: -60) == span(at(22), at(0, day: 27)))
    }

    @Test func resizingTheEndSnapsAndKeepsAMinimum() {
        func end(_ minutes: Double) -> DateInterval {
            engine.resizedSpan(lesson, edge: .end, byMinutes: minutes)
        }
        #expect(end(30) == span(at(9, 10), at(11, 15)))
        #expect(end(-500) == span(at(9, 10), at(9, 25)))
        #expect(end(2000) == span(at(9, 10), at(0, day: 27)))
        #expect(end(5) == lesson)
    }

    @Test func resizingTheStartSnapsAndKeepsAMinimum() {
        func start(_ minutes: Double) -> DateInterval {
            engine.resizedSpan(lesson, edge: .start, byMinutes: minutes)
        }
        #expect(start(-30) == span(at(8, 45), at(10, 40)))
        #expect(start(500) == span(at(10, 25), at(10, 40)))
        #expect(start(-2000) == span(at(0), at(10, 40)))
        #expect(start(-5) == lesson)
    }

    @Test func anEndAtMidnightResizesWithinTheDayBefore() {
        let late = span(at(22), at(0, day: 27))
        #expect(engine.resizedSpan(late, edge: .end, byMinutes: -60) == span(at(22), at(23)))
        #expect(engine.resizedSpan(late, edge: .end, byMinutes: 60) == late)
    }

    @Test func resizingABlockAcrossMidnight() {
        let night = span(at(23), at(1, day: 27))
        #expect(
            engine.resizedSpan(night, edge: .end, byMinutes: 60) == span(at(23), at(2, day: 27))
        )
        #expect(engine.resizedSpan(night, edge: .end, byMinutes: -500) == span(at(23), at(0, day: 27)))
        #expect(
            engine.resizedSpan(night, edge: .start, byMinutes: 500)
                == span(at(23, 45), at(1, day: 27))
        )
    }

    @Test func resizingABlockShorterThanTheMinimumNeverGrowsItAgainstTheDrag() {
        let short = span(at(9), at(9, 5))
        #expect(engine.resizedSpan(short, edge: .start, byMinutes: 15) == short)
        #expect(engine.resizedSpan(short, edge: .end, byMinutes: -15) == short)
        // Dragging outwards still grows it.
        #expect(
            engine.resizedSpan(short, edge: .start, byMinutes: -15) == span(at(8, 45), at(9, 5))
        )
        #expect(engine.resizedSpan(short, edge: .end, byMinutes: 15) == span(at(9), at(9, 15)))
    }

    @Test func aLateMidnightCrosserNeverMovesEarlierOnALaterDrag() {
        let late = span(at(23, 50), at(0, 30, day: 27))
        #expect(engine.movedSpan(late, byDays: 0, minutes: 15) == late)
        #expect(engine.movedSpan(late, byDays: 0, minutes: 500) == late)
        #expect(engine.resizedSpan(late, edge: .start, byMinutes: 15) == late)
        #expect(
            engine.movedSpan(late, byDays: 0, minutes: -15)
                == span(at(23, 30), at(0, 10, day: 27))
        )
    }

    @Test func movingALateMidnightCrosserToAnotherDayKeepsItsTime() {
        let late = span(at(23, 50), at(0, 30, day: 27))
        let tomorrow = span(at(23, 50, day: 27), at(0, 30, day: 28))
        #expect(engine.movedSpan(late, byDays: 1, minutes: 0) == tomorrow)
        #expect(engine.movedSpan(late, byDays: 1, minutes: 30) == tomorrow)
    }

    /// Every kind of awkward span against drags both ways.
    @Test func nothingEverMovesAgainstTheDrag() {
        let spans = [
            span(at(0), at(0, 5)), span(at(9), at(9, 5)), span(at(9, 7), at(9, 12)),
            span(at(9, 10), at(10, 40)), span(at(23, 40), at(23, 45)),
            span(at(23, 55), at(0, day: 27)), span(at(22), at(0, day: 27)),
            span(at(23), at(1, day: 27)), span(at(23, 50), at(0, 30, day: 27)),
            span(at(23, 55), at(0, 5, day: 27)), span(at(23), at(0, 5, day: 27)),
            span(at(0, day: 26), at(0, day: 28)),
        ]
        let drags: [Double] = [-2000, -500, -60, -16, -15, -8, 8, 15, 16, 60, 500, 2000]
        func follows(_ change: TimeInterval, _ drag: Double) -> Bool {
            drag > 0 ? change >= 0 : change <= 0
        }
        for original in spans {
            for drag in drags {
                let moved = engine.movedSpan(original, byDays: 0, minutes: drag)
                #expect(
                    follows(moved.start.timeIntervalSince(original.start), drag),
                    "move \(original) by \(drag)"
                )
                #expect(moved.duration == original.duration)

                let top = engine.resizedSpan(original, edge: .start, byMinutes: drag)
                #expect(
                    follows(top.start.timeIntervalSince(original.start), drag),
                    "start of \(original) by \(drag)"
                )
                #expect(top.end == original.end)

                let bottom = engine.resizedSpan(original, edge: .end, byMinutes: drag)
                #expect(
                    follows(bottom.end.timeIntervalSince(original.end), drag),
                    "end of \(original) by \(drag)"
                )
                #expect(bottom.start == original.start)
            }
        }
    }
}
