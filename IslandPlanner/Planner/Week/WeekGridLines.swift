import SwiftUI

/// Hour lines, day separators, today's tinted and outlined column and the current time.
struct WeekGridLines: View {
    let days: [Date]
    let now: Date
    let geometry: WeekGridGeometry
    let engine: ScheduleEngine

    var body: some View {
        let todayIndex = days.firstIndex { engine.calendar.isDate($0, inSameDayAs: now) }

        ZStack(alignment: .topLeading) {
            if let todayIndex {
                Rectangle()
                    .fill(.tint.opacity(Opacity.todayColumn))
                    .frame(width: geometry.columnWidth, height: geometry.height)
                    .offset(x: CGFloat(todayIndex) * geometry.columnWidth)
            }
            Path { path in
                let width = geometry.columnWidth * 7
                for hour in 0...24 {
                    let y = geometry.y(atMinute: hour * 60)
                    path.move(to: CGPoint(x: 0, y: y))
                    path.addLine(to: CGPoint(x: width, y: y))
                }
                for column in 0...7 {
                    let x = CGFloat(column) * geometry.columnWidth
                    path.move(to: CGPoint(x: x, y: 0))
                    path.addLine(to: CGPoint(x: x, y: geometry.height))
                }
            }
            .stroke(.quaternary, lineWidth: LineWidth.hairline)
            if let todayIndex {
                // Edges as well as the tint, so today does not rest on colour alone.
                Rectangle()
                    .strokeBorder(.secondary, lineWidth: LineWidth.hairline)
                    .frame(width: geometry.columnWidth, height: geometry.height)
                    .offset(x: CGFloat(todayIndex) * geometry.columnWidth)
                Rectangle()
                    .fill(Palette.alert)
                    .frame(width: geometry.columnWidth, height: LineWidth.hairline)
                    .offset(
                        x: CGFloat(todayIndex) * geometry.columnWidth,
                        y: geometry.y(atMinute: engine.minute(of: now, onDay: days[todayIndex]))
                    )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
