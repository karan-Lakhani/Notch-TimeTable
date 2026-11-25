/// Default category colours (CLAUDE.md §5). Use these raw for fills, dots and bars;
/// for text, go through `RGBColor.readable(on:)`.
enum CategoryPalette: String, CaseIterable, Sendable {
    case coursework = "#5E5CE6"
    case jobHunt = "#30D158"
    case linkedIn = "#0A84FF"
    case clientWork = "#FF9F0A"
    case health = "#FF375F"
    case personal = "#BF5AF2"

    var hex: String { rawValue }
}
