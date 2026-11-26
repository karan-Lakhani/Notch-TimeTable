import AppKit
import SwiftUI

/// Shows the up-and-down resize pointer over a block's edge.
struct ResizeCursor: ViewModifier {
    func body(content: Content) -> some View {
        if #available(macOS 15.0, *) {
            content.pointerStyle(.rowResize)
        } else {
            content.onContinuousHover { phase in
                if case .active = phase {
                    NSCursor.resizeUpDown.set()
                } else {
                    NSCursor.arrow.set()
                }
            }
        }
    }
}
