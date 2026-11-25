import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

/// A saved store with one of everything, all linked.
@MainActor
private struct Fixture {
    let container: ModelContainer
    let undoManager = UndoManager()
    var context: ModelContext { container.mainContext }

    static let deadline = Date(timeIntervalSince1970: 10_000)
    static let completed = Date(timeIntervalSince1970: 9_000)
    static let created = Date(timeIntervalSince1970: 1_000)

    init(groupsByEvent: Bool = false) throws {
        container = try makeEmptyContainer()
        // Without a run loop, event grouping would merge separate deletes into one.
        undoManager.groupsByEvent = groupsByEvent
        let context = container.mainContext

        let category = Category(name: "Job Hunt", colorHex: "#30D158", symbol: "briefcase", sortOrder: 3)
        let project = Project(
            name: "Portfolio", colorHex: "#0A84FF", deadline: Self.deadline, notes: "notes"
        )
        let routine = RoutineBlock(title: "Apply", weekdays: [2], startMinutes: 60, endMinutes: 120)
        let task = TaskItem(
            title: "CV", scheduledStart: Self.created, scheduledEnd: Self.completed,
            deadline: Self.deadline, completedAt: Self.completed, createdAt: Self.created
        )
        let other = TaskItem(title: "Letter")
        let goal = Goal(
            title: "Apply to 5", period: .month, periodStart: Self.created,
            target: 5, progress: 2, createdAt: Self.created
        )
        let first = Milestone(title: "Draft", dueDate: Self.deadline, isDone: true, createdAt: Self.created)
        let second = Milestone(title: "Publish", createdAt: Self.completed)
        context.insert(category)
        context.insert(project)
        context.insert(routine)
        context.insert(task)
        context.insert(other)
        context.insert(goal)
        context.insert(first)
        context.insert(second)

        routine.category = category
        task.category = category
        task.project = project
        task.sourceRoutine = routine
        other.category = category
        other.project = project
        goal.category = category
        goal.linkedTasks = [task, other]
        first.project = project
        second.project = project
        try context.save()
    }

    /// Everything in the store as saved, with relationships, in a stable order.
    func savedState() throws -> [String] {
        let reader = ModelContext(container)
        func all<Model: PersistentModel>(_: Model.Type) throws -> [Model] {
            try reader.fetch(FetchDescriptor<Model>())
        }
        func names(_ values: [String]) -> String { values.sorted().joined(separator: ",") }

        var lines: [String] = []
        for c in try all(Category.self) {
            lines.append(
                "category \(c.id) \(c.name) \(c.colorHex) \(c.symbol) \(c.sortOrder) "
                    + "tasks[\(names(c.tasks.map(\.title)))] "
                    + "routines[\(names(c.routines.map(\.title)))] "
                    + "goals[\(names(c.goals.map(\.title)))]"
            )
        }
        for p in try all(Project.self) {
            lines.append(
                "project \(p.id) \(p.name) \(p.colorHex) \(String(describing: p.deadline)) \(p.notes) "
                    + "milestones[\(names(p.milestones.map(\.title)))] tasks[\(names(p.tasks.map(\.title)))]"
            )
        }
        for m in try all(Milestone.self) {
            lines.append(
                "milestone \(m.id) \(m.title) \(String(describing: m.dueDate)) \(m.isDone) "
                    + "\(m.createdAt) project=\(m.project?.name ?? "-")"
            )
        }
        for t in try all(TaskItem.self) {
            lines.append(
                "task \(t.id) \(t.title) \(String(describing: t.scheduledStart)) "
                    + "\(String(describing: t.scheduledEnd)) \(String(describing: t.deadline)) "
                    + "\(t.isDone) \(String(describing: t.completedAt)) \(t.createdAt) "
                    + "category=\(t.category?.name ?? "-") project=\(t.project?.name ?? "-") "
                    + "routine=\(t.sourceRoutine?.title ?? "-") goals[\(names(t.goals.map(\.title)))]"
            )
        }
        for g in try all(Goal.self) {
            lines.append(
                "goal \(g.id) \(g.title) \(g.period) \(g.periodStart) \(g.target) \(g.progress) "
                    + "\(g.createdAt) category=\(g.category?.name ?? "-") "
                    + "tasks[\(names(g.linkedTasks.map(\.title)))]"
            )
        }
        for r in try all(RoutineBlock.self) {
            lines.append(
                "routine \(r.id) \(r.title) category=\(r.category?.name ?? "-") "
                    + "tasks[\(names(r.generatedTasks.map(\.title)))]"
            )
        }
        return withExtendedLifetime(reader) { lines.sorted() }
    }

    func only<Model: PersistentModel>(_: Model.Type, where match: (Model) -> Bool = { _ in true }) throws -> Model {
        try #require(try context.fetch(FetchDescriptor<Model>()).first(where: match))
    }

    func count<Model: PersistentModel>(_: Model.Type) throws -> Int {
        try ModelContext(container).fetchCount(FetchDescriptor<Model>())
    }

