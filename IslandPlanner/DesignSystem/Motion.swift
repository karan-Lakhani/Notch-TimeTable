import SwiftUI

/// Every animation in the app comes from here. Nothing runs longer than 450 ms.
enum Motion {
    /// Morph between Island states.
    static let islandMorph = Animation.spring(response: 0.38, dampingFraction: 0.78)
    /// Bounce when a task is completed.
    static let celebrate = Animation.spring(response: 0.3, dampingFraction: 0.6)
    static let hover = Animation.easeOut(duration: 0.15)
}
