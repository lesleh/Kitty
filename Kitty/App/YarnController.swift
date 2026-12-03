import AppKit
import SwiftUI

/// Shows the ball of yarn in a small window of its own that follows the ball, and lets the cursor carry and
/// throw it.
final class YarnController {
    private let playroom: Playroom
    private let panel: PetPanel
    /// The screen height of the pet's ground shadow, which the ball's ground shadow sits level with.
    private var ground: CGFloat = 0
    /// The screen, which the ball stays within.
    private var room = Room(walls: 0...0, roof: 0)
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
                onRelease: { [weak self] in self?.release() }
            ))
    }

    /// How far above the ground the bottom of the ball can go before its window reaches `screenTop`.
    static func roof(ground: CGFloat, screenTop: CGFloat) -> CGFloat {
        max(0, screenTop - ground - YarnView.size.height)
    }

    /// Moves the window to the ball, or hides it when there is no ball. `ground` is the bottom of the pet's window.
    func show(ground: CGFloat, room: Room, now: Date) {
        self.ground = ground
        self.room = room
        guard let yarn = playroom.yarn else {
            hide()
            return
        }
        moveWindow(to: yarn)
        panel.alphaValue = yarn.opacity(at: now, tuning: playroom.tuning)
        if !panel.isVisible { panel.orderFrontRegardless() }
    }

    func hide() {
        if panel.isVisible { panel.orderOut(nil) }
    }

    private func moveWindow(to yarn: Yarn) {
        let origin = CGPoint(x: (yarn.x - panel.frame.width / 2).rounded(), y: (ground + yarn.height).rounded())
        if panel.frame.origin != origin { panel.setFrameOrigin(origin) }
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
            room: room, now: .now)
        // Follow the cursor straight away rather than on the next tick, as the pet's window does.
        if let yarn = playroom.yarn { moveWindow(to: yarn) }
    }

    /// Takes the ball to where the cursor let go, then lets go of it.
    private func release() {
        drag()
        playroom.release(now: .now)
    }
}
