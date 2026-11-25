import Foundation
import SwiftData
import Testing

@testable import IslandPlanner

@MainActor
@Suite("Models")
struct ModelTests {
    @Test func completionKeepsIsDoneAndCompletedAtTogether() {
        let task = TaskItem(title: "Write report")
        #expect(!task.isDone)
        #expect(task.completedAt == nil)

        let first = Date(timeIntervalSince1970: 1_000)
        task.setDone(true, at: first)
        #expect(task.isDone)
        #expect(task.completedAt == first)

        task.setDone(true, at: Date(timeIntervalSince1970: 2_000))
        #expect(task.completedAt == first)

        task.setDone(false)
        #expect(!task.isDone)
        #expect(task.completedAt == nil)
    }

    @Test func passingCompletedAtCreatesADoneTask() {
        let date = Date(timeIntervalSince1970: 1_000)
        let task = TaskItem(title: "Old", completedAt: date)
        #expect(task.isDone)
        #expect(task.completedAt == date)
    }

    @Test func goalProgressAndTargetStayInRange() {
        let goal = Goal(title: "Emails", period: .week, periodStart: .now, target: 0, progress: 9)
        #expect(goal.target == 1)
        #expect(goal.progress == 1)

        goal.setTarget(15)
        goal.setProgress(40)
        #expect(goal.progress == 15)
        goal.setProgress(-3)
        #expect(goal.progress == 0)
        goal.setProgress(9)
        goal.setTarget(5)
        #expect(goal.progress == 5)
    }

    @Test func everyFieldAndRelationshipPersists() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        let category = Category(name: "Job Hunt", colorHex: "#30D158", symbol: "briefcase", sortOrder: 2)
        let project = Project(name: "Portfolio", colorHex: "#0A84FF", deadline: .now, notes: "n")
        let routine = RoutineBlock(title: "Apply", weekdays: [2, 4], startMinutes: 540, endMinutes: 600)
        context.insert(category)
        context.insert(project)
        context.insert(routine)
        let milestone = Milestone(title: "Draft", dueDate: .now)
        context.insert(milestone)
        milestone.project = project
        let deadline = Date(timeIntervalSince1970: 5_000)
        let task = TaskItem(title: "CV", deadline: deadline)
        context.insert(task)
        task.category = category
        task.project = project
        task.sourceRoutine = routine
        let goal = Goal(title: "Apply to 5", period: .month, periodStart: .now, target: 5)
        context.insert(goal)
        goal.category = category
        goal.linkedTasks = [task]
        try context.save()

        let (reader, tasks) = try fetchSaved(TaskItem.self, from: container)
        let saved = try #require(tasks.first)
        #expect(saved.title == "CV")
        #expect(saved.deadline == deadline)
        #expect(saved.category?.colorHex == "#30D158")
        #expect(saved.project?.name == "Portfolio")
        #expect(saved.project?.milestones.map(\.title) == ["Draft"])
        #expect(saved.sourceRoutine?.weekdays == [2, 4])
        #expect(saved.goals.map(\.title) == ["Apply to 5"])
        #expect(saved.goals.first?.period == .month)
        #expect(saved.goals.first?.category?.name == "Job Hunt")
        withExtendedLifetime(reader) {}
    }

    @Test func deletingACategoryKeepsEverythingInIt() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        let category = Category(name: "Health", colorHex: "#FF375F", symbol: "heart")
        context.insert(category)
        context.insert(TaskItem(title: "Run", category: category))
        context.insert(RoutineBlock(title: "Gym", category: category, startMinutes: 0, endMinutes: 60))
        context.insert(Goal(title: "3 runs", period: .week, periodStart: .now, target: 3, category: category))
        try context.save()

        context.delete(category)
        try context.save()

        let (taskReader, tasks) = try fetchSaved(TaskItem.self, from: container)
        #expect(tasks.count == 1)
        #expect(tasks.first?.category == nil)
        let (routineReader, routines) = try fetchSaved(RoutineBlock.self, from: container)
        #expect(routines.count == 1)
        #expect(routines.first?.category == nil)
        let (goalReader, goals) = try fetchSaved(Goal.self, from: container)
        #expect(goals.count == 1)
        #expect(goals.first?.category == nil)
        withExtendedLifetime((taskReader, routineReader, goalReader)) {}
    }

    @Test func deletingAProjectRemovesMilestonesButKeepsTasks() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        let project = Project(name: "Thesis", colorHex: "#5E5CE6")
        context.insert(project)
        context.insert(Milestone(title: "Outline", project: project))
        context.insert(TaskItem(title: "Read", project: project))
        try context.save()

        context.delete(project)
        try context.save()

        #expect(try fetchSaved(Milestone.self, from: container).models.isEmpty)
        let (reader, tasks) = try fetchSaved(TaskItem.self, from: container)
        #expect(tasks.count == 1)
        #expect(tasks.first?.project == nil)
        withExtendedLifetime(reader) {}
    }

    @Test func deletingATaskOrGoalLeavesTheOtherSideAlone() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        let kept = TaskItem(title: "Kept")
        let removed = TaskItem(title: "Removed")
        context.insert(kept)
        context.insert(removed)
        let goal = Goal(title: "Ship", period: .week, periodStart: .now, target: 2)
        context.insert(goal)
        goal.linkedTasks = [kept, removed]
        try context.save()

        context.delete(removed)
        try context.save()
        let (goalReader, goals) = try fetchSaved(Goal.self, from: container)
        #expect(goals.first?.linkedTasks.map(\.title) == ["Kept"])

        context.delete(goal)
        try context.save()
        let (taskReader, tasks) = try fetchSaved(TaskItem.self, from: container)
        #expect(tasks.map(\.title) == ["Kept"])
        #expect(tasks.first?.goals.isEmpty == true)
        withExtendedLifetime((goalReader, taskReader)) {}
    }

    @Test func deletingARoutineKeepsItsTasks() throws {
        let container = try makeEmptyContainer()
        let context = container.mainContext
        let routine = RoutineBlock(title: "Gym", startMinutes: 0, endMinutes: 60)
        context.insert(routine)
        context.insert(TaskItem(title: "Gym", sourceRoutine: routine))
        try context.save()

        context.delete(routine)
        try context.save()

        let (reader, tasks) = try fetchSaved(TaskItem.self, from: container)
        #expect(tasks.count == 1)
        #expect(tasks.first?.sourceRoutine == nil)
        withExtendedLifetime(reader) {}
    }
}
