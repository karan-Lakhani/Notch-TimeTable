import Foundation

/// A block a routine calls for, before it becomes a task.
struct PlannedBlock: Equatable, Sendable {
    let key: OccurrenceKey
    let title: String
    let categoryID: UUID?
    let start: Date
    let end: Date
}
