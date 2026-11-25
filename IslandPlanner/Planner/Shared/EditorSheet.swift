import SwiftUI

/// The frame every editor sheet shares: a title, a form, then Cancel and Save.
struct EditorSheet<Content: View>: View {
    let title: String
    let canSave: Bool
    /// Returns false to keep the sheet open.
    let save: () -> Bool
    @ViewBuilder let content: Content

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(title)
                .font(Typography.screenTitle)
                .accessibilityAddTraits(.isHeader)
                .padding(.horizontal, Spacing.l)
                .padding(.top, Spacing.l)

            Form {
                content
            }
            .formStyle(.grouped)
            // The form is a scroll view; this gives it the height of its rows.
            .fixedSize(horizontal: false, vertical: true)

            HStack {
                Spacer()
                Button("Cancel", role: .cancel) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
                Button("Save") {
                    if save() {
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
            .padding([.horizontal, .bottom], Spacing.l)
        }
        .frame(width: PlannerLayout.sheetWidth)
    }
}
