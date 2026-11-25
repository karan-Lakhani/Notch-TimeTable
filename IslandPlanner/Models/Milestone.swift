import Foundation
import SwiftData

@Model
final class Milestone {
    var id: UUID = UUID()
    var title: String = ""
    var dueDate: Date?
    var isDone: Bool = false
    /// Relationship arrays are unordered, so lists sort on this.
    var createdAt: Date = Date.now
    var project: Project?

    init(
        id: UUID = UUID(),
        title: String,
        dueDate: Date? = nil,
        isDone: Bool = false,
        createdAt: Date = .now,
        project: Project? = nil
    ) {
        self.id = id
        self.title = title
        self.dueDate = dueDate
        self.isDone = isDone
        self.createdAt = createdAt
        self.project = project
    }
}
