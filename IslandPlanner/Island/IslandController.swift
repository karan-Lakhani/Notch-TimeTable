import AppKit
import Combine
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
    private var clickMonitors: [Any] = []
    private var cancellables: Set<AnyCancellable> = []

    init(modelContainer: ModelContainer, appState: AppState) {
        self.modelContainer = modelContainer
        self.appState = appState
        model = IslandModel(modelContext: modelContainer.mainContext)
    }

    func start() {
        guard presenter == nil else { return }
        model.onShowPanel = { [weak self] in self?.showPanel() }
        model.onDismiss = { [weak self] in self?.collapse() }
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
    }

    private func showPanel() {
        hoverTask?.cancel()
        withAnimation(presenter?.morphAnimation) {
            model.openContent = .panel
        }
        isOpen = true
        presenter?.setOpen(true)
        installClickMonitors()
    }

    /// `openContent` is left alone, so a closing panel does not change shape on the way out.
    private func collapse() {
        hoverTask?.cancel()
        removeClickMonitors()
        guard isOpen else { return }
        isOpen = false
        presenter?.setOpen(false)
    }

    private func openPlanner() {
        collapse()
        appState.openPlanner()
    }

    // MARK: - Click outside

    private func installClickMonitors() {
        guard clickMonitors.isEmpty else { return }
        let mask: NSEvent.EventTypeMask = [.leftMouseDown, .rightMouseDown, .otherMouseDown]
        // Clicks delivered to other apps, including through the clear part of our window.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            self?.collapse()
        }) {
            clickMonitors.append(global)
        }
        // Clicks in our own other windows, such as the Planner or the menu bar item.
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            if let self, event.window !== self.presenter?.window {
                self.collapse()
            }
            return event
        }) {
            clickMonitors.append(local)
        }
    }

    private func removeClickMonitors() {
        clickMonitors.forEach(NSEvent.removeMonitor)
        clickMonitors = []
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

    /// Some of these are posted off the main thread, so hop there first.
    private func observe(
        _ name: Notification.Name,
        in center: NotificationCenter = .default,
        perform action: @escaping @MainActor (IslandController) -> Void
    ) {
        center.publisher(for: name)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    action(self)
                }
            }
            .store(in: &cancellables)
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
