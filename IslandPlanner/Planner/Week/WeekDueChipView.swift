import SwiftUI

/// One deadline: category icon (a tick once done), title and due time over the category tint.
/// Click, Return or Space edits; Delete deletes, undoably.
struct WeekDueChipView: View {
    let chip: DueChip
    /// Shared by the row, so that pressing one chip takes focus from another.
    let focus: FocusState<UUID?>.Binding
    let onEvent: (WeekBlockEvent) -> Void

    @State private var isHovering = false
    @Environment(\.calendar) private var calendar

    private var timeText: String {
        chip.due.formatted(date: .omitted, time: .shortened)
    }

    private var tint: Color {
        chip.colorHex.map { Color(storedHex: $0) } ?? .secondary
    }

    private var spokenDescription: String {
        var parts = [
            chip.title,
            "due \(timeText)",
            chip.due.formatted(.dateTime.weekday(.wide).day().month()),
        ]
        if let categoryName = chip.categoryName { parts.append(categoryName) }
        if chip.isDone { parts.append("done") }
        return parts.joined(separator: ", ")
    }

    var body: some View {
        let isHighlighted = isHovering || focus.wrappedValue == chip.id
        // A done chip fades its colours only, so its text stays readable.
        let strength = chip.isDone ? Opacity.doneBlock : 1
        let fill = (isHighlighted ? Opacity.blockFillHighlighted : Opacity.blockFill) * strength
        let border = (isHighlighted ? 1 : Opacity.blockBorder) * strength
        let shape = RoundedRectangle(cornerRadius: CornerRadius.chip)

        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.xxs) {
                // The icon names the category without relying on its colour.
                Image(
                    systemName: chip.isDone
                        ? "checkmark.circle.fill"
                        : chip.categorySymbol ?? "flag"
                )
                Text(chip.title)
                    .fontWeight(.semibold)
                    .strikethrough(chip.isDone)
            }
            Text(timeText)
        }
        .font(Typography.caption)
        .lineLimit(1)
        .padding(.horizontal, Spacing.xxs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tint.opacity(fill), in: shape)
        .overlay {
            shape.strokeBorder(tint.opacity(border), lineWidth: LineWidth.hairline)
        }
        .contentShape(.rect)
        .onHover { isHovering = $0 }
        .animation(Motion.hover, value: isHovering)
        .help("\(chip.title), due \(timeText)")
        .onTapGesture {
            // Focus follows the click, so Delete cannot reach a chip or block left behind.
            focus.wrappedValue = chip.id
            onEvent(.edit)
        }
        .focusable(interactions: .edit)
        .focused(focus, equals: chip.id)
        .onKeyPress(keys: [.return, .space]) { _ in
            onEvent(.edit)
            return .handled
        }
        .onDeleteCommand { onEvent(.delete) }
        .contextMenu { menu }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onEvent(.edit) }
        .accessibilityActions { menu }
    }

    @ViewBuilder
    private var menu: some View {
        Button(chip.isDone ? "Mark Not Done" : "Mark Done") { onEvent(.toggleDone) }
        Button("Edit") { onEvent(.edit) }
        Button("Delete", role: .destructive) { onEvent(.delete) }
    }
}
