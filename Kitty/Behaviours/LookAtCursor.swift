import CoreGraphics

/// Points open eyes at the cursor, one pixel in any of 8 directions, or straight ahead when it is over the face.
final class LookAtCursor: Detail {
    let lookAheadWithin: CGFloat

    init(lookAheadWithin: CGFloat) {
        self.lookAheadWithin = lookAheadWithin
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        guard isSitting, case .open = pose.eyes else { return }
        pose.eyes = .open(Gaze(toward: moment.cursorOffset, lookAheadWithin: lookAheadWithin))
    }
}

extension Gaze {
    /// Looks towards `offset` from the eyes, y pointing up, or straight ahead when it is within `lookAheadWithin`.
    /// Splits the directions around the pet into 8 slices, so the pupils point at the nearest one.
    init(toward offset: CGVector, lookAheadWithin: CGFloat = 0) {
        let distance = hypot(offset.dx, offset.dy)
        guard distance > lookAheadWithin, distance > 0 else {
            self.init()
            return
        }
        // sin(22.5 degrees): the edge of each slice.
        let edge = 0.38
        func step(_ value: CGFloat) -> Int { value > edge ? 1 : value < -edge ? -1 : 0 }
        self.init(x: step(offset.dx / distance), y: step(-offset.dy / distance))
    }
}
