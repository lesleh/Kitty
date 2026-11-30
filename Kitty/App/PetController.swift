import AppKit
import SwiftUI

/// Owns the floating window, moves it when dragged and feeds what the pet senses to its brain.
final class PetController {
    private var brain: Brain
    /// The species the brain was made for. Choosing a pet of another species in Settings makes a new brain.
    private var species: ObjectIdentifier
    private let panel: PetPanel
    private var timer: Timer?

    /// Events since the last tick, handed to the brain on the next one.
    private var events: [PetEvent] = []
    /// True while another app fills the pet's screen and the pet is out of the way.
    private var isHiddenForFullScreen = false
    private var lastScreen: NSScreen?
    private var ticks = 0
    private var dragStartMouse: CGPoint = .zero
    private var dragStartOrigin: CGPoint = .zero

    init() {
        let pet = Pet.current
        brain = pet.species.makeBrain(now: .now, random: Randomness())
        species = ObjectIdentifier(type(of: pet.species))
        panel = PetPanel(size: PetView.windowSize(for: pet.art))
        showBrain()

        if let saved = SavedPlacement.load(size: panel.frame.size) {
            panel.setFrameOrigin(saved)
        } else if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(
                CGPoint(
                    x: screen.maxX - panel.frame.width - 40,
                    y: screen.minY + 40
                ))
        }
        panel.orderFrontRegardless()

        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func hideDuringFullScreen() {
        // A hidden window has no screen, so remember the last one it was on.
        if let current = panel.screen { lastScreen = current }
        guard let screen = lastScreen ?? NSScreen.main, let mainScreenHeight = NSScreen.screens.first?.frame.height
        else { return }
        let covered = FullScreen.isCovered(
            screen.frame, by: FullScreen.windowsOnScreen(), mainScreenHeight: mainScreenHeight,
            ownProcessID: ProcessInfo.processInfo.processIdentifier, dockProcessID: FullScreen.dockProcessID())
        guard covered != isHiddenForFullScreen else { return }
        isHiddenForFullScreen = covered
        if covered {
            panel.orderOut(nil)
        } else {
            panel.orderFrontRegardless()
        }
    }

    /// Shows the current brain in the window.
    private func showBrain() {
        let view = PetView(
            brain: brain,
            onPet: { [weak self] in self?.events.append(.petted) },
            onDragBegan: { [weak self] translation in self?.beginDrag(translation: translation) },
            onDragChanged: { [weak self] in self?.continueDrag() },
            onDragEnded: { [weak self] in self?.endDrag() }
        )
        panel.contentView = FirstClickHostingView(rootView: view)
    }

    private func tick() {
        ticks += 1
        // Check twice a second whether a full-screen app has the pet's screen.
        if ticks % 15 == 0 { hideDuringFullScreen() }
        if isHiddenForFullScreen { return }

        let pet = Pet.current
        if ObjectIdentifier(type(of: pet.species)) != species {
            brain = pet.species.makeBrain(now: .now, random: Randomness())
            species = ObjectIdentifier(type(of: pet.species))
            showBrain()
        }
        let frame = panel.frame
        let petCentre = CGPoint(x: frame.midX, y: frame.minY + PetView.eyeHeight(for: pet.art))

        // The pet walks along its current height, without leaving the screen it is on.
        let screen = (panel.screen ?? NSScreen.main)?.visibleFrame ?? frame
        let lowest = screen.minX + frame.width / 2
        let onScreenX = lowest...max(lowest, screen.maxX - frame.width / 2)

        let world = World(
            now: .now, cursor: NSEvent.mouseLocation, position: petCentre, onScreenX: onScreenX, events: events)
        events = []
        let step = brain.update(world)
        if step != 0 {
            panel.setFrameOrigin(CGPoint(x: frame.minX + step, y: frame.minY))
        }
    }

    // SwiftUI reports drag distance relative to the window, which moves with the drag.
    // Screen coordinates stay still, so we track the drag in those instead.
    private func beginDrag(translation: CGSize) {
        let mouse = NSEvent.mouseLocation
        dragStartMouse = CGPoint(x: mouse.x - translation.width, y: mouse.y + translation.height)
        dragStartOrigin = panel.frame.origin
        events.append(.pickedUp)
    }

    private func continueDrag() {
        let mouse = NSEvent.mouseLocation
        panel.setFrameOrigin(
            CGPoint(
                x: (dragStartOrigin.x + mouse.x - dragStartMouse.x).rounded(),
                y: (dragStartOrigin.y + mouse.y - dragStartMouse.y).rounded()
            ))
    }

    private func endDrag() {
        events.append(.dropped(x: panel.frame.midX))
        SavedPlacement.save(panel.frame.origin)
    }
}

/// Remembers where the pet was last dropped, so it comes back to the same spot on the next launch.
enum SavedPlacement {
    private static let key = "catOrigin"

    static func save(_ origin: CGPoint, to defaults: UserDefaults = .standard) {
        defaults.set([Double(origin.x), Double(origin.y)], forKey: key)
    }

    /// The saved window origin, or nil if there is none or the pet would no longer be on any screen.
    /// `screens` are whole screen frames, not visible frames: the pet may sit over the Dock if you put it there.
    static func load(
        size: CGSize,
        screens: [CGRect] = NSScreen.screens.map(\.frame),
        from defaults: UserDefaults = .standard
    ) -> CGPoint? {
        guard let values = defaults.array(forKey: key) as? [Double], values.count == 2 else {
            return nil
        }
        let origin = CGPoint(x: values[0], y: values[1])
        let centre = CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
        guard screens.contains(where: { $0.contains(centre) }) else { return nil }
        return origin
    }
}

/// A borderless, see-through window that floats above other windows on every desktop.
final class PetPanel: NSPanel {
    init(size: CGSize) {
        super.init(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        level = .floating
        hidesOnDeactivate = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
    }

    override var canBecomeKey: Bool { true }
}

/// Reacts to the first click even when Kitty is not the active app.
final class FirstClickHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
