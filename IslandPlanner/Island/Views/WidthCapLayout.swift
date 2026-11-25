import SwiftUI

/// Proposes at most `maxWidth` to its one subview, so text truncates even inside
/// `fixedSize()`, which DynamicNotchKit applies to all content.
struct WidthCapLayout: Layout {
    let maxWidth: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let capped = ProposedViewSize(
            width: min(proposal.width ?? maxWidth, maxWidth),
            height: proposal.height
        )
        return subviews.first?.sizeThatFits(capped) ?? .zero
    }

    func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout Void
    ) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}
