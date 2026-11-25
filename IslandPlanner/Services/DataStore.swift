import Foundation
import SwiftData

/// Builds the app's SwiftData container. Local only: no CloudKit.
enum DataStore {
    static let defaultCategoriesSeedKey = "defaultCategories"

    /// The app is unsandboxed, so the store gets its own folder rather than the shared
    /// `~/Library/Application Support/default.store`.
    static var storeURL: URL {
        URL.applicationSupportDirectory
            .appending(path: "IslandPlanner", directoryHint: .isDirectory)
            .appending(path: "IslandPlanner.store", directoryHint: .notDirectory)
    }

    /// True inside a test run, where the host app must not open the real store.
    static var isRunningUnitTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        guard inMemory else { return try makeContainer(storeURL: storeURL) }
        return try makeSeededContainer(
            ModelConfiguration(
                schema: AppSchema.schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
        )
    }

    /// Opens (creating if needed) the store file at `storeURL`.
    static func makeContainer(storeURL: URL) throws -> ModelContainer {
        try FileManager.default.createDirectory(
            at: storeURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        return try makeSeededContainer(
            ModelConfiguration(schema: AppSchema.schema, url: storeURL, cloudKitDatabase: .none)
        )
    }

    /// Does nothing once it has run for this store, even if the user has since deleted
    /// or renamed the categories.
    static func seedDefaultCategories(in context: ModelContext) throws {
        let key = defaultCategoriesSeedKey
        let seeded = FetchDescriptor<SeedRecord>(predicate: #Predicate { $0.key == key })
        guard try context.fetchCount(seeded) == 0 else { return }

        for (index, seed) in DefaultCategory.all.enumerated() {
            context.insert(
                Category(
                    name: seed.name,
                    colorHex: seed.color.hex,
                    symbol: seed.symbol,
                    sortOrder: index
                )
            )
        }
        context.insert(SeedRecord(key: key))
        try context.save()
    }

    private static func makeSeededContainer(
        _ configuration: ModelConfiguration
    ) throws -> ModelContainer {
        let container = try ModelContainer(for: AppSchema.schema, configurations: configuration)
        try seedDefaultCategories(in: ModelContext(container))
        return container
    }
}
