import SwiftUI

/// One toggle per weekday, in the calendar's week order.
struct WeekdayPicker: View {
    @Binding var draft: RoutineDraft

    @Environment(\.calendar) private var calendar

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            ForEach(RoutineText(calendar: calendar).orderedWeekdays, id: \.self) { weekday in
                Toggle(isOn: $draft[includes: weekday]) {
                    Text(calendar.shortWeekdaySymbols[weekday - 1])
                        .frame(maxWidth: .infinity)
                }
                .toggleStyle(.button)
                .help(calendar.weekdaySymbols[weekday - 1])
                .accessibilityLabel(calendar.weekdaySymbols[weekday - 1])
            }
        }
    }
}
