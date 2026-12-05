import CoreGraphics
import Foundation

/// A pet hanging from the cursor. Its body swings from the hand, and its legs and tail swing again from the
/// body: two weights on rods, pulled down by gravity, slowed by stiffness at each joint. Screen coordinates,
/// y pointing up.
struct Dangle {
    struct Tuning {
        /// From the hand to the hips, and from the hips to the feet, in points of cursor movement. Longer rods
        /// swing through smaller angles for the same move of the cursor.
        var bodyLength: CGFloat = 240
        var limbLength: CGFloat = 72
        /// In points a second squared. With the lengths, this sets how fast each part swings: about once a
        /// second for the body, and twice as fast for the legs and tail.
        var gravity: CGFloat = 7800
        /// How quickly each joint stops a swing, as the fraction of its swing speed lost each second.
        /// The legs and tail are looser than the body, so they keep swinging after it settles.
        var bodyStiffness: CGFloat = 2.2
        var limbStiffness: CGFloat = 0.8
        /// How far the body can swing from straight down, and the legs and tail from the line of the body,
        /// in radians.
        var bodyLimit: CGFloat = 0.9
        var limbLimit: CGFloat = 1.2
        /// The legs' swing from straight down as the pet leaves the ground, in radians.
        var pickUpKick: CGFloat = 0.35
    }

    let tuning: Tuning
    private var hand: CGPoint
    private var hips: CGPoint
    private var hipsBefore: CGPoint
    private var feet: CGPoint
    private var feetBefore: CGPoint

    /// Seconds per physics step. Small steps keep a fast flick of the cursor from upsetting the swing.
    private static let step: TimeInterval = 1.0 / 240

    init(hand: CGPoint, tuning: Tuning = Tuning()) {
        self.tuning = tuning
        self.hand = hand
        hips = CGPoint(x: hand.x, y: hand.y - tuning.bodyLength)
        hipsBefore = hips
        feet = CGPoint(
            x: hips.x + tuning.limbLength * sin(tuning.pickUpKick),
            y: hips.y - tuning.limbLength * cos(tuning.pickUpKick))
        feetBefore = feet
    }

    /// The body's angle from straight down, in radians. Positive when the hips are right of the hand.
    var bodyAngle: CGFloat { Self.angle(from: hand, to: hips) }
    /// The legs' and tail's angle from straight down, in radians. Positive when the feet are right of the hips.
    var limbAngle: CGFloat { Self.angle(from: hips, to: feet) }

    /// Moves the hand to `newHand` over `elapsed` seconds, in a straight line, and lets everything swing.
    mutating func update(hand newHand: CGPoint, elapsed: TimeInterval) {
        let steps = max(1, Int((elapsed / Self.step).rounded()))
        let dt = CGFloat(elapsed) / CGFloat(steps)
        let start = hand
        let fall = tuning.gravity * dt * dt
        let bodyKeeps = exp(-tuning.bodyStiffness * dt)
        let limbKeeps = exp(-tuning.limbStiffness * dt)
        for i in 1...steps {
            let t = CGFloat(i) / CGFloat(steps)
            let handBefore = hand
            hand = CGPoint(x: start.x + (newHand.x - start.x) * t, y: start.y + (newHand.y - start.y) * t)
            let hipsAt = hips
            hips = Self.swing(
                hips, before: hipsBefore, parentMoved: hand - handBefore, keeps: bodyKeeps, fall: fall)
            hips = Self.hang(hips, from: hand, length: tuning.bodyLength, near: 0, within: tuning.bodyLimit)
            hipsBefore = hipsAt
            let feetAt = feet
            feet = Self.swing(feet, before: feetBefore, parentMoved: hips - hipsAt, keeps: limbKeeps, fall: fall)
            feet = Self.hang(
                feet, from: hips, length: tuning.limbLength, near: Self.angle(from: hand, to: hips),
                within: tuning.limbLimit)
            feetBefore = feetAt
        }
    }

    /// One step of a weight: it keeps moving, but its swing relative to what it hangs from fades.
    private static func swing(
        _ point: CGPoint, before: CGPoint, parentMoved: CGVector, keeps: CGFloat, fall: CGFloat
    ) -> CGPoint {
        let moved = point - before
        let swing = CGVector(dx: moved.dx - parentMoved.dx, dy: moved.dy - parentMoved.dy)
        return CGPoint(
            x: point.x + parentMoved.dx + swing.dx * keeps, y: point.y + parentMoved.dy + swing.dy * keeps - fall)
    }

    /// Puts a weight back on the end of its rod, no further than `within` radians from the angle `near`.
    private static func hang(
        _ point: CGPoint, from pivot: CGPoint, length: CGFloat, near: CGFloat, within limit: CGFloat
    ) -> CGPoint {
        var angle = angle(from: pivot, to: point)
        // Measured from `near`, the short way round.
        var off = remainder(angle - near, 2 * .pi)
        off = off.clamped(to: -limit...limit)
        angle = near + off
        return CGPoint(x: pivot.x + length * sin(angle), y: pivot.y - length * cos(angle))
    }

    private static func angle(from pivot: CGPoint, to point: CGPoint) -> CGFloat {
        atan2(point.x - pivot.x, pivot.y - point.y)
    }
}

extension CGPoint {
    fileprivate static func - (lhs: CGPoint, rhs: CGPoint) -> CGVector {
        CGVector(dx: lhs.x - rhs.x, dy: lhs.y - rhs.y)
    }
}
