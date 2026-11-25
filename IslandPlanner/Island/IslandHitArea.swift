import CoreGraphics

/// Geometry of the clicks the Island has to catch itself.
enum IslandHitArea {
    /// The strip of the open Island level with the notch, above its content, in window
    /// coordinates. The library centres the Island at the top of its window.
    static func topBand(windowSize: CGSize, notchHeight: CGFloat) -> CGRect {
        let width = IslandLayout.openWidth
            + 2 * (IslandLayout.notchContentInset + IslandLayout.notchTopRadius)
        return CGRect(
            x: (windowSize.width - width) / 2,
            y: windowSize.height - notchHeight,
            width: width,
            // One more, because a pointer pushed against the top of the screen sits on the
            // edge itself, which `contains` would otherwise leave out.
            height: notchHeight + 1
        )
    }
}
