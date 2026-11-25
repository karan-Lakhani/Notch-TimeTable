import Foundation
import SwiftData

enum GoalPeriod: String, Codable, CaseIterable, Sendable {
    case week
    case month
}

/// A weekly or monthly target with numeric progress.
@Model
final class Goal {
    var id: UUID = UUID()
    var title: String = ""
    var period: GoalPeriod = GoalPeriod.week
    /// Start of the week or month, from `ScheduleEngine.periodStart(for:containing:)`.
    var periodStart: Date = Date.now
    private(set) var target: Int = 1
    private(set) var progress: Int = 0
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
        self.progress = ProgressEngine.clampedProgress(progress, target: target)
        self.createdAt = createdAt
        self.category = category
    }

    /// Stored within `0...target`.
    func setProgress(_ value: Int) {
        progress = ProgressEngine.clampedProgress(value, target: target)
    }

    /// At least 1. Lowering the target also lowers progress that would exceed it.
    func setTarget(_ value: Int) {
        target = ProgressEngine.clampedTarget(value)
        progress = ProgressEngine.clampedProgress(progress, target: target)
    }
}
