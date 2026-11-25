import SwiftUI

/// The round check. Hovering previews the tick.
struct IslandCompleteButton: View {
    /// Names the task in the button's title.
    let name: String
    let isDone: Bool
    let tint: Color
    let action: () -> Void

    @State private var isHovering = false

    private var symbol: String {
        if isDone { return "checkmark.circle.fill" }
        return isHovering ? "checkmark.circle" : "circle"
    }

    private var title: String {
        isDone ? "Mark \(name) not done" : "Mark \(name) done"
    }

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.title2)
                .foregroundStyle(tint)
                .contentTransition(.symbolEffect(.replace))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .help(title)
    }
}
