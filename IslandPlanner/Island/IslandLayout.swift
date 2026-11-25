import CoreGraphics

/// Sizes particular to the Island. Spacing and colours come from `DesignSystem/`.
enum IslandLayout {
    /// Wide enough that the open Island covers the compact one, so the pointer stays inside
    /// while it opens.
    static let openWidth: CGFloat = 420
    /// The library's window is half the screen high; this fits the smallest MacBook scaling.
    static let panelHeight: CGFloat = 300
    static let compactTitleMaxWidth: CGFloat = 100

    static let dotDiameter: CGFloat = 8
    static let dotStrokeWidth: CGFloat = 1.5
    static let compactRingDiameter: CGFloat = 14
    static let compactRingWidth: CGFloat = 2.5
    static let progressRingDiameter: CGFloat = 44
    static let progressRingWidth: CGFloat = 4
    static let captionWidth: CGFloat = 36
    static let progressBarHeight: CGFloat = 4

    static let notchTopRadius: CGFloat = 15
    static let notchBottomRadius: CGFloat = 20
    /// DynamicNotchKit 1.1.0's private padding around expanded content.
    static let notchContentInset: CGFloat = 15

    static let glowWidth: CGFloat = 4
    static let glowBlur: CGFloat = 8
    static let glowOpacity = 0.8
    static let fillOpacity = 0.15
    static let trackOpacity = 0.2
}
