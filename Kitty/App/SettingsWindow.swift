import AppKit
import SwiftUI

/// The Settings window. Kitty owns it directly, rather than using a SwiftUI `Settings` scene,
/// because only the app's own menus can open that scene, and the pet's right-click menu cannot.
final class SettingsWindow {
    static let shared = SettingsWindow()

    private var window: NSWindow?

    /// Opens the window in front. Kitty has no Dock icon and is rarely the active app.
    func show() {
        let window = self.window ?? makeWindow()
        self.window = window
        // macOS can turn down the request to activate, and an inactive app's window would open behind
        // the active app's windows, so bring it to the front either way.
        window.orderFrontRegardless()
        window.makeKey()
        NSApp.activate()
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
        window.title = "Kitty Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
