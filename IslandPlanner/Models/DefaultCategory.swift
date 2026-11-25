/// The categories a new store starts with (CLAUDE.md §1 and §5), in sidebar order.
struct DefaultCategory: Sendable {
    let name: String
    let color: CategoryPalette
    let symbol: String

    static let all: [DefaultCategory] = [
        DefaultCategory(name: "Coursework", color: .coursework, symbol: "graduationcap"),
        DefaultCategory(name: "Job Hunt", color: .jobHunt, symbol: "briefcase"),
        DefaultCategory(name: "LinkedIn Content", color: .linkedIn, symbol: "text.bubble"),
        DefaultCategory(name: "Client Work", color: .clientWork, symbol: "person.2"),
        DefaultCategory(name: "Health", color: .health, symbol: "heart"),
        DefaultCategory(name: "Personal", color: .personal, symbol: "person"),
    ]
}
