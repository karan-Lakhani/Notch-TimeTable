import Foundation
import SwiftData

/// A user-defined grouping with a colour and an SF Symbol.
///
/// Inside the app module this name wins over the ObjC runtime's `Category` typealias.
/// Other modules that also import Foundation (the tests) need their own typealias.
@Model
final class Category {
    var id: UUID = UUID()
    var name: String = ""
    var colorHex: String = ""
    var symbol: String = ""
    var sortOrder: Int = 0

    // Deleting a category only clears the reference; nothing it groups is deleted.
    @Relationship(deleteRule: .nullify, inverse: \TaskItem.category)
    var tasks: [TaskItem] = []
    @Relationship(deleteRule: .nullify, inverse: \RoutineBlock.category)
    var routines: [RoutineBlock] = []
    @Relationship(deleteRule: .nullify, inverse: \Goal.category)
    var goals: [Goal] = []

    init(id: UUID = UUID(), name: String, colorHex: String, symbol: String, sortOrder: Int = 0) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.symbol = symbol
        self.sortOrder = sortOrder
    }

    /// The `sortOrder` that places a new category last.
    static func nextSortOrder(after categories: [Category]) -> Int {
        (categories.map(\.sortOrder).max() ?? -1) + 1
    }
}
