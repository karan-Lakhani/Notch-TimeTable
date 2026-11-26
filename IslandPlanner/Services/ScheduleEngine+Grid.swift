import Foundation

/// Week grid layout and drag arithmetic.
///
/// - A block crossing midnight appears on every day it touches, clipped to that day. Moving
///   or resizing any piece acts on the whole block.
/// - A block ending exactly at midnight appears only on the day it started.
/// - A task with a start and no later end is drawn `GridRules.openEndedMinutes` long,
///   stopping at midnight. Moving it should write only the start; resizing it writes both.
/// - A task with no start is not on the grid.
///
/// Drags are given as offsets in minutes (and whole days) from where they began, so the
/// view converts points to minutes as `points / columnHeight * 1440`.
extension ScheduleEngine {
    /// The span a task occupies on the grid. Pass it to `movedSpan` and `resizedSpan`.
    func gridSpan(for task: TaskItem) -> DateInterval? {
        guard let start = task.scheduledStart else { return nil }
        if let end = task.scheduledEnd, end > start {
            return DateInterval(start: start, end: end)
        }
        // The default length stops at midnight: there is no real end to carry over.
        let midnight = interval(of: .day, containing: start).end
        let end = min(start.addingTimeInterval(seconds(GridRules.openEndedMinutes)), midnight)
        return DateInterval(start: start, end: end)
    }

    /// The blocks in one day's column, ordered by start, with side-by-side columns assigned.
    func gridBlocks(for tasks: [TaskItem], on day: Date) -> [GridBlock] {
        let bounds = interval(of: .day, containing: day)
        let pieces = tasks.compactMap { gridPiece(for: $0, in: bounds) }.sorted {
            // Longer first among equal starts, so it takes the left column.
            ($0.start, $1.end, $0.task.createdAt, $0.task.id.uuidString)
                < ($1.start, $0.end, $1.task.createdAt, $1.task.id.uuidString)
        }

        var blocks: [GridBlock] = []
        var cluster: [(piece: GridPiece, column: Int)] = []
        var columnEnds: [Int] = []
        func closeCluster() {
            blocks += cluster.map { entry in
                GridBlock(
                    task: entry.piece.task,
                    startMinute: entry.piece.start,
                    endMinute: entry.piece.end,
                    column: entry.column,
                    columnCount: columnEnds.count,
                    continuesBefore: entry.piece.continuesBefore,
                    continuesAfter: entry.piece.continuesAfter,
                    hasEnd: entry.piece.hasEnd
                )
            }
            cluster = []
            columnEnds = []
        }
        for piece in pieces {
            // Blocks that only touch do not overlap.
            if let latest = columnEnds.max(), piece.start >= latest { closeCluster() }
            let column = columnEnds.firstIndex { $0 <= piece.start } ?? columnEnds.count
            if column == columnEnds.count {
                columnEnds.append(piece.end)
            } else {
                columnEnds[column] = piece.end
            }
            cluster.append((piece, column))
        }
        closeCluster()
        return blocks
    }

    /// The nearest quarter hour, within the day.
    func snappedMinute(_ minute: Double) -> Int {
        let steps = (minute / Double(GridRules.snapMinutes)).rounded()
        let snapped = steps * Double(GridRules.snapMinutes)
        return Int(min(max(snapped, 0), Double(Self.minutesPerDay)))
    }

    /// The block made by dragging over empty space, in either direction. Both ends snap;
    /// it is at least `GridRules.minimumMinutes` long and stays within `day`.
    func newBlockSpan(on day: Date, fromMinute: Double, toMinute: Double) -> DateInterval {
        let first = snappedMinute(min(fromMinute, toMinute))
        let last = snappedMinute(max(fromMinute, toMinute))
        let start = min(first, Self.minutesPerDay - GridRules.minimumMinutes)
        let end = min(max(last, start + GridRules.minimumMinutes), Self.minutesPerDay)
        return DateInterval(start: date(atMinute: start, of: day), end: date(atMinute: end, of: day))
    }

