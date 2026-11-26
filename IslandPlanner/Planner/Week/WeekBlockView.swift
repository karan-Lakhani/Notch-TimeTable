import SwiftUI

/// One block on the grid: drag to move, drag an edge to resize, double-click to edit.
/// With the keyboard: arrows move, Shift or Option arrows resize, Return edits.
struct WeekBlockView: View {
    let piece: WeekPiece
    let day: Date
    let size: CGSize
    let geometry: WeekGridGeometry
    let engine: ScheduleEngine
    let drag: WeekDragModel
    let onEvent: (WeekBlockEvent) -> Void
    let onDragEnded: () -> Void
    /// Shared by all blocks, so pressing one takes focus from another.
    let focus: FocusState<WeekPiece.ID?>.Binding

    @State private var isHovering = false

    private var isFocused: Bool {
        focus.wrappedValue == piece.id
    }

    private var timeText: String {
        guard piece.hasEnd else {
            return piece.span.start.formatted(date: .omitted, time: .shortened)
        }
        return piece.span.clockText(in: engine.calendar)
    }

    private var spokenDescription: String {
        var parts = [piece.title, day.formatted(.dateTime.weekday(.wide).day().month()), timeText]
        if let categoryName = piece.categoryName { parts.append(categoryName) }
        if piece.isFromRoutine { parts.append("from a routine") }
        if piece.isDone { parts.append("done") }
        return parts.joined(separator: ", ")
    }

    var body: some View {
        let handleHeight = min(Spacing.xs, size.height / 4)

        WeekBlockFace(
            piece: piece,
            height: size.height,
            timeText: timeText,
            isHighlighted: isHovering || isFocused
        )
        .opacity(drag.draggedTaskID == piece.taskID ? Opacity.draggedBlock : 1)
        .contentShape(.rect)
        .onHover { isHovering = $0 }
        .animation(Motion.hover, value: isHovering)
        .help("\(piece.title), \(timeText)")
        .gesture(moveGesture)
        .onTapGesture(count: 2) { onEvent(.edit) }
        .overlay(alignment: .top) {
            if !piece.continuesBefore {
                handle(.start, height: handleHeight)
            }
        }
        .overlay(alignment: .bottom) {
            if !piece.continuesAfter {
                handle(.end, height: handleHeight)
            }
        }
        // Focus on mouse-down, edges included. Delete and the arrows act on the focused
        // block, so it must be the one last pressed.
        .simultaneousGesture(
            DragGesture(minimumDistance: 0).onChanged { _ in
                if !isFocused { focus.wrappedValue = piece.id }
            }
        )
        .focusable(interactions: .edit)
        .focused(focus, equals: piece.id)
        .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
            guard let step = WeekStep(key: press.key, modifiers: press.modifiers) else {
                return .ignored
            }
            onEvent(.step(step))
            return .handled
        }
        .onKeyPress(.return) {
            onEvent(.edit)
            return .handled
        }
        .onDeleteCommand { onEvent(.delete) }
        .contextMenu { menu }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenDescription)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { onEvent(.edit) }
        .accessibilityActions {
            commands
            // Flat: VoiceOver's actions rotor does not open submenus.
            steps
            Button("Delete", role: .destructive) { onEvent(.delete) }
        }
    }

    @ViewBuilder
    private var menu: some View {
        commands
        Menu("Move and Resize") {
            steps
        }
        Divider()
        Button("Delete", role: .destructive) { onEvent(.delete) }
    }

    @ViewBuilder
    private var commands: some View {
        Button("Edit") { onEvent(.edit) }
        Button("Duplicate") { onEvent(.duplicate) }
        Button(piece.isDone ? "Mark Not Done" : "Mark Done") { onEvent(.toggleDone) }
    }

    private var steps: some View {
        ForEach(WeekStep.allCases, id: \.self) { step in
            Button(step.title) { onEvent(.step(step)) }
        }
    }

    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .named(WeekGridGeometry.space))
            .onChanged { value in
                drag.update(
                    .move(piece.taskID),
                    origin: value.startLocation,
                    original: piece.span
                ) { original in
                    engine.movedSpan(
                        original ?? piece.span,
                        byDays: geometry.dayOffset(
                            forWidth: value.translation.width,
                            from: piece.dayIndex
                        ),
                        minutes: geometry.minutes(forHeight: value.translation.height)
                    )
                }
            }
            .onEnded { _ in onDragEnded() }
    }

    private func handle(_ edge: GridEdge, height: CGFloat) -> WeekResizeHandle {
        WeekResizeHandle(
            piece: piece,
            edge: edge,
            height: height,
            geometry: geometry,
            engine: engine,
            drag: drag,
            onDragEnded: onDragEnded
        )
    }
}
