import SwiftData
import SwiftUI

/// Chooses a category by `id`, or none.
struct CategoryPicker: View {
    @Binding var categoryID: UUID?

    @Query(sort: \Category.sortOrder) private var categories: [Category]

    var body: some View {
        Picker("Category", selection: $categoryID) {
            Text("No category").tag(UUID?.none)
            ForEach(categories) { category in
                Label(category.name, systemImage: category.symbol)
                    .tag(UUID?.some(category.id))
            }
        }
    }
}
