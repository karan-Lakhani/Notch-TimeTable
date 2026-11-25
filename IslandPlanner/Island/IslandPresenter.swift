import AppKit
import Combine
import DynamicNotchKit
import SwiftData
import SwiftUI

/// Puts the one DynamicNotch where it is wanted: on the notched screen, compact or expanded,
/// or nowhere when no screen has a notch.
///
/// Transitions run one at a time, always towards the latest request, because overlapping
/// calls into DynamicNotchKit race each other.
@MainActor
final class IslandPresenter {
    private typealias Notch = DynamicNotch<
        IslandHost<IslandExpandedView>,
        IslandHost<IslandCompactLeadingView>,
        IslandHost<IslandCompactTrailingView>
    >

    /// What has been applied, tracked here because the library keeps its state private.
    private enum Presentation {
        case hidden
        case compact
        case expanded
    }

    /// One instance for the life of the app: the library never releases one.
    private let notch: Notch
    private var applied = Presentation.hidden
    private var wantsOpen = false
    private var needsRebuild = false
    private var transition: Task<Void, Never>?
    private var hover: AnyCancellable?

    var window: NSWindow? {
        notch.windowController?.window
    }

    var morphAnimation: Animation {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion ? Motion.hover : Motion.islandMorph
    }

    init(
        modelContainer: ModelContainer,
        appState: AppState,
        model: IslandModel,
        onHover: @escaping @MainActor (Bool) -> Void
    ) {
        func host<Content: View>(_ content: Content) -> IslandHost<Content> {
            IslandHost(
                modelContainer: modelContainer,
                appState: appState,
                model: model,
                content: content
            )
        }
        // Always the notch style: there is deliberately no floating fallback. `keepVisible`
        // is left out because it would stall hiding while the pointer is over the Island.
        notch = Notch(
            hoverBehavior: [.hapticFeedback, .increaseShadow],
            style: .notch(
                topCornerRadius: IslandLayout.notchTopRadius,
                bottomCornerRadius: IslandLayout.notchBottomRadius
            ),
            expanded: { host(IslandExpandedView()) },
            compactLeading: { host(IslandCompactLeadingView()) },
            compactTrailing: { host(IslandCompactTrailingView()) }
        )
        updateMotion()
        hover = notch.$isHovering
            .removeDuplicates()
            .dropFirst()
            .sink { hovering in onHover(hovering) }
    }

    func updateMotion() {
        let animation = morphAnimation
        notch.transitionConfiguration = DynamicNotchTransitionConfiguration(
            openingAnimation: animation,
            closingAnimation: animation,
            conversionAnimation: animation,
            // Without this, compact and expanded go through a hidden state.
            skipIntermediateHides: true
        )
    }

    /// Hands the keyboard back if a click made the Island's panel key. Ordering a key window
    /// out is what returns focus; ordering it front again does not take it.
    func releaseKeyboard() {
        guard let window, window.isKeyWindow else { return }
        window.orderOut(nil)
        window.orderFrontRegardless()
    }

    func setOpen(_ open: Bool) {
        wantsOpen = open
        reconcile()
    }

    /// Discards the window and shows it again on whichever screen now has the notch.
    func rebuild() {
        needsRebuild = true
        reconcile()
    }

    private func reconcile() {
        guard transition == nil else { return }
        transition = Task {
            defer { transition = nil }
            while true {
                if needsRebuild {
                    needsRebuild = false
                    await tearDown()
                    continue
                }
                let screen = NSScreen.notched
                let wanted: Presentation =
                    screen == nil ? .hidden : (wantsOpen ? .expanded : .compact)
                guard wanted != applied else { return }
                if let screen, wanted == .expanded {
                    await notch.expand(on: screen)
                    applied = .expanded
                } else if let screen, wanted == .compact {
                    await notch.compact(on: screen)
                    applied = .compact
                } else {
                    await tearDown()
                }
            }
        }
    }

    private func tearDown() async {
        await notch.hide()
        // After a screen change the library can leave a window up even while hidden.
        notch.windowController?.close()
        notch.windowController = nil
        applied = .hidden
    }
}
