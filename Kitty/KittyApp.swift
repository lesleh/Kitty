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
        // The app has no Dock icon, so the menu bar item is the way to quit.
        MenuBarExtra("Kitty", systemImage: "cat.fill") {
            Button("Quit Kitty") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var pet: PetController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        pet = PetController()
    }
}
