import AppKit

/// Reads the Dock as it is now. macOS has no public way to ask where the Dock's ends are without the
/// Accessibility permission, so its width is worked out from its settings and the running apps.
enum Dock {
    private static let domain = "com.apple.dock" as CFString
    private static let keys = [
        "persistent-apps", "persistent-others", "recent-apps", "show-recents", "tilesize", "orientation",
    ]

    /// The Dock's layout now, or nil if its settings cannot be read. The app's entitlements allow reading them.
    static func layout() -> DockLayout? {
        CFPreferencesAppSynchronize(domain)
        var settings: [String: Any] = [:]
        for key in keys {
            if let value = CFPreferencesCopyAppValue(key as CFString, domain) { settings[key] = value }
        }
        let running = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier)
        return DockLayout(settings: settings, running: running)
    }

    /// The screen the pet lives on: the one the Dock is on, or the main screen while the Dock is hidden.
    static func screen() -> NSScreen? {
        let screens = NSScreen.screens
        return screens.first { hasDock($0) } ?? screens.first
    }

    /// Whether the Dock takes a strip off the bottom or a side of the screen. A hidden Dock leaves a few points.
    private static func hasDock(_ screen: NSScreen) -> Bool {
        let whole = screen.frame
        let visible = screen.visibleFrame
        return visible.minY - whole.minY > 20 || visible.minX - whole.minX > 20 || whole.maxX - visible.maxX > 20
    }
}
