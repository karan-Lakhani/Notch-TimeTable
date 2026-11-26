/// One day's part of a block, before side-by-side columns are assigned.
struct GridPiece {
    let task: TaskItem
    let start: Int
    let end: Int
    let continuesBefore: Bool
    let continuesAfter: Bool
    let hasEnd: Bool
}
