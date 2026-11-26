import SwiftUI

/// Deadlines under the day headers, one column per day. A busy day shows two and "+n more",
/// which opens the whole row into a short scrolling list.
struct WeekDueRow: View {
    let days: [Date]
    /// One list per day, in `days` order.
    let columns: [[DueChip]]
    @Binding var isExpanded: Bool
    let onEvent: (UUID, WeekBlockEvent) -> Void

    @FocusState private var focusedChip: UUID?

    /// Chips shown per day before the rest are tucked away.
    private static let collapsedLimit = 2

    private var overflows: Bool {
        columns.contains { $0.count > Self.collapsedLimit }
    }

    private var showsAll: Bool {
        isExpanded && overflows
    }

    var body: some View {
        // Always a scroll view, even when collapsed: outside one, the first chip takes
        // keyboard focus unasked, and Delete would then remove a task nobody chose.
        ScrollView {
            row
        }
        .scrollDisabled(!showsAll)
        // A scroller would narrow the columns and put them out of line with the days.
        .scrollIndicators(.never)
        .frame(height: showsAll ? PlannerLayout.dueRowExpandedHeight : nil)
        .fixedSize(horizontal: false, vertical: !showsAll)
    }

    private var row: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .trailing, spacing: Spacing.xxs) {
                Text("Due")
                    .font(Typography.caption)
                    .foregroundStyle(.secondary)
                    .accessibilityAddTraits(.isHeader)
                if showsAll {
                    IconButton(title: "Show fewer deadlines", symbol: "chevron.up") {
                        isExpanded = false
                    }
                }
            }
            .padding(.trailing, Spacing.xxs)
            .frame(width: PlannerLayout.weekGutterWidth, alignment: .trailing)

            ForEach(Array(zip(days, columns)), id: \.0) { day, chips in
                column(day: day, chips: chips)
            }
        }
        .padding(.vertical, Spacing.xxs)
    }

    private func column(day: Date, chips: [DueChip]) -> some View {
        let shown = isExpanded ? chips : Array(chips.prefix(Self.collapsedLimit))
        let hidden = chips.count - shown.count
        let dayName = day.formatted(.dateTime.weekday(.wide).day().month())

        return VStack(spacing: Spacing.xxs) {
            ForEach(shown) { chip in
                WeekDueChipView(chip: chip, focus: $focusedChip) {
                    onEvent(chip.id, $0)
                }
            }
            if hidden > 0 {
                Button("+\(hidden) more") {
                    isExpanded = true
                }
                .buttonStyle(.borderless)
                .font(Typography.caption)
                .help("Show all deadlines")
                .accessibilityLabel("Show \(hidden) more due \(dayName)")
            }
        }
        .padding(.horizontal, Spacing.xxs / 2)
        .frame(minWidth: 0, maxWidth: .infinity)
    }
}
