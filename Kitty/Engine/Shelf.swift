import CoreGraphics
import Foundation

/// The top of the Dock, where the pet lives. Screen points, y pointing up.
struct Shelf: Equatable {
    /// The height of the Dock's top edge: the bottom of the pet's window, and the ground the ball rolls on.
    var ground: CGFloat
    /// From the Dock's left end to its right end.
    var span: ClosedRange<CGFloat>

    /// Where the centre of a window `width` wide can be with the whole window over the shelf.
    func centres(width: CGFloat) -> ClosedRange<CGFloat> {
        let lowest = span.lowerBound + width / 2
        return lowest...max(lowest, span.upperBound - width / 2)
    }

    /// The shelf on the Dock's screen. `screen` and `visible` are the screen's whole and visible frames.
    ///
    /// With the Dock along the bottom, the pet sits on its top edge, between its ends. A hidden Dock leaves the
    /// pet on the bottom of the screen, still between where the ends would be. With the Dock at the side, or
    /// its layout unknown, the pet has the whole width of the visible screen.
    static func on(screen: CGRect, visible: CGRect, dock: DockLayout?) -> Shelf {
        let ground = visible.minY
        guard let dock, dock.edge == .bottom else { return Shelf(ground: ground, span: visible.minX...visible.maxX) }
        let width = min(dock.width, visible.width)
        let left = (screen.midX - width / 2).rounded()
        return Shelf(ground: ground, span: left...(left + width.rounded()))
    }
}

/// The Dock as its settings and the running apps describe it, for working out how wide it is.
struct DockLayout: Equatable {
    enum Edge { case bottom, left, right }

    var edge: Edge
    /// The icon size set in the Dock's settings, in points.
    var tileSize: CGFloat
    /// Slots as wide as an icon. A small spacer counts as half.
    var tiles: CGFloat
    /// The lines between the apps, the recent apps, and the folders and Trash.
    var dividers: Int

    /// Measured from a screenshot of the Dock on macOS 26 at icon size 62: 66 points from one icon to the next,
    /// 28 more for each divider and 7 at each end. Every part grows with the icon size.
    var width: CGFloat { tileSize / 62 * (tiles * 66 + CGFloat(dividers) * 28 + 2 * 7) }

    /// The Dock's icon size when its settings have none.
    static let defaultTileSize: CGFloat = 48
    static let finder = "com.apple.finder"

    /// Works out the layout from the Dock's settings, as `defaults read com.apple.dock` shows them, and the
    /// bundle identifiers of the running apps that show in the Dock. Nil when the settings have no apps, as
    /// when they could not be read.
    init?(settings: [String: Any], running: [String]) {
        guard let pinned = settings["persistent-apps"] as? [[String: Any]] else { return nil }
        edge =
            switch settings["orientation"] as? String {
            case "left": .left
            case "right": .right
            default: .bottom
            }
        tileSize = (settings["tilesize"] as? NSNumber).map { CGFloat($0.doubleValue) } ?? Self.defaultTileSize

        let pinnedIDs = Set(pinned.compactMap(Self.bundleID))
        let pinnedSlots = pinned.reduce(CGFloat(0)) { $0 + Self.slots($1) }
        // Finder is always first, whether or not it is in the settings.
        let finder: CGFloat = pinnedIDs.contains(Self.finder) ? 0 : 1
        var unpinned = Set(running.filter { $0 != Self.finder && !pinnedIDs.contains($0) })
        let showsRecents = settings["show-recents"] as? Bool ?? true
        if showsRecents {
            let recent = (settings["recent-apps"] as? [[String: Any]] ?? []).compactMap(Self.bundleID)
            unpinned.formUnion(recent.filter { !pinnedIDs.contains($0) })
        }
        let others = (settings["persistent-others"] as? [[String: Any]] ?? []).reduce(CGFloat(0)) {
            $0 + Self.slots($1)
        }
        // The Trash is always last.
        tiles = finder + pinnedSlots + CGFloat(unpinned.count) + others + 1
        // With recent apps shown, the running apps that are not kept in the Dock sit between 2 dividers.
        dividers = showsRecents && !unpinned.isEmpty ? 2 : 1
    }

    init(edge: Edge, tileSize: CGFloat, tiles: CGFloat, dividers: Int) {
        self.edge = edge
        self.tileSize = tileSize
        self.tiles = tiles
        self.dividers = dividers
    }

    nonisolated private static func bundleID(_ tile: [String: Any]) -> String? {
        (tile["tile-data"] as? [String: Any])?["bundle-identifier"] as? String
    }

    nonisolated private static func slots(_ tile: [String: Any]) -> CGFloat {
        tile["tile-type"] as? String == "small-spacer-tile" ? 0.5 : 1
    }
}
