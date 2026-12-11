//
//  KittyApp.swift
//  Kitty
//
//  Created by Leslie Hoare on 30/11/2026.
//

import AppKit
import SwiftUI

@main
struct KittyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        // The app has no Dock icon, so the menu bar item is the way to reach Settings and quit.
        MenuBarExtra("Kitty", systemImage: "cat.fill") {
            Button("Give yarn") { appDelegate.giveYarn() }
            Divider()
            Button("Settings…") { SettingsWindow.shared.show() }
                .keyboardShortcut(",")
            Divider()
            Button("Quit Kitty") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var household: Household?

    func applicationDidFinishLaunching(_ notification: Notification) {
        household = Household()
    }

    func giveYarn() {
        household?.giveYarn()
    }

    /// Opening Kitty again while it is running shows Settings, since there is no Dock icon to click.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        SettingsWindow.shared.show()
        return false
    }
}
