import Foundation

/// The editable values of a milestone.
struct MilestoneDraft {
    var title: String
    var hasDueDate: Bool
    var dueDate: Date

    init(_ milestone: Milestone, now: Date = .now) {
        title = milestone.title
        hasDueDate = milestone.dueDate != nil
        dueDate = milestone.dueDate ?? now
    }

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool {
        !trimmedTitle.isEmpty
    }

    func apply(to milestone: Milestone) {
        milestone.title = trimmedTitle
        milestone.dueDate = hasDueDate ? dueDate : nil
    }
}
