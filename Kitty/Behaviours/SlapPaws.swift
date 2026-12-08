import CoreGraphics
import Foundation

/// Slapping paws with another pet: walking over to it, facing it, and swatting at its paws in turn.
final class SlapPaws: Action {
    /// What the pet's art draws for the walk over and the swats.
    struct Looks {
        let walk: AnimationName
        /// Frames index `walk`.
        let steps: Clip
        let swatLeft: AnimationName
        let swatRight: AnimationName
        /// Frames index the swat animations.
        let swat: Clip
        /// How far the pet has moved towards its partner during each swat frame, in points.
        let lunge: [CGFloat]
    }

    let speed: CGFloat
    let looks: Looks
    private var standAt: CGFloat = 0
    private var partnerIsRight = false
    private var slapsAt: [Date] = []
    private var endsAt = Date.distantPast
    private var startedAt = Date.distantPast
    private var steps: Playback?
    private var swing: Playback?
    private var lungedBy: CGFloat = 0
    /// A slap missed by more than this, while still walking over, is skipped.
    private static let lateBy: TimeInterval = 0.25

    /// `speed` is the walk over, in points a second.
    init(speed: CGFloat, looks: Looks) {
        self.speed = speed
        self.looks = looks
    }

    var priority: Int { 60 }
    var isPlayingTogether: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        if case .slapPaws = moment.world.game { return true }
        return false
    }

    func start(_ moment: Moment) {
        guard case .slapPaws(let standAt, let partnerIsRight, let slapsAt, let endsAt) = moment.world.game else {
            return
        }
        self.standAt = standAt
        self.partnerIsRight = partnerIsRight
        self.slapsAt = slapsAt
        self.endsAt = endsAt
        startedAt = moment.now
        steps = Playback(clip: looks.steps, startedAt: moment.now)
        swing = nil
        lungedBy = 0
    }

    func update(_ moment: Moment) -> ActionStep? {
        let now = moment.now
        guard now < endsAt, moment.partnerIsPlaying(since: startedAt) else { return nil }
        // Playing keeps the pet awake.
        moment.memory.lastActiveAt = now

        if let swing, let frame = swing.frame(at: now) {
            let target = looks.lunge.indices.contains(frame) ? looks.lunge[frame] : 0
            let dx = (target - lungedBy) * (partnerIsRight ? 1 : -1)
            lungedBy = target
            return ActionStep(
                pose: Pose(animation: partnerIsRight ? looks.swatRight : looks.swatLeft, frame: frame), dx: dx)
        }
        swing = nil

        let remaining = standAt - moment.world.position.x
        if abs(remaining) > 0.5 {
            let step = min(abs(remaining), speed * moment.elapsed)
            return ActionStep(
                pose: Pose(animation: looks.walk, frame: steps?.frame(at: now) ?? 0, isFlipped: remaining < 0),
                dx: remaining < 0 ? -step : step)
        }

        slapsAt.removeAll { now.timeIntervalSince($0) > Self.lateBy }
        if let next = slapsAt.first, now >= next {
            slapsAt.removeFirst()
            swing = Playback(clip: looks.swat, startedAt: now)
            lungedBy = 0
            return update(moment)
        }
        return ActionStep(pose: Pose(animation: .sit, eyes: .open(Gaze(x: partnerIsRight ? 1 : -1, y: 0))))
    }
}
