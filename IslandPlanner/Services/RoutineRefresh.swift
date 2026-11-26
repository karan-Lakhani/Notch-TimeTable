/// What one `RoutineService.refresh` changed. All zero when everything already matched.
struct RoutineRefresh: Equatable, Sendable {
    var added = 0
    var updated = 0
    var removed = 0
}
