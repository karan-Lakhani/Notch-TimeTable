import Foundation

/// What routines call for. `RoutineService` turns it into tasks.
extension ScheduleEngine {
    /// The blocks the routines want in the week containing `date` that have not ended by
    /// `now` and are not in `materialised`, in time order. Passing back the keys of what
    /// has already been created makes this idempotent.
    func generateWeek(
        from routines: [RoutineBlock],
        containing date: Date,
        now: Date,
        skipping materialised: Set<OccurrenceKey> = []
    ) -> [PlannedBlock] {
        let week = interval(of: .weekOfYear, containing: date)
        return (0..<7)
            .compactMap { calendar.date(byAdding: .day, value: $0, to: week.start) }
            .flatMap { day in routines.compactMap { plannedBlock(for: $0, on: day) } }
            .filter { $0.end > now && !materialised.contains($0.key) }
            .sorted {
                ($0.start, $0.end, $0.key.routineID.uuidString)
                    < ($1.start, $1.end, $1.key.routineID.uuidString)
            }
    }

    /// Nil if the routine is inactive, does not fall on that weekday, or has unusable times.
    /// An end at or before the start (other than equal to it) is on the following day.
    func plannedBlock(for routine: RoutineBlock, on day: Date) -> PlannedBlock? {
        let start = routine.startMinutes
        let end = routine.endMinutes
        guard routine.isActive,
              routine.weekdays.contains(calendar.component(.weekday, from: day)),
              (0..<Self.minutesPerDay).contains(start),
              (0...Self.minutesPerDay).contains(end),
              start != end,
              let endDay = calendar.date(byAdding: .day, value: end < start ? 1 : 0, to: day)
        else { return nil }
        let startDate = date(atMinute: start, of: day)
        let endDate = date(atMinute: end, of: endDay)
        guard endDate > startDate else { return nil }
        return PlannedBlock(
            key: OccurrenceKey(routineID: routine.id, day: dayKey(for: day)),
            // Trimmed as the task editor trims, so saving it unchanged is not a change.
            title: routine.title.trimmingCharacters(in: .whitespacesAndNewlines),
            categoryID: routine.category?.id,
            start: startDate,
            end: endDate
        )
    }

    /// The local day as yyyymmdd. Always Gregorian, whatever calendar the system uses.
    func dayKey(for date: Date) -> Int {
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        return (parts.year ?? 0) * 10_000 + (parts.month ?? 0) * 100 + (parts.day ?? 0)
    }

    /// Midnight starting the day named by a `dayKey`.
    func day(forKey key: Int) -> Date? {
        let noon = DateComponents(year: key / 10_000, month: key / 100 % 100, day: key % 100, hour: 12)
        return gregorian.date(from: noon).map { gregorian.startOfDay(for: $0) }
    }

    private var gregorian: Calendar {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        return gregorian
    }
}
