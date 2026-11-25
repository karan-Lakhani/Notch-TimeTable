/// The tabs of the Island panel.
enum IslandTab: CaseIterable, Identifiable {
    case today
    case week
    case goals

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "Today"
        case .week: "This Week"
        case .goals: "Goals"
        }
    }
}
