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

    /// Whether another app has `screen` to itself. `screen` is in AppKit coordinates (origin at the bottom-left
    /// of the main screen). `notchHeight` is the screen's top safe-area inset: 0 on screens without a notch.
    static func isCovered(
        _ screen: CGRect, notchHeight: CGFloat, by windows: [Window], mainScreenHeight: CGFloat, ownProcessID: pid_t
    ) -> Bool {
        let area = CGRect(x: screen.minX, y: mainScreenHeight - screen.maxY, width: screen.width, height: screen.height)
        let others = windows.filter { $0.processID != ownProcessID && $0.layer == 0 }

        // A window over the whole screen, as borderless games and players make, and as full screen looks
        // on a screen without a notch.
        if others.contains(where: { fills($0.bounds, area, fromTop: 0) }) { return true }

        // On a screen with a notch, a full-screen app leaves the strip beside the notch empty, so its window
        // starts below it. A desktop window zoomed to fill the screen is the same size, but on a desktop the
        // menu bar icons are showing, and in full screen they are not.
        guard notchHeight > 0 else { return false }
        let topStrip = CGRect(x: area.minX, y: area.minY, width: area.width, height: notchHeight)
        let menuBarShowing = windows.contains { $0.layer == menuBarIconLayer && $0.bounds.intersects(topStrip) }
        return !menuBarShowing && others.contains { fills($0.bounds, area, fromTop: notchHeight) }
    }

    /// Whether `bounds` covers `area` from `fromTop` points down, give or take 2 points for rounding.
    private static func fills(_ bounds: CGRect, _ area: CGRect, fromTop: CGFloat) -> Bool {
        bounds.minX <= area.minX + 2 && bounds.maxX >= area.maxX - 2
            && bounds.minY <= area.minY + fromTop + 2 && bounds.maxY >= area.maxY - 2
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
