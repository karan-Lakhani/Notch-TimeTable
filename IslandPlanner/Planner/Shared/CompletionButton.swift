import SwiftUI

/// The round check used for tasks and milestones. Hovering previews the tick.
struct CompletionButton: View {
    /// Names the object in the button's title.
    let name: String
    let isDone: Bool
    let action: () -> Void

    @State private var isHovering = false

    private var symbol: String {
        if isDone { return "checkmark.circle.fill" }
        return isHovering ? "checkmark.circle" : "circle"
    }

    private var actionName: String {
        isDone ? "Mark \(name) not done" : "Mark \(name) done"
    }

    var body: some View {
        Button(actionName, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .buttonStyle(.plain)
            .font(.title3)
            .foregroundStyle(isDone ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            .contentTransition(.symbolEffect(.replace))
            .onHover { isHovering = $0 }
            .help(actionName)
    }
}
