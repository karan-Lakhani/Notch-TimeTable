import SwiftUI

/// The hour labels down the left. Each row's `id` is its hour, for scrolling.
struct WeekHourGutter: View {
    let day: Date
    let engine: ScheduleEngine

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<24, id: \.self) { hour in
                Text(
                    engine.date(atMinute: hour * 60, of: day),
                    format: .dateTime.hour()
                )
                .font(Typography.caption)
                .foregroundStyle(.secondary)
                .padding(.trailing, Spacing.xxs)
                .frame(
                    width: PlannerLayout.weekGutterWidth,
                    height: PlannerLayout.weekHourHeight,
                    alignment: .topTrailing
                )
                .id(hour)
            }
        }
        .accessibilityHidden(true)
    }
}
