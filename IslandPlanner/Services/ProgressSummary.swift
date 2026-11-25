/// A count of finished units out of a total.
struct ProgressSummary: Equatable, Sendable {
    let completed: Int
    let total: Int

    /// 0 to 1, and 0 when there is nothing to do.
    var fraction: Double {
        total > 0 ? Double(completed) / Double(total) : 0
    }
}
