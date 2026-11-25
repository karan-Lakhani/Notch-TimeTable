import Foundation

/// What an editor sheet is working on. It carries an `id` and a copy of the values, never
/// the model object, which may be deleted and rebuilt by undo.
struct EditorRoute<Draft>: Identifiable {
    let id = UUID()
    /// The object being edited, or nil when adding one.
    var targetID: UUID?
    var draft: Draft
}
