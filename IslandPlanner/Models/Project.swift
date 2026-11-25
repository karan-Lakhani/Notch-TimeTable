import Foundation
import SwiftData

@Model
final class Project {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = ""
    var deadline: Date?
    var notes: String = ""

    /// Milestones belong to the project and are deleted with it. Unordered.
    @Relationship(deleteRule: .cascade, inverse: \Milestone.project)
    var milestones: [Milestone] = []
    /// Tasks outlive the project. Unordered.
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.project)
    var tasks: [TaskItem] = []

    init(
        id: UUID = UUID(),
        name: String,
        colorHex: String,
        deadline: Date? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.deadline = deadline
        self.notes = notes
    }
}
