import AppKit
import SwiftUI

/// Owns the floating window, moves it when dragged and feeds the cursor position to the model.
final class PetController {
    private let model = PetModel()
    private let panel: PetPanel
    private var timer: Timer?

    private var dragStartMouse: CGPoint = .zero
    private var dragStartOrigin: CGPoint = .zero

    init() {
        panel = PetPanel(size: PetView.windowSize)

        let view = PetView(
            model: model,
            onDragBegan: { [weak self] translation in self?.beginDrag(translation: translation) },
            onDragChanged: { [weak self] in self?.continueDrag() },
            onDragEnded: { [weak self] in self?.endDrag() }
        )
        panel.contentView = FirstClickHostingView(rootView: view)

        if let saved = SavedPlacement.load(size: PetView.windowSize) {
            panel.setFrameOrigin(saved)
        } else if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(
                CGPoint(
                    x: screen.maxX - PetView.windowSize.width - 40,
                    y: screen.minY + 40
                ))
        }
        panel.orderFrontRegardless()

        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        let frame = panel.frame
        let catCentre = CGPoint(x: frame.midX, y: frame.minY + PetView.faceCentreFromBottom)

        // The cat walks along its current height, without leaving the screen it is on.
        let screen = (panel.screen ?? NSScreen.main)?.visibleFrame ?? frame
        let lowest = screen.minX + frame.width / 2
        let onScreenX = lowest...max(lowest, screen.maxX - frame.width / 2)

        let step = model.update(mouse: NSEvent.mouseLocation, catCentre: catCentre, onScreenX: onScreenX)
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
    }

    private func continueDrag() {
        let mouse = NSEvent.mouseLocation
        panel.setFrameOrigin(
            CGPoint(
                x: (dragStartOrigin.x + mouse.x - dragStartMouse.x).rounded(),
                y: (dragStartOrigin.y + mouse.y - dragStartMouse.y).rounded()
            ))
        // Stops any walk, and makes wherever the cat is dropped its new home.
        model.placed(atX: panel.frame.midX)
    }

    private func endDrag() {
        SavedPlacement.save(panel.frame.origin)
    }
}

/// Remembers where the cat was last dropped, so it comes back to the same spot on the next launch.
enum SavedPlacement {
    private static let key = "catOrigin"

    static func save(_ origin: CGPoint, to defaults: UserDefaults = .standard) {
        defaults.set([Double(origin.x), Double(origin.y)], forKey: key)
    }

    /// The saved window origin, or nil if there is none or the cat would no longer be on any screen.
    /// `screens` are whole screen frames, not visible frames: the cat may sit over the Dock if you put it there.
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
