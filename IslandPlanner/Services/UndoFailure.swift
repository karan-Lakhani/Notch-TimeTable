import Foundation

/// An undo or redo of a delete that did not happen. Worded for an alert.
struct UndoFailure: LocalizedError {
    /// The menu title of the action, such as "Delete Task".
    let actionName: String
    let isRedo: Bool
    let underlying: any Error

    var errorDescription: String? {
        "Couldn’t \(isRedo ? "redo" : "undo") “\(actionName)”."
    }

    var recoverySuggestion: String? {
        underlying.localizedDescription
    }
}
