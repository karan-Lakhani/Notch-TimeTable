import Foundation
import SwiftData

/// Remembers that a one-off seed has run, in the same store (and the same save) as the
/// seeded data, so deleting a seeded object does not bring it back.
@Model
final class SeedRecord {
    var key: String = ""
    var seededAt: Date = Date.now

    init(key: String, seededAt: Date = .now) {
        self.key = key
        self.seededAt = seededAt
    }
}
