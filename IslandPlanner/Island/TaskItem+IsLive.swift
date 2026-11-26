import SwiftData

extension TaskItem {
    /// False once deleted. Reading a stored property of a deleted, saved model can trap, and
    /// undo restores a new instance rather than reviving this one. `isDeleted` alone is not
    /// enough: it reads false again once the deletion is saved.
    ///
    /// Anything that keeps a task past the body that queried it must check this, because
    /// the Planner and routine refreshes delete tasks while the Island is showing them.
    var isLive: Bool {
        modelContext != nil && !isDeleted
    }
}
