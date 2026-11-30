import CoreGraphics
import Testing

@testable import Kitty

/// Window layouts as macOS reported them on a 1728 x 1117 MacBook screen with a notch.
struct FullScreenTests {
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    private let me: pid_t = 100
    private let dockID: pid_t = 50
    private let app: pid_t = 200

    /// What a normal desktop always has: the clock in the menu bar, and the Dock's window.
    private var desktop: [FullScreen.Window] {
        [
            FullScreen.Window(
                bounds: CGRect(x: 1586, y: 0, width: 144, height: 33), layer: FullScreen.menuBarIconLayer,
                processID: 300),
            FullScreen.Window(bounds: screen, layer: FullScreen.dockLayer, processID: dockID),
        ]
    }

    private func window(
        _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, layer: Int = 0, pid: pid_t? = nil
    )
        -> FullScreen.Window
    {
        FullScreen.Window(bounds: CGRect(x: x, y: y, width: width, height: height), layer: layer, processID: pid ?? app)
    }

    private func covered(_ windows: [FullScreen.Window], screen: CGRect? = nil) -> Bool {
        FullScreen.isCovered(
            screen ?? self.screen, by: windows, mainScreenHeight: 1117, ownProcessID: me, dockProcessID: dockID)
    }

    @Test func aFullScreenAppCoversIt() {
        #expect(covered([window(0, 33, 1728, 1084)]))
    }

    @Test func aFullScreenAppWithBlackBarsCoversIt() {
        // Screen Sharing showing a 16:9 screen
        #expect(covered([window(0, 89, 1728, 972)]))
    }

    @Test func aDesktopWindowOfTheSameSizeDoesNot() {
        #expect(!covered([window(0, 33, 1728, 1084)] + desktop))
    }

    @Test func aDesktopWithTheMenuBarHiddenDoesNot() {
        #expect(!covered([window(0, 33, 1728, 1084)] + desktop.filter { $0.layer != FullScreen.menuBarIconLayer }))
    }

    @Test func aBorderlessWindowOverTheWholeScreenCoversIt() {
        #expect(covered([window(0, 0, 1728, 1117)] + desktop))
    }

    @Test func nothingButThePetsOwnWindowsDoesNot() {
        #expect(!covered([]))
        #expect(!covered([window(0, 0, 1728, 1117, pid: me)]))
        #expect(!covered([window(0, 0, 1728, 1117, layer: 25)]))
    }

    @Test func fullScreenOnAnotherScreenOnlyCoversThatScreen() {
        let second = CGRect(x: 1728, y: 37, width: 1920, height: 1080)
        // The main screen is a normal desktop; the second has a full-screen app with no menu bar or Dock.
        let windows = desktop + [window(100, 200, 900, 600), window(1728, 60, 1920, 960)]
        #expect(covered(windows, screen: second))
        #expect(!covered(windows))
    }
}
