import Foundation
import SwiftData

/// The values and relationships of a model about to be deleted. Related objects are held
/// by `id` because they may themselves be deleted and rebuilt before this is restored.
///
/// Every stored property and relationship of a model must be captured here.
@MainActor
protocol ModelSnapshot: Sendable {
    associatedtype Model: PersistentModel where Model.ID == UUID
    static var actionName: String { get }
    var id: UUID { get }
    init(_ model: Model)
    /// Reinserts the model. A relationship that has since been given a new value is left alone.
    func restore(into context: ModelContext) throws
}

extension ModelContext {
    func models<Model: PersistentModel>(
        _: Model.Type,
        ids: Set<UUID>
    ) throws -> [Model] where Model.ID == UUID {
        guard !ids.isEmpty else { return [] }
        return try fetch(FetchDescriptor<Model>()).filter { ids.contains($0.id) }
    }

    func model<Model: PersistentModel>(
        _ type: Model.Type,
        id: UUID?
    ) throws -> Model? where Model.ID == UUID {
        guard let id else { return nil }
        return try models(type, ids: [id]).first
    }
}

struct CategorySnapshot: ModelSnapshot {
    static let actionName = "Delete Category"

    let id: UUID
    let name: String
    let colorHex: String
    let symbol: String
    let sortOrder: Int
    let taskIDs: Set<UUID>
    let routineIDs: Set<UUID>
    let goalIDs: Set<UUID>

    init(_ category: Category) {
        id = category.id
        name = category.name
        colorHex = category.colorHex
        symbol = category.symbol
        sortOrder = category.sortOrder
        taskIDs = Set(category.tasks.map(\.id))
        routineIDs = Set(category.routines.map(\.id))
        goalIDs = Set(category.goals.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let category = Category(
            id: id, name: name, colorHex: colorHex, symbol: symbol, sortOrder: sortOrder
        )
        context.insert(category)
        for task in try context.models(TaskItem.self, ids: taskIDs) where task.category == nil {
            task.category = category
        }
        for routine in try context.models(RoutineBlock.self, ids: routineIDs)
        where routine.category == nil {
            routine.category = category
        }
        for goal in try context.models(Goal.self, ids: goalIDs) where goal.category == nil {
            goal.category = category
        }
    }
}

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

struct TaskSnapshot: ModelSnapshot {
    static let actionName = "Delete Task"

    let id: UUID
    let title: String
    let scheduledStart: Date?
    let scheduledEnd: Date?
    let deadline: Date?
    let completedAt: Date?
    let createdAt: Date
    let categoryID: UUID?
    let projectID: UUID?
    let routineID: UUID?
    let goalIDs: Set<UUID>

    init(_ task: TaskItem) {
        id = task.id
        title = task.title
        scheduledStart = task.scheduledStart
        scheduledEnd = task.scheduledEnd
        deadline = task.deadline
        completedAt = task.completedAt
        createdAt = task.createdAt
        categoryID = task.category?.id
        projectID = task.project?.id
        routineID = task.sourceRoutine?.id
        goalIDs = Set(task.goals.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let task = TaskItem(
            id: id, title: title, scheduledStart: scheduledStart, scheduledEnd: scheduledEnd,
            deadline: deadline, completedAt: completedAt, createdAt: createdAt
        )
        context.insert(task)
        task.category = try context.model(Category.self, id: categoryID)
        task.project = try context.model(Project.self, id: projectID)
        task.sourceRoutine = try context.model(RoutineBlock.self, id: routineID)
        task.goals = try context.models(Goal.self, ids: goalIDs)
    }
}

struct GoalSnapshot: ModelSnapshot {
    static let actionName = "Delete Goal"

    let id: UUID
    let title: String
    let period: GoalPeriod
    let periodStart: Date
    let target: Int
    let progress: Int
    let createdAt: Date
    let categoryID: UUID?
    let taskIDs: Set<UUID>

    init(_ goal: Goal) {
        id = goal.id
        title = goal.title
        period = goal.period
        periodStart = goal.periodStart
        target = goal.target
        progress = goal.progress
        createdAt = goal.createdAt
        categoryID = goal.category?.id
        taskIDs = Set(goal.linkedTasks.map(\.id))
    }

    func restore(into context: ModelContext) throws {
        let goal = Goal(
            id: id, title: title, period: period, periodStart: periodStart,
            target: target, progress: progress, createdAt: createdAt
        )
        context.insert(goal)
        goal.category = try context.model(Category.self, id: categoryID)
        goal.linkedTasks = try context.models(TaskItem.self, ids: taskIDs)
    }
}
