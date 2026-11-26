import SwiftUI

/// The weekday names and dates, each with a button that adds a block to that day.
struct WeekDayHeader: View {
    let days: [Date]
    let now: Date
    let onAdd: (Date) -> Void

    @Environment(\.calendar) private var calendar

    var body: some View {
        HStack(spacing: 0) {
            Color.clear
                .frame(width: PlannerLayout.weekGutterWidth, height: 0)
            ForEach(days, id: \.self) { day in
                let isToday = calendar.isDate(day, inSameDayAs: now)
                VStack(spacing: 0) {
                    Text(day, format: .dateTime.weekday(.abbreviated))
                        .font(Typography.caption)
                        .foregroundStyle(.secondary)
                    Text(day, format: .dateTime.day())
                        .font(Typography.sectionTitle)
                        .foregroundStyle(isToday ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary))
                    IconButton(
                        title: "New block on \(day.formatted(.dateTime.weekday(.wide).day().month()))",
                        symbol: "plus"
                    ) {
                        onAdd(day)
                    }
                }
                .frame(maxWidth: .infinity)
                .accessibilityElement(children: .contain)
                .accessibilityLabel(
                    day.formatted(.dateTime.weekday(.wide).day().month())
                        + (isToday ? ", today" : "")
                )
            }
        }
        .padding(.vertical, Spacing.xxs)
    }
}
