import CoreGraphics
import Testing

@testable import Kitty

/// Window layouts as macOS reported them on a 1728 x 1117 MacBook screen with a 33-point notch.
struct FullScreenTests {
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    private let me: pid_t = 100
    /// The clock in the menu bar, as macOS lists it on a normal desktop.
    private let clock = FullScreen.Window(
        bounds: CGRect(x: 1586, y: 0, width: 144, height: 33), layer: FullScreen.menuBarIconLayer, processID: 300)

    private func window(
        _ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, layer: Int = 0, pid: pid_t = 200
    )
        -> FullScreen.Window
    {
        FullScreen.Window(bounds: CGRect(x: x, y: y, width: width, height: height), layer: layer, processID: pid)
    }

    private func covered(_ windows: [FullScreen.Window], notch: CGFloat = 32, screen: CGRect? = nil) -> Bool {
        FullScreen.isCovered(
            screen ?? self.screen, notchHeight: notch, by: windows, mainScreenHeight: 1117, ownProcessID: me)
    }

    @Test func aFullScreenAppBelowTheNotchCoversIt() {
        #expect(covered([window(0, 33, 1728, 1084)]))
    }

    @Test func aDesktopWindowZoomedToTheSameSizeDoesNot() {
        #expect(!covered([window(0, 33, 1728, 1084), clock]))
    }

    @Test func aBorderlessWindowOverTheWholeScreenCoversIt() {
        #expect(covered([window(0, 0, 1728, 1117), clock]))
    }

    @Test func onAScreenWithoutANotchOnlyTheWholeScreenCounts() {
        #expect(!covered([window(0, 25, 1728, 1092)], notch: 0))
        #expect(covered([window(0, 0, 1728, 1117)], notch: 0))
    }

    @Test func smallerWindowsMenusAndThePetsOwnWindowsDoNot() {
        #expect(!covered([window(100, 33, 1200, 900)]))
        #expect(!covered([window(0, 0, 1728, 1117, layer: 25)]))
        #expect(!covered([window(0, 0, 1728, 1117, pid: me)]))
    }

    @Test func fullScreenOnAnotherScreenOnlyCoversThatScreen() {
        let second = CGRect(x: 1728, y: 37, width: 1920, height: 1080)
        let windows = [window(1728, 0, 1920, 1080)]
        #expect(covered(windows, notch: 0, screen: second))
        #expect(!covered(windows))
    }
}
