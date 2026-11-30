import CoreGraphics

/// Points open eyes at the cursor, one pixel in any of 8 directions, or straight ahead when it is over the face.
final class LookAtCursor: Detail {
    let lookAheadWithin: CGFloat

    init(lookAheadWithin: CGFloat) {
        self.lookAheadWithin = lookAheadWithin
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        guard isSitting, case .open = pose.eyes else { return }
        pose.eyes = .open(gaze(moment.cursorOffset))
    }

    /// Splits the directions around the pet into 8 slices, so the pupils point at the nearest one.
    private func gaze(_ offset: CGVector) -> Gaze {
        let distance = hypot(offset.dx, offset.dy)
        guard distance > lookAheadWithin else { return Gaze() }
        // sin(22.5 degrees): the edge of each slice.
        let edge = 0.38
        func step(_ value: CGFloat) -> Int { value > edge ? 1 : value < -edge ? -1 : 0 }
        return Gaze(x: step(offset.dx / distance), y: step(-offset.dy / distance))
    }
}
