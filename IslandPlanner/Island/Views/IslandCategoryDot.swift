import SwiftUI

/// A category's colour: filled for the running block, hollow for one still to come.
struct IslandCategoryDot: View {
    let category: Category?
    var isFilled = true

    private var tint: Color {
        category.map { Color(storedHex: $0.colorHex) } ?? Palette.islandSecondaryText
    }

    var body: some View {
        Group {
            if isFilled {
                Circle().fill(tint)
            } else {
                Circle().strokeBorder(tint, lineWidth: IslandLayout.dotStrokeWidth)
            }
        }
        .frame(width: IslandLayout.dotDiameter, height: IslandLayout.dotDiameter)
        .accessibilityHidden(true)
    }
}
