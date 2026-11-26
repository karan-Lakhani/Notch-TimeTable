import SwiftUI

/// One routine: pause or resume, title, category, days and time.
struct RoutineRow: View {
    let routine: RoutineBlock
    let isSelected: Bool
    let onToggleActive: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.calendar) private var calendar

    var body: some View {
        let text = RoutineText(calendar: calendar)

        ActionRow(
            name: routine.title,
            isSelected: isSelected,
            onEdit: onEdit,
            onDelete: onDelete
        ) {
            IconButton(
                title: routine.isActive ? "Pause \(routine.title)" : "Resume \(routine.title)",
                symbol: routine.isActive ? "pause.circle" : "play.circle",
                action: onToggleActive
            )
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                HStack(spacing: Spacing.xs) {
                    Text(routine.title)
                        .font(Typography.body)
                        .foregroundStyle(routine.isActive ? .primary : .secondary)
                    if !routine.isActive {
                        Label("Paused", systemImage: "pause.fill")
                            .font(Typography.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: Spacing.xs) {
                    if let category = routine.category {
                        CategoryChip(
                            name: category.name,
                            symbol: category.symbol,
                            colorHex: category.colorHex
                        )
                    }
                    Label(text.days(routine.weekdays), systemImage: "calendar")
                    Label(
                        text.times(start: routine.startMinutes, end: routine.endMinutes),
                        systemImage: "clock"
                    )
                }
                .font(Typography.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
        }
    }
}
