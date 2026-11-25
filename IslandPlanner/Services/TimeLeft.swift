import Foundation

/// What remains of the block that is running.
struct TimeLeft: Equatable, Sendable {
    let seconds: TimeInterval
    /// 1 as the block starts, falling towards 0 at its end.
    let fractionRemaining: Double
}
