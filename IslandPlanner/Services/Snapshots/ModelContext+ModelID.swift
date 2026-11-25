import Foundation
import SwiftData

extension ModelContext {
    func models<Model: PersistentModel>(
        _: Model.Type,
        ids: Set<UUID>
    ) throws -> [Model] where Model.ID == UUID {
        guard !ids.isEmpty else { return [] }
        return try fetch(FetchDescriptor<Model>()).filter { ids.contains($0.id) }
    }

    func model<Model: PersistentModel>(
        _ type: Model.Type,
        id: UUID?
    ) throws -> Model? where Model.ID == UUID {
        guard let id else { return nil }
        return try models(type, ids: [id]).first
    }
}
