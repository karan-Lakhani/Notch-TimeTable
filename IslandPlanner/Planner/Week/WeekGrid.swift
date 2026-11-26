import SwiftUI

/// The scrolling time grid: hour labels beside the seven columns.
struct WeekGrid: View {
    let pieces: [WeekPiece]
    let days: [Date]
    let now: Date
    let engine: ScheduleEngine
    let drag: WeekDragModel
    let onCreate: (DateInterval) -> Void
    let onEvent: (WeekPiece, WeekBlockEvent) -> Void
    let onDragEnded: () -> Void

    /// Scrolled to on opening, so the working day is in view.
    private static let firstHourShown = 7

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                HStack(alignment: .top, spacing: 0) {
                    WeekHourGutter(day: days[0], engine: engine)
                    WeekCanvas(
                        pieces: pieces,
                        days: days,
                        now: now,
                        engine: engine,
                        drag: drag,
                        onCreate: onCreate,
                        onEvent: onEvent,
                        onDragEnded: onDragEnded
                    )
                    .frame(height: PlannerLayout.weekHourHeight * 24)
                }
            }
            // A scroller would narrow the columns and put them out of line with the headers.
            .scrollIndicators(.never)
            .onAppear {
                proxy.scrollTo(Self.firstHourShown, anchor: .top)
            }
        }
    }
}
