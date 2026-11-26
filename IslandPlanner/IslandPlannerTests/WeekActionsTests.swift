import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

@MainActor
@Suite("Week actions")
struct WeekActionsTests {
    private func makeActions(_ store: RoutineTestStore) -> WeekActions {
        WeekActions(context: store.context, engine: store.engine, undoManager: store.undoManager)
    }

    private func insert(
        _ store: RoutineTestStore,
        from start: Date,
        to end: Date?,
        title: String = "Study"
    ) throws -> TaskItem {
        let task = TaskItem(title: title, scheduledStart: start, scheduledEnd: end)
        store.context.insert(task)
        try store.context.save()
        return task
    }

    /// The saved start and end, read through a new context.
    private func saved(_ store: RoutineTestStore, _ id: UUID) throws -> [Date?] {
        let reader = ModelContext(store.container)
        let task = try reader.model(TaskItem.self, id: id)
        return withExtendedLifetime(reader) { [task?.scheduledStart, task?.scheduledEnd] }
    }

    private func span(_ startHour: Int, _ endHour: Int, day: Int = 27) -> DateInterval {
        DateInterval(start: localTime(day, startHour), end: localTime(day, endHour))
    }

    @Test(arguments: [false, true])
    func placingABlockWritesBothEnds(isResize: Bool) throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(27, 9), to: localTime(27, 10))

        makeActions(store).place(span(14, 16, day: 28), taskID: task.id, isResize: isResize)

        #expect(try saved(store, task.id) == [localTime(28, 14), localTime(28, 16)])
    }

    @Test func movingABlockWithNoEndWritesOnlyItsStart() throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(27, 9), to: nil)

        makeActions(store).place(span(11, 12), taskID: task.id, isResize: false)

        #expect(try saved(store, task.id) == [localTime(27, 11), nil])
    }

    @Test func resizingABlockWithNoEndGivesItBoth() throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(27, 9), to: nil)

        makeActions(store).place(span(9, 11), taskID: task.id, isResize: true)

        #expect(try saved(store, task.id) == [localTime(27, 9), localTime(27, 11)])
    }

    @Test func placingABlockWhereItIsWritesNothing() throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(27, 9), to: nil)
        let current = try #require(store.engine.gridSpan(for: task))

        makeActions(store).place(current, taskID: task.id, isResize: true)

        #expect(try saved(store, task.id) == [localTime(27, 9), nil])
        #expect(!store.context.hasChanges)
    }

    @Test func aStepSavesAndReportsTheNewStart() throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(29, 9), to: localTime(29, 10))
        let actions = makeActions(store)

        #expect(actions.perform(.nextDay, taskID: task.id) == localTime(30, 9))
        #expect(try saved(store, task.id) == [localTime(30, 9), localTime(30, 10)])
        #expect(actions.perform(.endLater, taskID: task.id) == localTime(30, 9))
        #expect(try saved(store, task.id) == [localTime(30, 9), localTime(30, 10, 15)])
    }

    @Test func stepsTreatABlockWithNoEndAsDragsDo() throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(27, 9), to: nil)
        let actions = makeActions(store)

        _ = actions.perform(.later, taskID: task.id)
        #expect(try saved(store, task.id) == [localTime(27, 9, 15), nil])

        _ = actions.perform(.endLater, taskID: task.id)
        #expect(try saved(store, task.id) == [localTime(27, 9, 15), localTime(27, 10)])
    }

    @Test func aDuplicateIsAnOpenOrdinaryCopy() throws {
        let store = try RoutineTestStore()
        let category = try store.category("Health")
        let project = Project(name: "Marathon", colorHex: "#FF375F")
        let goal = Goal(title: "Train", period: .week, periodStart: localTime(23), target: 3)
        let original = TaskItem(
            title: "Run", scheduledStart: localTime(27, 7), scheduledEnd: localTime(27, 8),
            deadline: localTime(28), completedAt: localTime(27, 8)
        )
        store.context.insert(project)
        store.context.insert(goal)
        store.context.insert(original)
        original.category = category
        original.project = project
        goal.linkedTasks = [original]
        try store.context.save()

        makeActions(store).duplicate(taskID: original.id)

        let copy = try #require(try store.tasks().first { $0.id != original.id })
        #expect(try store.tasks().count == 2)
        #expect(copy.title == "Run")
        #expect(copy.scheduledStart == original.scheduledStart)
        #expect(copy.scheduledEnd == original.scheduledEnd)
        #expect(copy.deadline == original.deadline)
        #expect(copy.category?.id == category.id)
        #expect(copy.project?.id == project.id)
        #expect(!copy.isDone)
        #expect(copy.completedAt == nil)
        #expect(copy.goals.isEmpty)
        #expect(goal.linkedTasks.map(\.id) == [original.id])
        #expect(original.isDone)
        #expect(!store.context.hasChanges)
    }

    @Test func aDuplicatedRoutineBlockIsNotTheRoutines() throws {
        let store = try RoutineTestStore()
        let routine = try store.routine("Gym", on: [6], from: 7, to: 8)
        try store.refresh()
        let original = try #require(try store.task(on: 27))

        makeActions(store).duplicate(taskID: original.id)
        let copy = try #require(try store.tasks().first {
            $0.id != original.id && $0.scheduledStart == original.scheduledStart
        })
        #expect(copy.sourceRoutine == nil)

        routine.isActive = false
        #expect(try store.refresh() == RoutineRefresh(removed: 2))
        #expect(try store.tasks().map(\.id) == [copy.id])
    }

    @Test func aSteppedRoutineBlockIsLeftAloneByTheRoutine() throws {
        let store = try RoutineTestStore()
        let routine = try store.routine("Gym", on: [6], from: 7, to: 8)
        try store.refresh()
        let task = try #require(try store.task(on: 27))

        _ = makeActions(store).perform(.nextDay, taskID: task.id)
        routine.title = "Swim"

        #expect(try store.refresh() == RoutineRefresh(updated: 1))
        #expect(try store.blocks() == ["Gym 28.11 07:00-08:00", "Swim 4.12 07:00-08:00"])
    }

    @Test func deletingGoesThroughUndo() throws {
        let store = try RoutineTestStore()
        try store.routine("Gym", on: [6], from: 7, to: 8)
        try store.refresh()
        let id = try #require(try store.task(on: 27)).id
        let original = try store.savedState()

        makeActions(store).delete(taskID: id)
        #expect(try store.tasks().count == 1)
        #expect(try store.refresh() == RoutineRefresh())
        #expect(store.undoManager.undoActionName == "Delete Task")

        store.undoManager.undo()
        #expect(try store.savedState() == original)
    }

    @Test func togglingDoneSavesAndCountsTowardGoals() throws {
        let store = try RoutineTestStore()
        let task = try insert(store, from: localTime(27, 9), to: localTime(27, 10))
        let goal = Goal(title: "Study", period: .week, periodStart: localTime(23), target: 3)
        store.context.insert(goal)
        goal.linkedTasks = [task]
        try store.context.save()
        let actions = makeActions(store)

        actions.toggleDone(taskID: task.id)
        #expect(task.isDone)
        #expect(goal.progress == 1)
        #expect(!store.context.hasChanges)

        actions.toggleDone(taskID: task.id)
        #expect(!task.isDone)
        #expect(goal.progress == 0)
    }

    @Test func everyActionIgnoresABlockThatHasGone() throws {
        let store = try RoutineTestStore()
        _ = try insert(store, from: localTime(27, 9), to: localTime(27, 10))
        let original = try store.savedState()
        let actions = makeActions(store)
        let gone = UUID()

        actions.place(span(11, 12), taskID: gone, isResize: true)
        #expect(actions.perform(.later, taskID: gone) == nil)
        actions.duplicate(taskID: gone)
        actions.toggleDone(taskID: gone)
        actions.delete(taskID: gone)

        #expect(try store.savedState() == original)
        #expect(!store.undoManager.canUndo)
    }
}
