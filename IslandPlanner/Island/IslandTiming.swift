/// Delays and refresh rates of the Island. Animations live in `Motion`.
enum IslandTiming {
    static let expandDelay = Duration.milliseconds(100)
    static let collapseDelay = Duration.milliseconds(250)
    static let panelCollapseDelay = Duration.milliseconds(600)
    static let screenSettleDelay = Duration.milliseconds(500)
    /// Seconds between redraws of the time-left ring.
    static let ringStep = 5.0
}
