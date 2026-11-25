import Foundation
import SwiftData

@testable import IslandPlanner

/// Outside the app module, `Category` is ambiguous with the ObjC runtime's typealias.
typealias Category = IslandPlanner.Category

/// An empty, unseeded, in-memory store. Keep the container alive while using its context.
@MainActor
func makeEmptyContainer() throws -> ModelContainer {
    try ModelContainer(
        for: AppSchema.schema,
        configurations: ModelConfiguration(schema: AppSchema.schema, isStoredInMemoryOnly: true)
    )
}

/// Reads through a new context, so only what was actually saved is visible.
@MainActor
func fetchSaved<Model: PersistentModel>(
    _ type: Model.Type,
    from container: ModelContainer
) throws -> (context: ModelContext, models: [Model]) {
    let context = ModelContext(container)
    return (context, try context.fetch(FetchDescriptor<Model>()))
}
