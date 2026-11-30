import CoreGraphics
import Foundation

/// Now and then, a burst of running flat out to the far side of home, then carrying on as if nothing happened.
final class Zoomies: Action {
    let speed: CGFloat
    let radius: CGFloat
    let shortest: CGFloat
    /// Time between runs, which can depend on the time of day. Nil means no zoomies at that time.
    let timeBetween: (Date) -> ClosedRange<TimeInterval>?
    /// Frames index `animation`.
    let steps: Clip
    let animation: AnimationName
    private let random: Randomness

    private var nextRunAt: Date?
    private var targetX: CGFloat = 0
    private var isFacingLeft = false
    private var playback: Playback?

    /// `speed` is in points a second. Runs shorter than `shortest` are not worth the fuss.
    init(
        speed: CGFloat, radius: CGFloat, shortest: CGFloat, timeBetween: @escaping (Date) -> ClosedRange<TimeInterval>?,
        steps: Clip, animation: AnimationName, random: Randomness
    ) {
        self.speed = speed
        self.radius = radius
        self.shortest = shortest
        self.timeBetween = timeBetween
        self.steps = steps
        self.animation = animation
        self.random = random
    }

    var priority: Int { 35 }

    func notice(_ moment: Moment) {
        if nextRunAt == nil || moment.wasDisturbed { schedule(moment) }
    }

    func wants(_ moment: Moment) -> Bool {
        guard let nextRunAt, moment.now >= nextRunAt else { return false }
        guard timeBetween(moment.now) != nil else {
            schedule(moment)
            return false
        }
        // Run to whichever end of home is further away.
        let range = Wander.walkableX(home: moment.memory.homeX, onScreenX: moment.world.onScreenX, radius: radius)
        let x = moment.world.position.x
        let target = abs(range.lowerBound - x) > abs(range.upperBound - x) ? range.lowerBound : range.upperBound
        guard abs(target - x) >= shortest else {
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
        return ActionStep(
            pose: Pose(animation: animation, frame: playback?.frame(at: moment.now) ?? 0, isFlipped: isFacingLeft),
            dx: remaining < 0 ? -step : step,
            isLast: abs(remaining) <= step)
    }

    func stop(_ moment: Moment) { schedule(moment) }

    /// With no zoomies due at this time of day, checks again in a minute.
    private func schedule(_ moment: Moment) {
        nextRunAt = moment.now + (timeBetween(moment.now).map { random.interval($0) } ?? 60)
    }
}
