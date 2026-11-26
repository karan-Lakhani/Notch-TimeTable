import CoreGraphics
import SwiftUI

/// Converts between points in the seven-column canvas and days and minutes.
struct WeekGridGeometry: Equatable {
    /// The name of the canvas's coordinate space, in which all drags are measured.
    static let space = "weekCanvas"

    let columnWidth: CGFloat
    let height: CGFloat

    init(size: CGSize) {
        columnWidth = max(size.width / 7, 1)
        height = max(size.height, 1)
    }

    /// Minutes covered by a vertical distance. Negative upwards.
    func minutes(forHeight points: CGFloat) -> Double {
        Double(points / height) * Double(ScheduleEngine.minutesPerDay)
    }

    func y(atMinute minute: Int) -> CGFloat {
        CGFloat(minute) / CGFloat(ScheduleEngine.minutesPerDay) * height
    }

    func dayIndex(atX x: CGFloat) -> Int {
        min(max(Int((x / columnWidth).rounded(.down)), 0), 6)
    }

    /// Whole columns covered by a horizontal drag of a piece in `dayIndex`, held to the week.
    func dayOffset(forWidth points: CGFloat, from dayIndex: Int) -> Int {
        let offset = Int((points / columnWidth).rounded())
        return min(max(offset, -dayIndex), 6 - dayIndex)
    }

    func rect(for piece: WeekPiece) -> CGRect {
        CGRect(
            x: (CGFloat(piece.dayIndex) + piece.leftFraction) * columnWidth,
            y: piece.topFraction * height,
            width: piece.widthFraction * columnWidth,
            height: piece.heightFraction * height
        )
    }
}
