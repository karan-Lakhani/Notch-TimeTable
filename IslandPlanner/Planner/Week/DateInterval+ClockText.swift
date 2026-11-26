import Foundation

extension DateInterval {
    /// Start and end as clock times only. The range format adds dates once a span crosses
    /// midnight, which does not fit a block.
    func clockText(in calendar: Calendar) -> String {
        if calendar.isDate(start, inSameDayAs: end), end > start {
            return (start..<end).formatted(date: .omitted, time: .shortened)
        }
        let from = start.formatted(date: .omitted, time: .shortened)
        let to = end.formatted(date: .omitted, time: .shortened)
        return "\(from) – \(to)"
    }
}
