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
        panel = PetPanel(size: CatView.windowSize)

        let view = CatView(
            model: model,
            onDragBegan: { [weak self] translation in self?.beginDrag(translation: translation) },
            onDragChanged: { [weak self] in self?.continueDrag() }
        )
        panel.contentView = FirstClickHostingView(rootView: view)

        if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(
                CGPoint(
                    x: screen.maxX - CatView.windowSize.width - 40,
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
        let catCentre = CGPoint(x: frame.midX, y: frame.minY + CatView.faceCentreFromBottom)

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
