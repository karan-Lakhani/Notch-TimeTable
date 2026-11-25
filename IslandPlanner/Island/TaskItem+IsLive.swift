import SwiftData

extension TaskItem {
    /// False once deleted. Reading a stored property of a deleted, saved model can trap, and
    /// undo restores a new instance rather than reviving this one.
    var isLive: Bool {
        modelContext != nil && !isDeleted
    }
}
