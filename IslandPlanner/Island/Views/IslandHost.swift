import SwiftData
import SwiftUI

/// Gives a piece of Island content what a SwiftUI scene would: the store, the shared state,
/// the calendar and a dark appearance. DynamicNotchKit hosts content outside any scene.
struct IslandHost<Content: View>: View {
    let modelContainer: ModelContainer
    let appState: AppState
    let model: IslandModel
    let content: Content

    var body: some View {
        content
            .foregroundStyle(Palette.islandPrimaryText)
            .environment(appState)
            .environment(model)
            .environment(\.calendar, appState.calendar)
            .environment(\.colorScheme, .dark)
            .modelContainer(modelContainer)
    }
}
