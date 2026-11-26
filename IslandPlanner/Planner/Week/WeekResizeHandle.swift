import SwiftUI

/// The invisible strip along a block's top or bottom that drags that edge.
struct WeekResizeHandle: View {
    let piece: WeekPiece
    let edge: GridEdge
    let height: CGFloat
    let geometry: WeekGridGeometry
    let engine: ScheduleEngine
    let drag: WeekDragModel
    let onDragEnded: () -> Void

    var body: some View {
        Color.clear
            .frame(height: height)
            .contentShape(.rect)
            .modifier(ResizeCursor())
            .gesture(
                DragGesture(minimumDistance: 1, coordinateSpace: .named(WeekGridGeometry.space))
                    .onChanged { value in
                        drag.update(
                            .resize(piece.taskID, edge),
                            origin: value.startLocation,
                            original: piece.span
                        ) { original in
                            engine.resizedSpan(
                                original ?? piece.span,
                                edge: edge,
                                byMinutes: geometry.minutes(forHeight: value.translation.height)
                            )
                        }
                    }
                    .onEnded { _ in onDragEnded() }
            )
            // Resizing has its own actions on the block.
            .accessibilityHidden(true)
    }
}
