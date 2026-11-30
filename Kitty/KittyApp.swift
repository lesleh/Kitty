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
            SettingsButton()
            Divider()
            Button("Quit Kitty") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }

        Settings {
            SettingsView()
        }
    }
}

/// Opens the Settings window in front. Kitty is never the active app, so it activates itself first.
private struct SettingsButton: View {
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        Button("Settings…") {
            NSApp.activate()
            openSettings()
        }
        .keyboardShortcut(",")
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pet: PetController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        pet = PetController()
    }
}
