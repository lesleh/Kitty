import CoreGraphics
import Foundation

/// Shuffling aside when sitting on top of another pet, so pets that sit still never overlap. Two idle pets each
/// move half the way. A pet next to a busy or sleeping one moves all the way itself.
final class MakeRoom: Action {
    /// How far apart two pets' centres must be, the width of a sitting pet.
    let apart: CGFloat
    let speed: CGFloat
    /// Frames index `animation`.
    let steps: Clip
    let animation: AnimationName
    private var targetX: CGFloat = 0
    private var isFacingLeft = false
    private var playback: Playback?

    /// `speed` is in points a second.
    init(apart: CGFloat, speed: CGFloat, steps: Clip, animation: AnimationName) {
        self.apart = apart
        self.speed = speed
        self.steps = steps
        self.animation = animation
    }

    /// Above wandering, so a pet makes room before it wanders off.
    var priority: Int { 32 }

    func wants(_ moment: Moment) -> Bool {
        guard let target = Self.target(moment, apart: apart) else { return false }
        targetX = target
        return true
    }

    /// Where the pet should sit to be `apart` from the nearest pet it overlaps. Nil when it overlaps none, or
    /// there is no room on the Dock.
    static func target(_ moment: Moment, apart: CGFloat) -> CGFloat? {
        let x = moment.world.position.x
        let range = moment.world.onScreenX
        let overlapping = moment.world.neighbours.filter { abs($0.x - x) < apart - 0.5 }
        guard let other = overlapping.min(by: { abs($0.x - x) < abs($1.x - x) }) else { return nil }
        if other.isIdle {
            guard let spots = SideBySide.spots(around: (x + other.x) / 2, apart: apart, within: range) else {
                return nil
            }
            return other.isOnLeft ? spots.right : spots.left
        }
        let away: CGFloat = other.isOnLeft ? 1 : -1
        return [other.x + away * apart, other.x - away * apart].first { range.contains($0) }
    }

    func start(_ moment: Moment) {
        isFacingLeft = targetX < moment.world.position.x
        playback = Playback(clip: steps, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        let remaining = targetX - moment.world.position.x
        let step = min(abs(remaining), speed * moment.elapsed)
        return ActionStep(
            pose: Pose(animation: animation, frame: playback?.frame(at: moment.now) ?? 0, isFlipped: isFacingLeft),
            dx: remaining < 0 ? -step : step,
            isLast: abs(remaining) <= step)
    }
}
