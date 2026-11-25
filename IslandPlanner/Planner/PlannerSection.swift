/// The Planner window's sidebar entries, in the order listed in CLAUDE.md §1.
enum PlannerSection: CaseIterable, Identifiable {
    case today
    case week
    case routines
    case projects
    case goals
    case categories
    case review
    case settings

    var id: Self { self }

    var title: String {
        switch self {
        case .today: "Today"
        case .week: "Week"
        case .routines: "Routines"
        case .projects: "Projects"
        case .goals: "Goals"
        case .categories: "Categories"
        case .review: "Review"
        case .settings: "Settings"
        }
    }

    var symbol: String {
        switch self {
        case .today: "sun.max"
        case .week: "calendar"
        case .routines: "repeat"
        case .projects: "folder"
        case .goals: "target"
        case .categories: "tag"
        case .review: "chart.bar"
        case .settings: "gearshape"
        }
    }

    var emptyMessage: String {
        switch self {
        case .today: "Nothing scheduled for today."
        case .week: "No blocks this week."
        case .routines: "No routines yet."
        case .projects: "No projects yet."
        case .goals: "No goals yet."
        case .categories: "No categories yet."
        case .review: "Nothing to review yet."
        case .settings: "No settings available yet."
        }
    }
}
