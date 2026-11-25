import SwiftUI

extension Color {
    /// The colour stored on a category or project, for fills, dots and bars.
    init(storedHex hex: String) {
        self = RGBColor(hex: hex)?.color ?? .secondary
    }
}
