import SwiftUI

/// A project's name, deadline, progress and notes.
struct ProjectHeader: View {
    let project: Project
    let onEdit: () -> Void

    var body: some View {
        let progress = ProgressEngine.projectProgress(
            tasks: project.tasks,
            milestones: project.milestones
        )
        let progressText = "\(progress.completed) of \(progress.total) done"

        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack(spacing: Spacing.xs) {
                Circle()
                    .fill(Color(storedHex: project.colorHex))
                    .frame(width: Spacing.s, height: Spacing.s)
                    .accessibilityHidden(true)
                Text(project.name)
                    .font(Typography.screenTitle)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                IconButton(title: "Edit \(project.name)", symbol: "pencil", action: onEdit)
            }
            if let deadline = project.deadline {
                Label(
                    "Due \(deadline.formatted(date: .abbreviated, time: .shortened))",
                    systemImage: "flag"
                )
                .font(Typography.caption)
                .foregroundStyle(.secondary)
                // Wraps in a narrow window.
                .fixedSize(horizontal: false, vertical: true)
            }
            ProgressView(value: progress.fraction)
                .tint(Color(storedHex: project.colorHex))
                .accessibilityLabel("Project progress")
                .accessibilityValue(progressText)
            Text(progressText)
                .font(Typography.caption)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            if !project.notes.isEmpty {
                Text(project.notes)
                    .font(Typography.body)
                    .foregroundStyle(.secondary)
                    .lineLimit(4)
                    .textSelection(.enabled)
            }
        }
        .padding(Spacing.m)
    }
}