    func delete(_ kind: Kind) throws {
        switch kind {
        case .category:
            try DeletionService.delete(only(Category.self), in: context, undoManager: undoManager)
        case .project:
            try DeletionService.delete(only(Project.self), in: context, undoManager: undoManager)
        case .milestone:
            try DeletionService.delete(
                only(Milestone.self) { $0.title == "Draft" }, in: context, undoManager: undoManager)
        case .task:
            try DeletionService.delete(
                only(TaskItem.self) { $0.title == "CV" }, in: context, undoManager: undoManager)
        case .goal:
            try DeletionService.delete(only(Goal.self), in: context, undoManager: undoManager)
        }
    }
}

private enum Kind: String, CaseIterable, Sendable {
    case category, project, milestone, task, goal
}

@MainActor
@Suite("Deletion with undo")
struct DeletionServiceTests {
    @Test(arguments: Kind.allCases)
    private func undoRestoresValuesAndRelationshipsAfterASave(kind: Kind) throws {
        let fixture = try Fixture()
        let original = try fixture.savedState()

        try fixture.delete(kind)
        let deleted = try fixture.savedState()
        #expect(deleted != original)
        #expect(!fixture.context.hasChanges)
        #expect(fixture.undoManager.undoActionName == "Delete \(kind.rawValue.capitalized)")

        fixture.undoManager.undo()
        #expect(try fixture.savedState() == original)

        fixture.undoManager.redo()
        #expect(try fixture.savedState() == deleted)

        fixture.undoManager.undo()
        #expect(try fixture.savedState() == original)
    }

    /// `NSWindow`'s undo manager groups by event.
    @Test(arguments: Kind.allCases)
    private func undoWorksWithAnEventGroupingManager(kind: Kind) throws {
        let fixture = try Fixture(groupsByEvent: true)
        let original = try fixture.savedState()

        try fixture.delete(kind)
        fixture.undoManager.undo()

        #expect(try fixture.savedState() == original)
    }

    @Test func deletingAProjectRemovesItsMilestonesButNoTasks() throws {
        let fixture = try Fixture()
        try fixture.delete(.project)

        #expect(try fixture.count(Project.self) == 0)
        #expect(try fixture.count(Milestone.self) == 0)
        #expect(try fixture.count(TaskItem.self) == 2)
    }

    @Test func deletingACategoryDeletesNothingElse() throws {
        let fixture = try Fixture()
        try fixture.delete(.category)

        #expect(try fixture.count(Category.self) == 0)
        #expect(try fixture.count(TaskItem.self) == 2)
        #expect(try fixture.count(Goal.self) == 1)
        #expect(try fixture.count(RoutineBlock.self) == 1)
    }

    /// Each order leaves one snapshot pointing at an object that is rebuilt later.
    @Test(arguments: [
        [Kind.task, .category, .project, .goal],
        [Kind.goal, .project, .category, .task],
        [Kind.milestone, .project, .task, .category],
    ])
    private func stackedDeletesUnwindCompletely(order: [Kind]) throws {
        let fixture = try Fixture()
        let original = try fixture.savedState()

        for kind in order {
            try fixture.delete(kind)
        }
        let deleted = try fixture.savedState()
        for _ in order {
            fixture.undoManager.undo()
        }
        #expect(try fixture.savedState() == original)
        #expect(!fixture.undoManager.canUndo)

        for _ in order {
            fixture.undoManager.redo()
        }
        #expect(try fixture.savedState() == deleted)
        for _ in order {
            fixture.undoManager.undo()
        }
        #expect(try fixture.savedState() == original)
    }

    @Test func undoKeepsAReassignmentMadeAfterTheDelete() throws {
        let fixture = try Fixture()
        try fixture.delete(.category)

        let replacement = Category(name: "New", colorHex: "#BF5AF2", symbol: "person")
        fixture.context.insert(replacement)
        let task = try fixture.only(TaskItem.self) { $0.title == "CV" }
        task.category = replacement
        try fixture.context.save()
        fixture.undoManager.undo()

        #expect(task.category?.name == "New")
        let other = try fixture.only(TaskItem.self) { $0.title == "Letter" }
        #expect(other.category?.name == "Job Hunt")
    }

    @Test func redoKeepsAnEditMadeAfterTheUndo() throws {
        let fixture = try Fixture()
        try fixture.delete(.task)
        fixture.undoManager.undo()
        try fixture.only(TaskItem.self) { $0.title == "CV" }.title = "Resume"
        try fixture.context.save()

        fixture.undoManager.redo()
        fixture.undoManager.undo()

        #expect(try fixture.only(TaskItem.self) { $0.title == "Resume" }.project?.name == "Portfolio")
    }

    @Test func deleteSavesEditsThatWerePending() throws {
        let fixture = try Fixture()
        try fixture.only(TaskItem.self) { $0.title == "Letter" }.title = "Cover letter"

        try fixture.delete(.goal)

        #expect(try fixture.savedState().contains { $0.contains("Cover letter") })
    }

    @Test func deletingWithoutAnUndoManagerStillDeletes() throws {
        let fixture = try Fixture()
        try DeletionService.delete(fixture.only(Goal.self), in: fixture.context, undoManager: nil)
        #expect(try fixture.count(Goal.self) == 0)
    }
}
