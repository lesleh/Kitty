import CoreGraphics
import Foundation

/// Every so often, walking to a random spot near home, without leaving the screen.
final class Wander: Action {
    let speed: CGFloat
    let radius: CGFloat
    let shortest: CGFloat
    /// Walks never end closer than this to another pet.
    let keepApart: CGFloat
    /// Time between walks, which can depend on the time of day.
    let timeBetween: (Date) -> ClosedRange<TimeInterval>
    /// Frames index `animation`.
    let steps: Clip
    let animation: AnimationName
    private let random: Randomness

    private var nextWalkAt: Date?
    private var targetX: CGFloat = 0
    private var isFacingLeft = false
    private var playback: Playback?

    /// `speed` is in points a second. Walks shorter than `shortest` are not worth getting up for.
    init(
        speed: CGFloat, radius: CGFloat, shortest: CGFloat, keepApart: CGFloat = 0,
        timeBetween: @escaping (Date) -> ClosedRange<TimeInterval>,
        steps: Clip, animation: AnimationName, random: Randomness
    ) {
        self.speed = speed
        self.radius = radius
        self.shortest = shortest
        self.keepApart = keepApart
        self.timeBetween = timeBetween
        self.steps = steps
        self.animation = animation
        self.random = random
    }

    var priority: Int { 30 }

    /// Where the pet's centre may walk to: within `radius` of home, and on screen. A home off screen
    /// (after a display is unplugged, say) is pulled back to the nearest edge.
    static func walkableX(home: CGFloat?, onScreenX: ClosedRange<CGFloat>, radius: CGFloat) -> ClosedRange<CGFloat> {
        let home = (home ?? onScreenX.lowerBound).clamped(to: onScreenX)
        return max(onScreenX.lowerBound, home - radius)...min(onScreenX.upperBound, home + radius)
    }

    func notice(_ moment: Moment) {
        if nextWalkAt == nil || moment.wasDisturbed { schedule(moment) }
    }

    func wants(_ moment: Moment) -> Bool {
        guard let nextWalkAt, moment.now >= nextWalkAt else { return false }
        let range = Self.walkableX(home: moment.memory.homeX, onScreenX: moment.world.onScreenX, radius: radius)
        let target = random.value(in: range)
        let crowded = moment.world.neighbours.contains { abs($0.x - target) < keepApart }
        guard abs(target - moment.world.position.x) >= shortest, !crowded else {
            schedule(moment)
            return false
        }
        targetX = target
        return true
    }

    func start(_ moment: Moment) {
        isFacingLeft = targetX < moment.world.position.x
        playback = Playback(clip: steps, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        let remaining = targetX - moment.world.position.x
        let step = min(abs(remaining), speed * moment.elapsed)
        let frame = playback?.frame(at: moment.now) ?? 0
        return ActionStep(
            pose: Pose(animation: animation, frame: frame, isFlipped: isFacingLeft),
            dx: remaining < 0 ? -step : step,
            isLast: abs(remaining) <= step)
    }

    func stop(_ moment: Moment) { schedule(moment) }

    private func schedule(_ moment: Moment) {
        nextWalkAt = moment.now + random.interval(timeBetween(moment.now))
    }
}
