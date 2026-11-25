import SwiftUI

/// An icon, one line of copy and an optional primary action (CLAUDE.md §5).
struct EmptyStateView: View {
    let symbol: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?
    /// Smaller type for tight spaces such as the Island panel.
    var isCompact = false

    var body: some View {
        ContentUnavailableView {
            if isCompact {
                VStack(spacing: Spacing.xs) {
                    Image(systemName: symbol)
                        .font(Typography.screenTitle)
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                    Text(message)
                        .font(Typography.body)
                }
            } else {
                Label(message, systemImage: symbol)
            }
        } actions: {
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .buttonStyle(.borderedProminent)
                    .controlSize(isCompact ? .small : .regular)
            }
        }
    }
}
