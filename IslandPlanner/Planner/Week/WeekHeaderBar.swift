import SwiftUI

/// The week's dates, with previous, next and this week.
struct WeekHeaderBar: View {
    /// Weeks away from the current one.
    @Binding var offset: Int
    let label: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            Text(label)
                .font(Typography.screenTitle)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            IconButton(title: "Previous week", symbol: "chevron.left") { offset -= 1 }
            Button("This Week") { offset = 0 }
                .disabled(offset == 0)
                .help("Back to this week")
            IconButton(title: "Next week", symbol: "chevron.right") { offset += 1 }
        }
        .padding(.horizontal, Spacing.m)
        .padding(.vertical, Spacing.xs)
    }
}