    /// `span` dragged by whole days and by minutes, keeping its length. The new start snaps
    /// to a quarter hour unless the vertical drag is under half a step, which keeps the time.
    /// A block within one day stays within one day; one that already crossed midnight may
    /// still cross it, but its start stays on the target day. The time of day never changes
    /// against the drag, nor on a move to another day alone.
    func movedSpan(_ span: DateInterval, byDays days: Int, minutes: Double) -> DateInterval {
        let movesInTime = isStep(minutes)
        guard days != 0 || movesInTime else { return span }
        let startDay = calendar.startOfDay(for: span.start)
        guard let day = calendar.date(byAdding: .day, value: days, to: startDay) else { return span }

        let original = minute(of: span.start, onDay: startDay)
        let wanted = movesInTime ? snappedMinute(Double(original) + minutes) : original
        let withinOneDay = span.end <= interval(of: .day, containing: span.start).end
        let room = withinOneDay
            ? Self.minutesPerDay - Int((span.duration / 60).rounded(.up))
            : Self.minutesPerDay - GridRules.minimumMinutes
        // A block already starting below that limit must not be pulled up to it.
        let target = min(max(wanted, 0), max(room, original))
        if days == 0, target == original { return span }
        return DateInterval(start: date(atMinute: target, of: day), duration: span.duration)
    }

    /// `span` with one edge dragged by `minutes`. The edge snaps to a quarter hour, stays
    /// on the day it is on, and leaves at least `GridRules.minimumMinutes` where the day
    /// has room. It never moves against the drag, so a block already shorter than that keeps
    /// its length when dragged inwards. An end at midnight counts as the end of the day before.
    func resizedSpan(_ span: DateInterval, edge: GridEdge, byMinutes minutes: Double) -> DateInterval {
        guard isStep(minutes) else { return span }
        let minimum = seconds(GridRules.minimumMinutes)
        switch edge {
        case .start:
            let day = calendar.startOfDay(for: span.start)
            let wanted = snappedMinute(Double(minute(of: span.start, onDay: day)) + minutes)
            let moved = date(
                atMinute: min(wanted, Self.minutesPerDay - GridRules.minimumMinutes), of: day
            )
            let limited = max(min(moved, span.end.addingTimeInterval(-minimum)), day)
            let start = held(limited, from: span.start, draggedBy: minutes)
            return DateInterval(start: start, end: span.end)
        case .end:
            let day = calendar.startOfDay(for: span.end.addingTimeInterval(-1))
            let wanted = snappedMinute(Double(minute(of: span.end, onDay: day)) + minutes)
            let moved = date(atMinute: wanted, of: day)
            let midnight = interval(of: .day, containing: day).end
            let limited = min(max(moved, span.start.addingTimeInterval(minimum)), midnight)
            let end = held(limited, from: span.end, draggedBy: minutes)
            return DateInterval(start: span.start, end: end)
        }
    }

    private func gridPiece(for task: TaskItem, in day: DateInterval) -> GridPiece? {
        guard let span = gridSpan(for: task), span.start < day.end, span.end > day.start
        else { return nil }
        let hasEnd = task.scheduledEnd.map { $0 > span.start } ?? false
        let continuesBefore = span.start < day.start

        var start = minute(of: span.start, onDay: day.start)
        var end = minute(of: span.end, onDay: day.start)
        // Very short pieces are drawn at the minimum, so they can be seen and clicked.
        end = max(end, min(start + GridRules.minimumMinutes, Self.minutesPerDay))
        start = min(start, end - GridRules.minimumMinutes)
        return GridPiece(
            task: task,
            start: start,
            end: end,
            continuesBefore: continuesBefore,
            continuesAfter: span.end > day.end,
            hasEnd: hasEnd
        )
    }

    /// `proposed`, unless the limits put it on the other side of `edge` from the drag.
    private func held(_ proposed: Date, from edge: Date, draggedBy minutes: Double) -> Date {
        minutes > 0 ? max(proposed, edge) : min(proposed, edge)
    }

    /// Whether a drag is far enough to move by at least one snap step.
    private func isStep(_ minutes: Double) -> Bool {
        (minutes / Double(GridRules.snapMinutes)).rounded() != 0
    }

    private func seconds(_ minutes: Int) -> TimeInterval {
        TimeInterval(minutes * 60)
    }
}
