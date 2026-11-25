import AppKit

extension NSScreen {
    /// The screen with the camera housing, if one is attached and awake.
    static var notched: NSScreen? {
        screens.first { screen in
            screen.safeAreaInsets.top > 0
                && screen.auxiliaryTopLeftArea != nil
                && screen.auxiliaryTopRightArea != nil
        }
    }
}
