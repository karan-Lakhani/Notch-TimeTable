import Foundation
import SwiftData

struct ProjectSnapshot: ModelSnapshot {
    static let actionName = "Delete Project"

    let id: UUID
    let name: String
    let colorHex: String
    let deadline: Date?
    let notes: String
    let milestones: [MilestoneSnapshot]
    let taskIDs: Set<UUID>

    init(_ project: Project) {
        id = project.id
        name = project.name
        colorHex = project.colorHex
        deadline = project.deadline
        notes = project.notes
        milestones = project.milestones.map(MilestoneSnapshot.init)
        taskIDs = Set(project.tasks.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let project = Project(
            id: id, name: name, colorHex: colorHex, deadline: deadline, notes: notes
        )
        context.insert(project)
        for milestone in milestones {
            milestone.insert(into: context, project: project)
        }
        for task in try context.models(TaskItem.self, ids: taskIDs) where task.project == nil {
            task.project = project
        }
    }
}
