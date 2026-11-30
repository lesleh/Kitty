import CoreGraphics

/// Wide pupils, locked on, when the cursor comes close to a sitting cat.
final class HuntingEyes: Detail {
    let within: CGFloat

    init(within: CGFloat) {
        self.within = within
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        guard isSitting, pose.eyes != nil else { return }
        let offset = moment.cursorOffset
        if hypot(offset.dx, offset.dy) < within { pose.eyes = .named(Cat.Eyes.hunting) }
    }
}
