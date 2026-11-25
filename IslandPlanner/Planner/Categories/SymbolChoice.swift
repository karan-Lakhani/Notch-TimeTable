/// The SF Symbols offered for categories, each with a spoken name.
struct SymbolChoice: Identifiable {
    let symbol: String
    let name: String

    var id: String { symbol }

    static let all: [SymbolChoice] = [
        SymbolChoice(symbol: "tag", name: "Tag"),
        SymbolChoice(symbol: "graduationcap", name: "Graduation cap"),
        SymbolChoice(symbol: "book", name: "Book"),
        SymbolChoice(symbol: "briefcase", name: "Briefcase"),
        SymbolChoice(symbol: "text.bubble", name: "Speech bubble"),
        SymbolChoice(symbol: "envelope", name: "Envelope"),
        SymbolChoice(symbol: "person", name: "Person"),
        SymbolChoice(symbol: "person.2", name: "Two people"),
        SymbolChoice(symbol: "heart", name: "Heart"),
        SymbolChoice(symbol: "figure.run", name: "Runner"),
        SymbolChoice(symbol: "dumbbell", name: "Dumbbell"),
        SymbolChoice(symbol: "fork.knife", name: "Fork and knife"),
        SymbolChoice(symbol: "bed.double", name: "Bed"),
        SymbolChoice(symbol: "house", name: "House"),
        SymbolChoice(symbol: "cart", name: "Shopping cart"),
        SymbolChoice(symbol: "dollarsign.circle", name: "Money"),
        SymbolChoice(symbol: "laptopcomputer", name: "Laptop"),
        SymbolChoice(symbol: "hammer", name: "Hammer"),
        SymbolChoice(symbol: "paintbrush", name: "Paintbrush"),
        SymbolChoice(symbol: "music.note", name: "Music note"),
        SymbolChoice(symbol: "airplane", name: "Aeroplane"),
        SymbolChoice(symbol: "gamecontroller", name: "Game controller"),
        SymbolChoice(symbol: "leaf", name: "Leaf"),
        SymbolChoice(symbol: "star", name: "Star"),
    ]
}
