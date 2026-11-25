import AppKit
import SwiftData
import SwiftUI

/// Owns the notch UI: decides whether the Island is compact, showing Now/Next or showing the
/// panel, and reacts to the pointer, clicks, screen changes and the clock.
@MainActor
final class IslandController {
    private let modelContainer: ModelContainer
    private let appState: AppState
    private let model: IslandModel

    private var presenter: IslandPresenter?
    /// True while Now/Next or the panel is wanted.
    private var isOpen = false
    private var hoverTask: Task<Void, Never>?
    private var screenTask: Task<Void, Never>?
    private var eventMonitors: [Any] = []
    private var observers: [Task<Void, Never>] = []

    init(modelContainer: ModelContainer, appState: AppState) {
        self.modelContainer = modelContainer
        self.appState = appState
        model = IslandModel(modelContext: modelContainer.mainContext)
    }

    func start() {
        guard presenter == nil else { return }
        model.onShowPanel = { [weak self] in self?.showPanel() }
        model.onOpenPlanner = { [weak self] in self?.openPlanner() }

        let presenter = IslandPresenter(
            modelContainer: modelContainer,
            appState: appState,
            model: model,
            onHover: { [weak self] hovering in self?.hoverChanged(hovering) }
        )
        self.presenter = presenter
        observeSystem()
        presenter.setOpen(false)
    }

    // MARK: - Pointer

    /// Delayed, so brushing past the notch does nothing and a brief slip does not close it.
    private func hoverChanged(_ hovering: Bool) {
        hoverTask?.cancel()
        let delay = if hovering {
            IslandTiming.expandDelay
        } else if isOpen, model.openContent == .panel {
            IslandTiming.panelCollapseDelay
        } else {
            IslandTiming.collapseDelay
        }
        hoverTask = Task { [weak self] in
            do { try await Task.sleep(for: delay) } catch { return }
            if hovering {
                self?.openSummary()
            } else {
                self?.collapse()
            }
        }
    }

    private func openSummary() {
        guard !isOpen else { return }
        model.openContent = .summary
        isOpen = true
        presenter?.setOpen(true)
        installEventMonitors()
    }

    private func showPanel() {
        hoverTask?.cancel()
        withAnimation(presenter?.morphAnimation) {
            model.openContent = .panel
        }
        isOpen = true
        presenter?.setOpen(true)
        installEventMonitors()
    }

    /// `openContent` is left alone, so a closing panel does not change shape on the way out.
    private func collapse() {
        hoverTask?.cancel()
        removeEventMonitors()
        // Even when already closed: a click on the compact Island also takes the keyboard.
        presenter?.releaseKeyboard()
        guard isOpen else { return }
        isOpen = false
        presenter?.setOpen(false)
    }

    private func openPlanner() {
        collapse()
        appState.openPlanner()
    }

    // MARK: - Clicks and keys while open

    private func installEventMonitors() {
        guard eventMonitors.isEmpty else { return }
        let mouse: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        let monitors = [
            // Clicks delivered to other apps, including through the clear part of our window.
            NSEvent.addGlobalMonitorForEvents(matching: mouse) { [weak self] _ in
                self?.collapse()
            },
            NSEvent.addLocalMonitorForEvents(matching: mouse) { [weak self] event in
                self?.clicked(event)
                return event
            },
            // Keys only arrive while the Island's panel is key, that is after a click on it.
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, event.keyCode == IslandKeyCode.escape,
                      event.window === self.presenter?.window
                else { return event }
                self.collapse()
                return nil
            },
        ]
        eventMonitors = monitors.compactMap(\.self)
    }

    /// A click delivered to this app.
    private func clicked(_ event: NSEvent) {
        guard let window = presenter?.window, event.window === window else {
            // One of our other windows, such as the Planner or the menu bar item.
            collapse()
            return
        }
        // The library's empty band beside the notch, where the compact Island was a moment
        // ago, is outside our content, so no view there can take the click.
        if event.type == .leftMouseDown, model.openContent == .summary,
           let notchHeight = window.screen?.safeAreaInsets.top,
           IslandHitArea.topBand(windowSize: window.frame.size, notchHeight: notchHeight)
               .contains(event.locationInWindow) {
            showPanel()
        }
    }

    private func removeEventMonitors() {
        eventMonitors.forEach(NSEvent.removeMonitor)
        eventMonitors = []
    }

    // MARK: - System changes

    private func observeSystem() {
        observe(NSApplication.didChangeScreenParametersNotification) { $0.screensChanged() }
        observe(.NSSystemClockDidChange) { $0.model.refresh() }
        observe(.NSSystemTimeZoneDidChange) { $0.model.refresh() }
        observe(.NSCalendarDayChanged) { $0.model.refresh() }

        let workspace = NSWorkspace.shared.notificationCenter
        observe(NSWorkspace.didWakeNotification, in: workspace) {
            $0.model.refresh()
            $0.screensChanged()
        }
        observe(NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, in: workspace) {
            $0.presenter?.updateMotion()
        }
    }

    /// Some of these are posted off the main thread; the task brings them back to it.
    private func observe(
        _ name: Notification.Name,
        in center: NotificationCenter = .default,
        perform action: @escaping @MainActor (IslandController) -> Void
    ) {
        // Subscribed here, so nothing posted before the task first runs is missed. Only the
        // name is passed on, because a Notification cannot cross actors.
        let notifications = center.notifications(named: name).map(\.name)
        observers.append(Task { [weak self] in
            for await _ in notifications {
                guard let self else { return }
                action(self)
            }
        })
    }

    /// DynamicNotchKit rebuilds its window on the first screen whenever screens change, so
    /// wait for that and for the burst of notifications to end, then put things right.
    private func screensChanged() {
        screenTask?.cancel()
        screenTask = Task { [weak self] in
            do { try await Task.sleep(for: IslandTiming.screenSettleDelay) } catch { return }
            self?.collapse()
            self?.presenter?.rebuild()
        }
    }
}
