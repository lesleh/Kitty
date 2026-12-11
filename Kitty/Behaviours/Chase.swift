import CoreGraphics
import Foundation

/// A chase with another pet: one runs back and forth, the other runs after it, until the runner stops.
final class Chase: Action {
    /// Points a second. The chaser is a little quicker, so it catches up.
    let runSpeed: CGFloat
    let chaseSpeed: CGFloat
    /// How far behind the runner the chaser keeps, centre to centre.
    let gap: CGFloat
    /// Frames index `animation`.
    let steps: Clip
    let animation: AnimationName
    /// Spots the runner still has to reach. Empty for the chaser.
    private var spots: [CGFloat] = []
    private var isRunner = false
    private var startedAt = Date.distantPast
    private var playback: Playback?
    /// The chaser gives up after this long, in case the runner never stops.
    private static let longest: TimeInterval = 30

    init(runSpeed: CGFloat, chaseSpeed: CGFloat, gap: CGFloat, steps: Clip, animation: AnimationName) {
        self.runSpeed = runSpeed
        self.chaseSpeed = chaseSpeed
        self.gap = gap
        self.steps = steps
        self.animation = animation
    }

    var priority: Int { 60 }
    var isPlayingTogether: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        switch moment.world.game {
        case .runAway, .chase: true
        default: false
        }
    }

    func start(_ moment: Moment) {
        if case .runAway(let spots) = moment.world.game {
            self.spots = spots
            isRunner = true
        } else {
            spots = []
            isRunner = false
        }
        startedAt = moment.now
        playback = Playback(clip: steps, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        let now = moment.now
        guard moment.partnerIsPlaying(since: startedAt), now.timeIntervalSince(startedAt) < Self.longest else {
            return nil
        }
        // Playing keeps the pet awake.
        moment.memory.lastActiveAt = now
        let x = moment.world.position.x
        let frame = playback?.frame(at: now) ?? 0

        if isRunner {
            guard let spot = spots.first else { return nil }
            let remaining = spot - x
            let step = min(abs(remaining), runSpeed * moment.elapsed)
            if abs(remaining) <= step { spots.removeFirst() }
            return ActionStep(
                pose: Pose(animation: animation, frame: frame, isFlipped: remaining < 0),
                dx: remaining < 0 ? -step : step, isLast: spots.isEmpty)
        }

        guard let runner = moment.world.neighbours.first(where: \.isPlayingTogether) ?? moment.world.neighbours.first
        else { return nil }
        // Keep behind the runner, on whichever side the chaser is now. A runner that turns runs past it.
        let target = runner.x + (runner.isOnLeft ? gap : -gap)
        let remaining = target - x
        guard abs(remaining) > 0.5 else {
            return ActionStep(pose: Pose(animation: .sit, eyes: .open(Gaze(x: runner.isOnLeft ? -1 : 1, y: 0))))
        }
        let step = min(abs(remaining), chaseSpeed * moment.elapsed)
        return ActionStep(
            pose: Pose(animation: animation, frame: frame, isFlipped: remaining < 0), dx: remaining < 0 ? -step : step)
    }
}
