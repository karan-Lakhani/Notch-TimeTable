import Foundation
import SwiftData

/// A recurring block assigned to weekdays.
@Model
final class RoutineBlock {
    var id: UUID = UUID()
    var title: String = ""
    var category: Category?
    /// `Calendar` weekday numbers: 1 is Sunday, 7 is Saturday.
    var weekdays: [Int] = []
    /// Minutes after midnight.
    var startMinutes: Int = 0
    var endMinutes: Int = 0
    var isActive: Bool = true

    /// Tasks materialised from this routine. They outlive it.
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.sourceRoutine)
    var generatedTasks: [TaskItem] = []

    init(
        id: UUID = UUID(),
        title: String,
        category: Category? = nil,
        weekdays: [Int] = [],
        startMinutes: Int,
        endMinutes: Int,
        isActive: Bool = true
    ) {
        self.id = id
        self.title = title
        self.weekdays = weekdays
        self.startMinutes = startMinutes
        self.endMinutes = endMinutes
        self.isActive = isActive
        self.category = category
    }
}
