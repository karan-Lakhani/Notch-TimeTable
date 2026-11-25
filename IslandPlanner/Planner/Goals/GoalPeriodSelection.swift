import Foundation

/// Which week or month the Goals screen shows. Each period remembers its own position.
struct GoalPeriodSelection: Equatable {
    var period = GoalPeriod.week
    private var weekOffset = 0
    private var monthOffset = 0

    /// Periods away from the current one.
    var offset: Int {
        get { period == .week ? weekOffset : monthOffset }
        set {
            switch period {
            case .week: weekOffset = newValue
            case .month: monthOffset = newValue
            }
        }
    }

    private var component: Calendar.Component {
        period == .week ? .weekOfYear : .month
    }

    /// Midnight starting the shown period.
    func start(engine: ScheduleEngine, now: Date) -> Date {
        let current = engine.periodStart(for: period, containing: now)
        return engine.calendar.date(byAdding: component, value: offset, to: current) ?? current
    }

    /// A date inside the shown period: now for the current one, otherwise its start, so
    /// that today's weekday never decides which month another week belongs to.
    func anchor(engine: ScheduleEngine, now: Date) -> Date {
        offset == 0 ? now : start(engine: engine, now: now)
    }

    func label(engine: ScheduleEngine, now: Date) -> String {
        let start = start(engine: engine, now: now)
        guard period == .week else {
            return start.formatted(.dateTime.month(.wide).year())
        }
        let lastDay = engine.calendar.date(byAdding: .day, value: 6, to: start) ?? start
        return (start..<lastDay).formatted(date: .abbreviated, time: .omitted)
    }

    /// Moves to the week or month that contains `date`.
    mutating func show(
        _ newPeriod: GoalPeriod,
        containing date: Date,
        engine: ScheduleEngine,
        now: Date
    ) {
        period = newPeriod
        let current = engine.periodStart(for: newPeriod, containing: now)
        let wanted = engine.periodStart(for: newPeriod, containing: date)
        let distance = engine.calendar.dateComponents([component], from: current, to: wanted)
        offset = distance.value(for: component) ?? 0
    }
}
