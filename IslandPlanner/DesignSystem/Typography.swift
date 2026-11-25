import SwiftUI

/// SF Pro via system text styles, so type follows the user's accessibility settings.
enum Typography {
    static let screenTitle = Font.title2.weight(.semibold)
    static let sectionTitle = Font.headline
    static let body = Font.body
    static let caption = Font.caption
    static let islandTitle = Font.callout.weight(.semibold)
    static let countdown = Font.caption.weight(.semibold).monospacedDigit()
}
