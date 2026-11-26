import SwiftUI

/// How a block looks: an accent bar, title and time over a tint of the category colour.
struct WeekBlockFace: View {
    let piece: WeekPiece
    let height: CGFloat
    let timeText: String
    let isHighlighted: Bool

    private var tint: Color {
        piece.colorHex.map { Color(storedHex: $0) } ?? .secondary
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CornerRadius.chip)

        // Top-aligned, so a tall block's title is where the block begins.
        HStack(alignment: .top, spacing: Spacing.xxs) {
            Rectangle()
                .fill(tint)
                .frame(width: Spacing.xxs)
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Spacing.xxs) {
                    if piece.isDone {
                        Image(systemName: "checkmark.circle.fill")
                    }
                    if piece.isFromRoutine {
                        Image(systemName: "repeat")
                    }
                    Text(piece.title)
                        .fontWeight(.semibold)
                        .strikethrough(piece.isDone)
                }
                // A second line only where the block is tall enough for it.
                if height >= Spacing.xl {
                    Text(timeText)
                        .foregroundStyle(.secondary)
                }
            }
            .font(Typography.caption)
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background {
            // Opaque underneath so grid lines do not show through the tint.
            shape.fill(.background)
            shape.fill(tint.opacity(isHighlighted ? 0.34 : 0.2))
        }
        .clipShape(shape)
        .overlay {
            shape.strokeBorder(tint.opacity(isHighlighted ? 1 : 0.4))
        }
        .opacity(piece.isDone ? 0.65 : 1)
    }
}
