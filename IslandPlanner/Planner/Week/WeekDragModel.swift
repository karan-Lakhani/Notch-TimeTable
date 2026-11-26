import CoreGraphics
import Foundation
import Observation

/// The drag in progress on the week grid. It holds ids and spans, never tasks.
@MainActor
@Observable
final class WeekDragModel {
    enum Kind: Equatable {
        case create
        case move(UUID)
        case resize(UUID, GridEdge)

        var isResize: Bool {
            if case .resize = self { true } else { false }
        }

        var taskID: UUID? {
            switch self {
            case .create: nil
            case .move(let id), .resize(let id, _): id
            }
        }
    }

    struct Drag: Equatable {
        let kind: Kind
        /// Where the gesture began, which tells one gesture from the next.
        let origin: CGPoint
        /// The block's span when the drag began.
        let original: DateInterval?
        /// Where the block would land now.
        var proposed: DateInterval
    }

    private(set) var drag: Drag?
    /// Changes only when a drag starts or ends, so blocks are not redrawn on every step.
    private(set) var draggedTaskID: UUID?

    /// Moves the drag on. `original` is read only when a new gesture begins; `proposal`
    /// receives the span captured then.
    func update(
        _ kind: Kind,
        origin: CGPoint,
        original: DateInterval?,
        proposal: (DateInterval?) -> DateInterval
    ) {
        let isSameGesture = drag?.kind == kind && drag?.origin == origin
        let captured = isSameGesture ? drag?.original : original
        let next = Drag(kind: kind, origin: origin, original: captured, proposed: proposal(captured))
        if drag != next { drag = next }
        if draggedTaskID != kind.taskID { draggedTaskID = kind.taskID }
    }

    /// Ends the drag and returns it.
    func finish() -> Drag? {
        let finished = drag
        cancel()
        return finished
    }

    func cancel() {
        if drag != nil { drag = nil }
        if draggedTaskID != nil { draggedTaskID = nil }
    }
}
