import SwiftUI
import Testing

@testable import IslandPlanner

private let engine = ScheduleEngine(calendar: testCalendar())

private func span(_ startHour: Int, _ startMinute: Int, _ endHour: Int, _ endMinute: Int, day: Int = 26) -> DateInterval {
    DateInterval(
        start: localTime(day, startHour, startMinute),
        end: localTime(day, endHour, endMinute)
    )
}

@MainActor
@Suite("Week step")
struct WeekStepTests {
    @Test func arrowsMoveAndModifiersResize() {
        #expect(WeekStep(key: .upArrow, modifiers: []) == .earlier)
        #expect(WeekStep(key: .downArrow, modifiers: []) == .later)
        #expect(WeekStep(key: .leftArrow, modifiers: []) == .previousDay)
        #expect(WeekStep(key: .rightArrow, modifiers: []) == .nextDay)
        #expect(WeekStep(key: .upArrow, modifiers: .shift) == .endEarlier)
        #expect(WeekStep(key: .downArrow, modifiers: .shift) == .endLater)
        #expect(WeekStep(key: .upArrow, modifiers: .option) == .startEarlier)
        #expect(WeekStep(key: .downArrow, modifiers: .option) == .startLater)
    }

    /// macOS reports arrow keys with extra flags, which must not change the meaning.
    @Test func otherModifiersAreIgnored() {
        #expect(WeekStep(key: .upArrow, modifiers: .numericPad) == .earlier)
        #expect(WeekStep(key: .downArrow, modifiers: [.shift, .numericPad]) == .endLater)
        #expect(WeekStep(key: .leftArrow, modifiers: .shift) == .previousDay)
    }

    @Test func otherKeysAreNotSteps() {
        for key: KeyEquivalent in [.return, .delete, .space, .escape, "a"] {
            #expect(WeekStep(key: key, modifiers: []) == nil)
        }
    }

    @Test func onlyTheEdgeStepsResize() {
        #expect(
            WeekStep.allCases.filter(\.isResize)
                == [.startEarlier, .startLater, .endEarlier, .endLater]
        )
    }

    @Test func everyStepHasItsOwnTitle() {
        let titles = WeekStep.allCases.map(\.title)
        #expect(Set(titles).count == WeekStep.allCases.count)
        #expect(titles.allSatisfy { !$0.isEmpty })
    }

    @Test func eachStepChangesAQuarterHourOrADay() {
        let lesson = span(9, 0, 10, 0)
        func after(_ step: WeekStep) -> DateInterval {
            step.apply(to: lesson, engine: engine)
        }
        #expect(after(.earlier) == span(8, 45, 9, 45))
        #expect(after(.later) == span(9, 15, 10, 15))
        #expect(after(.previousDay) == span(9, 0, 10, 0, day: 25))
        #expect(after(.nextDay) == span(9, 0, 10, 0, day: 27))
        #expect(after(.startEarlier) == span(8, 45, 10, 0))
        #expect(after(.startLater) == span(9, 15, 10, 0))
        #expect(after(.endEarlier) == span(9, 0, 9, 45))
        #expect(after(.endLater) == span(9, 0, 10, 15))
    }

    @Test func stepsStopAtTheDayAndAtTheMinimumLength() {
        let first = span(0, 0, 0, 15)
        #expect(WeekStep.earlier.apply(to: first, engine: engine) == first)
        #expect(WeekStep.startEarlier.apply(to: first, engine: engine) == first)
        #expect(WeekStep.startLater.apply(to: first, engine: engine) == first)
        #expect(WeekStep.endEarlier.apply(to: first, engine: engine) == first)

        let last = DateInterval(start: localTime(26, 23), end: localTime(27))
        #expect(WeekStep.later.apply(to: last, engine: engine) == last)
        #expect(WeekStep.endLater.apply(to: last, engine: engine) == last)
    }

    @Test func anOffGridBlockSnapsInTheDirectionOfTheStep() {
        let odd = span(9, 10, 10, 10)
        #expect(WeekStep.earlier.apply(to: odd, engine: engine) == span(9, 0, 10, 0))
        #expect(WeekStep.later.apply(to: odd, engine: engine) == span(9, 30, 10, 30))
        #expect(WeekStep.nextDay.apply(to: odd, engine: engine) == span(9, 10, 10, 10, day: 27))
    }
}
