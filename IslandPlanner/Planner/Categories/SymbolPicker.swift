import SwiftUI

/// A grid of the category symbols.
struct SymbolPicker: View {
    @Binding var symbol: String

    private static let columns = 8

    private var rows: [[SymbolChoice]] {
        stride(from: 0, to: SymbolChoice.all.count, by: Self.columns).map { start in
            Array(SymbolChoice.all.dropFirst(start).prefix(Self.columns))
        }
    }

    var body: some View {
        // Not lazy, so the sheet can measure its full height.
        Grid(horizontalSpacing: Spacing.xs, verticalSpacing: Spacing.xs) {
            ForEach(rows, id: \.first?.id) { row in
                GridRow {
                    ForEach(row) { choice in
                        SymbolCell(choice: choice, isSelected: symbol == choice.symbol) {
                            symbol = choice.symbol
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
    }
}
