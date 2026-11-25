import AppKit
import SwiftData
import Testing

@testable import IslandPlanner

@MainActor
@Suite("Data store")
struct DataStoreTests {
    private func categories(in context: ModelContext) throws -> [Category] {
        try context.fetch(FetchDescriptor<Category>(sortBy: [SortDescriptor(\.sortOrder)]))
    }

    @Test func newStoreHasTheSixDefaultCategories() throws {
        let container = try DataStore.makeContainer(inMemory: true)
        let seeded = try categories(in: container.mainContext)

        #expect(
            seeded.map(\.name) == [
                "Coursework", "Job Hunt", "LinkedIn Content",
                "Client Work", "Health", "Personal",
            ]
        )
        #expect(seeded.map(\.colorHex) == CategoryPalette.allCases.map(\.hex))
        #expect(seeded.map(\.sortOrder) == Array(0..<6))
        #expect(Set(seeded.map(\.id)).count == 6)
    }

    @Test(arguments: DefaultCategory.all.map(\.symbol))
    func seedSymbolExists(symbol: String) {
        #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil)
    }

    @Test func seedingAgainAddsNothing() throws {
        let container = try DataStore.makeContainer(inMemory: true)
        try DataStore.seedDefaultCategories(in: container.mainContext)
        try DataStore.seedDefaultCategories(in: ModelContext(container))

        #expect(try categories(in: container.mainContext).count == 6)
    }

    @Test func deletedAndRenamedDefaultsStayThatWay() throws {
        let container = try DataStore.makeContainer(inMemory: true)
        let context = container.mainContext
        let seeded = try categories(in: context)
        context.delete(seeded[0])
        seeded[1].name = "Career"
        try context.save()

        try DataStore.seedDefaultCategories(in: ModelContext(container))

        let after = try categories(in: context)
        #expect(after.count == 5)
        #expect(after.first?.name == "Career")
    }

    @Test func deletingEveryCategoryDoesNotReseed() throws {
        let container = try DataStore.makeContainer(inMemory: true)
        let context = container.mainContext
        for category in try categories(in: context) {
            context.delete(category)
        }
        try context.save()

        try DataStore.seedDefaultCategories(in: ModelContext(container))

        #expect(try categories(in: context).isEmpty)
    }

    @Test func storeLivesInTheAppsOwnFolder() {
        #expect(
            DataStore.storeURL.path(percentEncoded: false)
                .hasSuffix("/Library/Application Support/IslandPlanner/IslandPlanner.store")
        )
    }

    @Test func detectsThatTestsAreRunning() {
        #expect(DataStore.isRunningUnitTests)
    }
}
