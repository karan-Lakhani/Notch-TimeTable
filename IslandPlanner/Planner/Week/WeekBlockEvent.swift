/// What a block asks of the grid.
enum WeekBlockEvent {
    case edit
    case duplicate
    case toggleDone
    case delete
    case step(WeekStep)
}
