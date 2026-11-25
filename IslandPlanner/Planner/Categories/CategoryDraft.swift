import Foundation

/// The editable values of a category.
struct CategoryDraft {
    var name = ""
    var colorHex = CategoryPalette.coursework.hex
    var symbol = "tag"

    init() {}

    init(_ category: Category) {
        name = category.name
        colorHex = category.colorHex
        symbol = category.symbol
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool {
        !trimmedName.isEmpty
    }

    func apply(to category: Category) {
        category.name = trimmedName
        category.colorHex = colorHex
        category.symbol = symbol
    }
}
