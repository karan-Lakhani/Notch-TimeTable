import SwiftUI

/// A row with one-click Edit and Delete, shown on hover or selection (always with VoiceOver).
struct ActionRow<Content: View>: View {
    /// Names the object in the buttons' VoiceOver labels.
    let name: String
    var isSelected = false
    let onEdit: () -> Void
    let onDelete: () -> Void
    @ViewBuilder let content: Content

    @State private var isHovering = false
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverEnabled

    private var showsActions: Bool {
        isHovering || isSelected || isVoiceOverEnabled
    }

    var body: some View {
        HStack(spacing: Spacing.s) {
            content
            Spacer(minLength: Spacing.s)
            HStack(spacing: Spacing.xxs) {
                IconButton(title: "Edit \(name)", symbol: "pencil", action: onEdit)
                IconButton(title: "Delete \(name)", symbol: "trash", action: onDelete)
            }
            .opacity(showsActions ? 1 : 0)
        }
        .padding(.vertical, Spacing.xxs)
        .contentShape(.rect)
        .onHover { isHovering = $0 }
        .animation(Motion.hover, value: showsActions)
    }
}
