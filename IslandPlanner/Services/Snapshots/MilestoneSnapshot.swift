import Foundation
import SwiftData

struct MilestoneSnapshot: ModelSnapshot {
    static let actionName = "Delete Milestone"

    let id: UUID
    let title: String
    let dueDate: Date?
    let isDone: Bool
    let createdAt: Date
    let projectID: UUID?

    init(_ milestone: Milestone) {
        id = milestone.id
        title = milestone.title
        dueDate = milestone.dueDate
        isDone = milestone.isDone
        createdAt = milestone.createdAt
        projectID = milestone.project?.id
    }

    func restore(into context: ModelContext) throws {
        insert(into: context, project: try context.model(Project.self, id: projectID))
    }

    func insert(into context: ModelContext, project: Project?) {
        let milestone = Milestone(
            id: id, title: title, dueDate: dueDate, isDone: isDone, createdAt: createdAt
        )
        context.insert(milestone)
        milestone.project = project
    }
}
