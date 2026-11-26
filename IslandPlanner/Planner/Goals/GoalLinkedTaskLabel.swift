import SwiftUI

/// A task's title, with its date to tell repeated blocks apart.
struct GoalLinkedTaskLabel: View {
    let candidate: LinkCandidate

    var body: some View {
        HStack(spacing: Spacing.xs) {
            Text(candidate.title)
                .lineLimit(1)
            if let date = candidate.date {
                Text(date.formatted(date: .abbreviated, time: .shortened))
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
            if candidate.isDone {
                Label("Done", systemImage: "checkmark.circle.fill")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
            if candidate.isMissed {
                Label("Missed", systemImage: "clock.badge.exclamationmark")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
