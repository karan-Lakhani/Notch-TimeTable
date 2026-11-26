import SwiftUI

/// Where the dragged or new block would land. A span crossing midnight shows on both days.
struct WeekGhostLayer: View {
    let drag: WeekDragModel
    let days: [Date]
    let geometry: WeekGridGeometry
    let engine: ScheduleEngine

    var body: some View {
        if let span = drag.drag?.proposed {
            ZStack(alignment: .topLeading) {
                ForEach(Array(days.enumerated()), id: \.element) { dayIndex, day in
                    let top = engine.minute(of: span.start, onDay: day)
                    let bottom = engine.minute(of: span.end, onDay: day)
                    if bottom > top {
                        ghost(for: span)
                            .frame(
                                width: geometry.columnWidth,
                                height: geometry.y(atMinute: bottom - top)
                            )
                            .offset(
                                x: CGFloat(dayIndex) * geometry.columnWidth,
                                y: geometry.y(atMinute: top)
                            )
                    }
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    private func ghost(for span: DateInterval) -> some View {
        let shape = RoundedRectangle(cornerRadius: CornerRadius.chip)
        return Text(span.clockText(in: engine.calendar))
            .font(Typography.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, Spacing.xxs)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(.tint.opacity(Opacity.dragPreview), in: shape)
            .overlay { shape.strokeBorder(.tint, lineWidth: LineWidth.hairline) }
    }
}
