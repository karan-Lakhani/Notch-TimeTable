import SwiftUI

/// The seven day columns: lines, blocks and the drag preview.
struct WeekCanvas: View {
    let pieces: [WeekPiece]
    let days: [Date]
    let now: Date
    let engine: ScheduleEngine
    let drag: WeekDragModel
    /// A span drawn on empty space.
    let onCreate: (DateInterval) -> Void
    let onEvent: (WeekPiece, WeekBlockEvent) -> Void
    let onDragEnded: () -> Void

    @FocusState private var focusedPiece: WeekPiece.ID?

    var body: some View {
        GeometryReader { proxy in
            let geometry = WeekGridGeometry(size: proxy.size)

            ZStack(alignment: .topLeading) {
                WeekGridLines(days: days, now: now, geometry: geometry, engine: engine)

                // Empty space, behind the blocks.
                Color.clear
                    .contentShape(.rect)
                    .gesture(createGesture(geometry))
                    .onTapGesture(count: 2, coordinateSpace: .named(WeekGridGeometry.space)) {
                        createHour(at: $0, geometry: geometry)
                    }
                    // Pressing empty space lets go of the block, so Delete cannot reach it.
                    // After the double-click, which it would otherwise swallow.
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0).onChanged { _ in
                            if focusedPiece != nil { focusedPiece = nil }
                        }
                    )
                    // The day headers offer the same without a pointer.
                    .accessibilityHidden(true)

                ForEach(pieces) { piece in
                    let rect = geometry.rect(for: piece)
                    let size = CGSize(
                        width: max(rect.width - Spacing.xxs / 2, 1),
                        height: rect.height
                    )
                    WeekBlockView(
                        piece: piece,
                        day: days[piece.dayIndex],
                        size: size,
                        geometry: geometry,
                        engine: engine,
                        drag: drag,
                        onEvent: { onEvent(piece, $0) },
                        onDragEnded: onDragEnded,
                        focus: $focusedPiece
                    )
                    .frame(width: size.width, height: size.height)
                    .offset(x: rect.minX, y: rect.minY)
                }

                WeekGhostLayer(drag: drag, days: days, geometry: geometry, engine: engine)
            }
            .coordinateSpace(.named(WeekGridGeometry.space))
        }
    }

    private func createGesture(_ geometry: WeekGridGeometry) -> some Gesture {
        DragGesture(minimumDistance: 4, coordinateSpace: .named(WeekGridGeometry.space))
            .onChanged { value in
                let day = days[geometry.dayIndex(atX: value.startLocation.x)]
                drag.update(.create, origin: value.startLocation, original: nil) { _ in
                    engine.newBlockSpan(
                        on: day,
                        fromMinute: geometry.minutes(forHeight: value.startLocation.y),
                        toMinute: geometry.minutes(forHeight: value.location.y)
                    )
                }
            }
            .onEnded { _ in
                if let span = drag.finish()?.proposed {
                    onCreate(span)
                }
            }
    }

    /// A double-click makes an hour from the quarter hour clicked.
    private func createHour(at point: CGPoint, geometry: WeekGridGeometry) {
        let minute = geometry.minutes(forHeight: point.y)
        onCreate(
            engine.newBlockSpan(
                on: days[geometry.dayIndex(atX: point.x)],
                fromMinute: minute,
                toMinute: minute + 60
            )
        )
    }
}
