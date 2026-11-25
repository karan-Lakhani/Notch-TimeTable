import SwiftUI

/// The preset category colours plus a custom colour well. Writes `#RRGGBB`.
struct ColorSwatchPicker: View {
    @Binding var colorHex: String

    @State private var customColor: Color

    init(colorHex: Binding<String>) {
        _colorHex = colorHex
        // A one-time seed: afterwards the well only drives the binding.
        _customColor = State(initialValue: Color(storedHex: colorHex.wrappedValue))
    }

    var body: some View {
        HStack(spacing: Spacing.xs) {
            ForEach(CategoryPalette.allCases, id: \.self) { preset in
                ColorSwatch(preset: preset, isSelected: colorHex == preset.hex) {
                    colorHex = preset.hex
                    customColor = Color(storedHex: preset.hex)
                }
            }
            ColorPicker("Custom colour", selection: $customColor, supportsOpacity: false)
                .labelsHidden()
                .help("Custom colour")
        }
        .onChange(of: customColor) { _, newColor in
            if let hex = RGBColor(newColor)?.hex {
                colorHex = hex
            }
        }
    }
}
