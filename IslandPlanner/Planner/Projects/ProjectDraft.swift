import Foundation

/// The editable values of a project.
struct ProjectDraft {
    var name = ""
    var colorHex = CategoryPalette.linkedIn.hex
    var hasDeadline = false
    var deadline: Date
    var notes = ""

    /// A new project. The deadline picker starts a week out, at the end of that day.
    init(calendar: Calendar, now: Date = .now) {
        let nextWeek = calendar.date(byAdding: .day, value: 7, to: now) ?? now
        deadline = calendar.date(bySettingHour: 23, minute: 59, second: 0, of: nextWeek) ?? nextWeek
    }

    init(_ project: Project, calendar: Calendar) {
        let defaults = ProjectDraft(calendar: calendar)
        name = project.name
        colorHex = project.colorHex
        hasDeadline = project.deadline != nil
        deadline = project.deadline ?? defaults.deadline
        notes = project.notes
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool {
        !trimmedName.isEmpty
    }

    func apply(to project: Project) {
        project.name = trimmedName
        project.colorHex = colorHex
        project.deadline = hasDeadline ? deadline : nil
        project.notes = notes
    }
}
