import CoreGraphics
import Foundation

/// Walking back over the Dock when it shrinks from under the pet, as it does when an app quits.
final class StayOnDock: Action {
    let speed: CGFloat
    /// Frames index `animation`.
    let steps: Clip
    let animation: AnimationName
    private var playback: Playback?

    /// `speed` is in points a second.
    init(speed: CGFloat, steps: Clip, animation: AnimationName) {
        self.speed = speed
        self.steps = steps
        self.animation = animation
    }

    /// Above everything but being held, which keeps the pet over the Dock by itself.
    var priority: Int { 90 }
    var interrupts: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        abs(Self.distance(moment)) > 0.5
    }

    func start(_ moment: Moment) {
        playback = Playback(clip: steps, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        let remaining = Self.distance(moment)
        let step = min(abs(remaining), speed * moment.elapsed)
        return ActionStep(
            pose: Pose(animation: animation, frame: playback?.frame(at: moment.now) ?? 0, isFlipped: remaining < 0),
            dx: remaining < 0 ? -step : step, isLast: abs(remaining) <= step)
    }

    /// How far the pet must walk to be back over the Dock, negative to the left.
    private static func distance(_ moment: Moment) -> CGFloat {
        let x = moment.world.position.x
        return x.clamped(to: moment.world.onScreenX) - x
    }
}
