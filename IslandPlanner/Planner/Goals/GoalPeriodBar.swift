import SwiftUI

/// Chooses week or month goals and steps between periods.
struct GoalPeriodBar: View {
    @Binding var period: GoalPeriod
    /// Periods away from the current one.
    @Binding var offset: Int
    let label: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            Picker("Period", selection: $period) {
                Text("Week").tag(GoalPeriod.week)
                Text("Month").tag(GoalPeriod.month)
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .fixedSize()
            Spacer()
            IconButton(title: "Previous period", symbol: "chevron.left") { offset -= 1 }
            Text(label)
                .font(Typography.sectionTitle)
                .accessibilityAddTraits(.isHeader)
            IconButton(title: "Next period", symbol: "chevron.right") { offset += 1 }
            Button("Current") { offset = 0 }
                .disabled(offset == 0)
                .help("Back to the current period")
        }
        .padding(Spacing.s)
    }
}
