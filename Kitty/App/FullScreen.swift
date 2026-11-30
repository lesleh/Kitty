import AppKit

/// Notices when another app fills the pet's screen, as a full-screen app, video or game does.
enum FullScreen {
    struct Window {
        /// In screen coordinates with the origin at the top-left of the main screen, as Core Graphics reports them.
        let bounds: CGRect
        /// 0 for normal app windows. Menus, the Dock and floating windows sit on higher layers.
        let layer: Int
        let processID: pid_t
    }

    /// The layer the menu bar icons (clock, Wi-Fi and the rest) sit on.
    static let menuBarIconLayer = Int(CGWindowLevelForKey(.statusWindow))
    /// The layer of the Dock's window, which covers each desktop but is absent from full-screen spaces.
    static let dockLayer = Int(CGWindowLevelForKey(.dockWindow))

    /// Whether another app has `screen` to itself. `screen` is in AppKit coordinates (origin at the bottom-left
    /// of the main screen).
    ///
    /// A full-screen app gets a space of its own, without the menu bar icons or the Dock's window. Its window
    /// can be any size: Screen Sharing, for one, leaves black bars to keep the remote screen's shape. So this
    /// looks for that space, rather than for a window of a certain size. A borderless window over the whole
    /// screen, as games and players make, counts too.
    static func isCovered(
        _ screen: CGRect, by windows: [Window], mainScreenHeight: CGFloat, ownProcessID: pid_t, dockProcessID: pid_t?
    ) -> Bool {
        let area = CGRect(x: screen.minX, y: mainScreenHeight - screen.maxY, width: screen.width, height: screen.height)
        let appWindows = windows.filter { $0.processID != ownProcessID && $0.layer == 0 && $0.bounds.intersects(area) }
        guard !appWindows.isEmpty else { return false }

        if appWindows.contains(where: { $0.bounds.contains(area.insetBy(dx: 2, dy: 2)) }) { return true }

        // Matched by their centres: macOS can report a menu bar icon a little past the edge of its screen.
        let menuBar = CGRect(x: area.minX, y: area.minY, width: area.width, height: 40)
        let menuBarIcons = windows.contains { $0.layer == menuBarIconLayer && menuBar.contains(centre($0.bounds)) }
        let dock = windows.contains {
            $0.layer == dockLayer && $0.processID == dockProcessID && area.contains(centre($0.bounds))
        }
        return !menuBarIcons && !dock
    }

    private static func centre(_ rect: CGRect) -> CGPoint { CGPoint(x: rect.midX, y: rect.midY) }

    /// The Dock's process, to tell its window apart from others on the same layer.
    static func dockProcessID() -> pid_t? {
        NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier
    }

    /// The windows on screen now. Positions need no permission; window titles would, and are not read.
    static func windowsOnScreen() -> [Window] {
        let options: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { info in
            guard let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
                let bounds = CGRect(dictionaryRepresentation: boundsInfo),
                let layer = info[kCGWindowLayer as String] as? Int,
                let processID = info[kCGWindowOwnerPID as String] as? pid_t
            else { return nil }
            return Window(bounds: bounds, layer: layer, processID: processID)
        }
    }
}
