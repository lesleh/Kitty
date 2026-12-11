import CoreGraphics
import Foundation
import Testing

@testable import Kitty

struct ShelfTests {
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    private let visible = CGRect(x: 0, y: 88, width: 1728, height: 996)

    private static func app(_ id: String) -> [String: Any] {
        ["tile-type": "file-tile", "tile-data": ["bundle-identifier": id]]
    }

    /// A Dock measured from a screenshot: 10 apps kept in it, a folder, icon size 62, no recent apps.
    private let measured: [String: Any] = [
        "persistent-apps": (0..<10).map { app("app.\($0)") },
        "persistent-others": [["tile-type": "directory-tile"]],
        "show-recents": false,
        "tilesize": 62,
    ]
    /// Finder and 3 more apps open that are not kept in the Dock, as on the day it was measured.
    private let running = [DockLayout.finder, "app.0", "open.1", "open.2", "open.3"]

    @Test func worksOutTheWidthOfAMeasuredDock() throws {
        let dock = try #require(DockLayout(settings: measured, running: running))
        #expect(dock.tiles == 16)
        #expect(dock.dividers == 1)
        // The screenshot showed 1,100 points, give or take a point at each end.
        #expect(abs(dock.width - 1100) <= 2)
    }

    @Test func sitsOnTopOfTheDockBetweenItsEnds() throws {
        let dock = try #require(DockLayout(settings: measured, running: running))
        let shelf = Shelf.on(screen: screen, visible: visible, dock: dock)
        #expect(shelf.ground == 88)
        #expect(shelf.span == 315...1413)
    }

    @Test func growsAnIconWhenAnAppOpens() throws {
        let before = try #require(DockLayout(settings: measured, running: running))
        let after = try #require(DockLayout(settings: measured, running: running + ["open.4"]))
        #expect(after.width - before.width == 66)
    }

    @Test func showsRecentAppsBetweenTwoDividers() throws {
        var settings = measured
        settings["show-recents"] = true
        settings["recent-apps"] = [Self.app("recent.1"), Self.app("open.1")]
        let dock = try #require(DockLayout(settings: settings, running: running))
        #expect(dock.tiles == 17)
        #expect(dock.dividers == 2)
    }

    @Test func countsASmallSpacerAsHalfAnIcon() throws {
        var settings = measured
        settings["persistent-apps"] = [Self.app("app.0"), ["tile-type": "small-spacer-tile"]]
        let dock = try #require(DockLayout(settings: settings, running: [DockLayout.finder]))
        // Finder, the app, the spacer, the folder and the Trash.
        #expect(dock.tiles == 4.5)
    }

    @Test func usesTheWholeScreenWithTheDockAtTheSide() throws {
        var settings = measured
        settings["orientation"] = "left"
        let dock = try #require(DockLayout(settings: settings, running: running))
        let side = CGRect(x: 88, y: 0, width: 1640, height: 1084)
        #expect(Shelf.on(screen: screen, visible: side, dock: dock) == Shelf(ground: 0, span: 88...1728))
    }

    @Test func sitsOnTheBottomOfTheScreenBetweenTheEndsOfAHiddenDock() throws {
        let dock = try #require(DockLayout(settings: measured, running: running))
        let hidden = CGRect(x: 0, y: 4, width: 1728, height: 1080)
        let shelf = Shelf.on(screen: screen, visible: hidden, dock: dock)
        #expect(shelf.ground == 4)
        #expect(shelf.span == 315...1413)
    }

    @Test func usesTheWholeScreenWhenTheDockCannotBeRead() {
        #expect(DockLayout(settings: [:], running: running) == nil)
        #expect(Shelf.on(screen: screen, visible: visible, dock: nil) == Shelf(ground: 88, span: 0...1728))
    }

    @Test func keepsAWholeWindowOverTheShelf() {
        let shelf = Shelf(ground: 88, span: 315...1413)
        #expect(shelf.centres(width: 128) == 379...1349)
        #expect(Shelf(ground: 0, span: 0...100).centres(width: 128) == 64...64)
    }
}
