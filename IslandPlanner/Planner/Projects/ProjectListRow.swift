import SwiftUI

struct ProjectListRow: View {
    let project: Project
    let isSelected: Bool
    let onEdit: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ActionRow(
            name: project.name,
            isSelected: isSelected,
            onEdit: onEdit,
            onDelete: onDelete
        ) {
            Circle()
                .fill(Color(storedHex: project.colorHex))
                .frame(width: Spacing.xs, height: Spacing.xs)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(project.name)
                    .font(Typography.body)
                if let deadline = project.deadline {
                    Text("Due \(deadline.formatted(date: .abbreviated, time: .omitted))")
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
        }
    }
}
