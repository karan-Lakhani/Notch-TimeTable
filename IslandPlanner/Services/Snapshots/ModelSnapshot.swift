import Foundation
import SwiftData

/// The values and relationships of a model about to be deleted. Related objects are held
/// by `id` because they may themselves be deleted and rebuilt before this is restored.
///
/// Every stored property and relationship of a model must be captured here.
@MainActor
protocol ModelSnapshot: Sendable {
    associatedtype Model: PersistentModel where Model.ID == UUID
    static var actionName: String { get }
    var id: UUID { get }
    init(_ model: Model)
    /// Captures `model` and deletes it, along with whatever goes with it.
    static func delete(_ model: Model, from context: ModelContext, at now: Date) throws -> Self
    /// Reinserts the model. A relationship that has since been given a new value is left alone.
    func restore(into context: ModelContext) throws
}

extension ModelSnapshot {
    static func delete(_ model: Model, from context: ModelContext, at _: Date) throws -> Self {
        let snapshot = Self(model)
        context.delete(model)
        return snapshot
    }
}
