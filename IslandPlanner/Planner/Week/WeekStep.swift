import SwiftUI

/// The moves and resizes available without dragging, from the keyboard, the context menu
/// and VoiceOver.
enum WeekStep: CaseIterable {
    case earlier
    case later
    case previousDay
    case nextDay
    case startEarlier
    case startLater
    case endEarlier
    case endLater

    var title: String {
        let minutes = GridRules.snapMinutes
        return switch self {
        case .earlier: "Move \(minutes) Minutes Earlier"
        case .later: "Move \(minutes) Minutes Later"
        case .previousDay: "Move to Previous Day"
        case .nextDay: "Move to Next Day"
        case .startEarlier: "Start \(minutes) Minutes Earlier"
        case .startLater: "Start \(minutes) Minutes Later"
        case .endEarlier: "End \(minutes) Minutes Earlier"
        case .endLater: "End \(minutes) Minutes Later"
        }
    }

    var isResize: Bool {
        switch self {
        case .earlier, .later, .previousDay, .nextDay: false
        case .startEarlier, .startLater, .endEarlier, .endLater: true
        }
    }

    /// Arrows move; Shift changes the end and Option the start.
    init?(key: KeyEquivalent, modifiers: EventModifiers) {
        let isEnd = modifiers.contains(.shift)
        let isStart = modifiers.contains(.option)
        switch key {
        case .upArrow: self = isEnd ? .endEarlier : isStart ? .startEarlier : .earlier
        case .downArrow: self = isEnd ? .endLater : isStart ? .startLater : .later
        case .leftArrow: self = .previousDay
        case .rightArrow: self = .nextDay
        default: return nil
        }
    }

    /// `span` after this step, snapped as a drag would be.
    func apply(to span: DateInterval, engine: ScheduleEngine) -> DateInterval {
        let step = Double(GridRules.snapMinutes)
        return switch self {
        case .earlier: engine.movedSpan(span, byDays: 0, minutes: -step)
        case .later: engine.movedSpan(span, byDays: 0, minutes: step)
        case .previousDay: engine.movedSpan(span, byDays: -1, minutes: 0)
        case .nextDay: engine.movedSpan(span, byDays: 1, minutes: 0)
        case .startEarlier: engine.resizedSpan(span, edge: .start, byMinutes: -step)
        case .startLater: engine.resizedSpan(span, edge: .start, byMinutes: step)
        case .endEarlier: engine.resizedSpan(span, edge: .end, byMinutes: -step)
        case .endLater: engine.resizedSpan(span, edge: .end, byMinutes: step)
        }
    }
}
