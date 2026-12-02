import AppKit
import SwiftUI

/// Shows the ball of yarn in a small window of its own that follows the ball, and lets the cursor grab and
/// flick it.
final class YarnController {
    private let playroom: Playroom
    private let panel: PetPanel
    /// The screen height of the pet's ground shadow, which the ball's ground shadow sits level with.
    private var ground: CGFloat = 0
    /// The screen's width, which the ball stays within.
    private var walls: ClosedRange<CGFloat> = 0...0
    /// Where the cursor holds the ball, from the ball's middle.
    private var grabOffset = CGVector.zero

    init(playroom: Playroom) {
        self.playroom = playroom
        panel = PetPanel(size: YarnView.size)
        panel.contentView = FirstClickHostingView(
            rootView: YarnView(
                playroom: playroom,
                onGrab: { [weak self] in self?.grab() },
                onDrag: { [weak self] in self?.drag() },
                onRelease: { [weak self] in self?.playroom.release(now: .now) }
            ))
    }

    /// Moves the window to the ball, or hides it when there is no ball. `ground` is the bottom of the pet's window.
    func show(ground: CGFloat, walls: ClosedRange<CGFloat>, now: Date) {
        self.ground = ground
        self.walls = walls
        guard let yarn = playroom.yarn else {
            hide()
            return
        }
        let origin = CGPoint(x: (yarn.x - panel.frame.width / 2).rounded(), y: (ground + yarn.height).rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
        panel.alphaValue = yarn.opacity(at: now, tuning: playroom.tuning)
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    func hide() {
        if panel.isVisible { panel.orderOut(nil) }
    }

    /// How far above the ground the middle of a resting ball is: its shadow row, then half the ball.
    private static let middleAboveGround = PetView.pixel + (YarnView.size.height - PetView.pixel) / 2

    private func grab() {
        guard let yarn = playroom.yarn else { return }
        let mouse = NSEvent.mouseLocation
        let middle = CGPoint(x: yarn.x, y: ground + Self.middleAboveGround + yarn.height)
        grabOffset = CGVector(dx: mouse.x - middle.x, dy: mouse.y - middle.y)
        playroom.grab(now: .now)
    }

    private func drag() {
        let mouse = NSEvent.mouseLocation
        playroom.drag(
            toX: mouse.x - grabOffset.dx, height: mouse.y - grabOffset.dy - ground - Self.middleAboveGround,
            walls: walls, now: .now)
    }
}
