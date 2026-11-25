import SwiftUI

/// A grid of the category symbols.
struct SymbolPicker: View {
    @Binding var symbol: String

    private let columns = [GridItem(.adaptive(minimum: Spacing.xl), spacing: Spacing.xs)]

    var body: some View {
        LazyVGrid(columns: columns, spacing: Spacing.xs) {
            ForEach(SymbolChoice.all) { choice in
                SymbolCell(choice: choice, isSelected: symbol == choice.symbol) {
                    symbol = choice.symbol
                }
            }
        }
    }
}
