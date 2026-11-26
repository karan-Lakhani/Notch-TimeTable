import Foundation
import SwiftData

/// A weekly or monthly target with numeric progress.
@Model
final class Goal {
    var id: UUID = UUID()
    var title: String = ""
    var period: GoalPeriod = GoalPeriod.week
    /// Start of the week or month, from `ScheduleEngine.periodStart(for:containing:)`.
    var periodStart: Date = Date.now
    private(set) var target: Int = 1
    /// The part of `progress` set by hand. Completed linked tasks are added on top, so the
    /// sum, and this number, may fall outside `0...target`.
    @Attribute(originalName: "progress")
    private(set) var manualProgress: Int = 0
    var createdAt: Date = Date.now
    var category: Category?

    @Relationship(deleteRule: .nullify, inverse: \TaskItem.goals)
    var linkedTasks: [TaskItem] = []

    init(
        id: UUID = UUID(),
        title: String,
        period: GoalPeriod,
        periodStart: Date,
        target: Int,
        progress: Int = 0,
        category: Category? = nil,
        createdAt: Date = .now
    ) {
        self.id = id
        self.title = title
        self.period = period
        self.periodStart = periodStart
        self.target = ProgressEngine.clampedTarget(target)
        self.manualProgress = ProgressEngine.clampedProgress(progress, target: target)
        self.createdAt = createdAt
        self.category = category
    }

    /// The number to show: the hand-set part plus one for each completed linked task, kept
    /// within `0...target`. Finishing, reopening, linking, unlinking or deleting a task needs
    /// no other bookkeeping.
    var progress: Int {
        ProgressEngine.clampedProgress(manualProgress + completedLinkedTasks, target: target)
    }

    var completedLinkedTasks: Int {
        linkedTasks.count(where: \.isDone)
    }

    /// Makes `progress` read `value`, clamped to `0...target`. Setting the number it already
    /// shows changes nothing, so re-saving a form keeps any completions above the target.
    func setProgress(_ value: Int) {
        let wanted = ProgressEngine.clampedProgress(value, target: target)
        guard wanted != progress else { return }
        manualProgress = wanted - completedLinkedTasks
    }

    /// At least 1. Lowering the target also lowers a hand-set number that would exceed it.
    func setTarget(_ value: Int) {
        target = ProgressEngine.clampedTarget(value)
        manualProgress = min(manualProgress, target)
    }

    /// For rebuilding a deleted goal exactly. Everything else uses `setProgress(_:)`.
    func restoreManualProgress(_ value: Int) {
        manualProgress = value
    }
}
