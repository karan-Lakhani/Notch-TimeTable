import SwiftUI

/// A failed save, stated where the user made the change.
struct IslandErrorBanner: View {
    let message: String
    let dismiss: () -> Void

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(Palette.alert)
                .accessibilityHidden(true)
            Text(message)
                .font(Typography.caption)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            IslandIconButton(title: "Dismiss error", symbol: "xmark", action: dismiss)
        }
    }
}
