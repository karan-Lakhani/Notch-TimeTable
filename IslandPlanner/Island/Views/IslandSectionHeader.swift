import SwiftUI

/// A small heading inside a panel list.
struct IslandSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(Typography.caption)
            .foregroundStyle(Palette.islandSecondaryText)
            .padding(.top, Spacing.xxs)
            .accessibilityAddTraits(.isHeader)
    }
}
