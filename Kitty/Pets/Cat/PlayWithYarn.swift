import CoreGraphics
import Foundation

/// Chasing a ball of yarn along the ground and batting it away. A ball low enough gets a swat, one a little
/// higher gets a hop and a swat, and one higher still gets waited for underneath. A ball pinned against the side
/// of the screen gets hooked back out over the cat's head. After playing for a while the
/// cat gets bored, walks home and leaves that ball alone until it is given or picked up again.
///
/// The cat chases a ball in the cursor's hold too, and swats at it, though a held ball does not move. Held
/// higher than it can chase, the cat sits where it is and watches the ball. Time the ball is held does not
/// count towards getting bored.
final class PlayWithYarn: Action {
    struct Tuning {
        /// Points a second, running after the ball and walking home.
        var runSpeed: CGFloat
        var walkSpeed: CGFloat
        /// How far from the ball the cat's centre stops to bat it, in points.
        var reach: CGFloat
        /// How high the bottom of the ball can be for a swat from the ground, and for a hop and a swat.
        var pawReach: CGFloat
        var jumpReach: CGFloat
        /// A held ball whose bottom is higher than this is too high to chase.
        var chaseHeldBelow: CGFloat
        /// How hard a bat hits the ball, in points a second: away from the cat, and up.
        var batAcross: ClosedRange<CGFloat>
        var batUp: ClosedRange<CGFloat>
        /// A ball closer than this to the edge of where the cat can walk is cornered against the side of the
        /// screen, so the cat hooks it back the other way instead of batting it into the side.
        var hookWithin: CGFloat
        /// The share of swats at a ball in reach that miss it, from 0 to 1.
        var missChance: CGFloat
        /// How long the cat plays with one ball before it gets bored, not counting time the ball is held.
        var boredAfter: ClosedRange<TimeInterval>
    }

    /// What the cat's art draws while it plays.
    struct Looks {
        let run: Clip
        let walk: Clip
        /// Frames index the swat animations. The paw hits the ball as `hitFrame` starts.
        let swat: Clip
        let hitFrame: Int
    }

    private enum Phase {
        case chasing
        case batting(startedAt: Date, isLeft: Bool, jump: Int, hasHit: Bool)
        case goingHome

        var isGoingHome: Bool {
            if case .goingHome = self { return true }
            return false
        }
    }

    let tuning: Tuning
    let looks: Looks
    private let random: Randomness

    private var phase = Phase.chasing
    /// The game being played, how long the cat has played it, and how long it takes to get bored.
    private var game: Int?
    private var played: TimeInterval = 0
    private var boredAfter: TimeInterval = 0
    private var boredOf: Int?
    private var steps: Playback?

    init(tuning: Tuning, looks: Looks, random: Randomness) {
        self.tuning = tuning
        self.looks = looks
        self.random = random
    }

    var priority: Int { 42 }
    var interrupts: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        guard let yarn = moment.world.yarn else { return false }
        return yarn.game != boredOf
    }

    func start(_ moment: Moment) {
        phase = .chasing
        steps = Playback(clip: looks.run, startedAt: moment.now)
        if let yarn = moment.world.yarn, yarn.game != game {
            game = yarn.game
            played = 0
            boredAfter = random.interval(tuning.boredAfter)
        }
    }

    func update(_ moment: Moment) -> ActionStep? {
        guard let yarn = moment.world.yarn else { return nil }
        // A new game, such as the ball being picked up, calls the cat back even on its way home.
        if yarn.game != game {
            start(moment)
        }
        if phase.isGoingHome { return walkHome(moment) }
        moment.memory.lastActiveAt = moment.now
        if !yarn.isHeld { played += moment.elapsed }
        if case .batting(let startedAt, let isLeft, let jump, let hasHit) = phase {
            return bat(yarn, moment, startedAt: startedAt, isLeft: isLeft, jump: jump, hasHit: hasHit)
        }
        if isBored(yarn) { return goHome(moment) }
        return chase(yarn, moment)
    }

    func stop(_ moment: Moment) {
        steps = nil
        if phase.isGoingHome { phase = .chasing }
    }

    /// Runs to the near side of the ball, then bats it or waits for it to come down. A held ball too high to chase
    /// gets watched from where the cat is.
    private func chase(_ yarn: Yarn, _ moment: Moment) -> ActionStep {
        if yarn.isHeld, yarn.height > tuning.chaseHeldBelow {
            // The cursor holds the ball, so looking at the cursor looks at the ball.
            return ActionStep(pose: Pose(animation: .sit, eyes: .open(Gaze(toward: moment.cursorOffset))))
        }
        let x = moment.world.position.x
        let isLeft = yarn.x < x
        let target = (yarn.x + (isLeft ? tuning.reach : -tuning.reach)).clamped(to: moment.world.onScreenX)
        let remaining = target - x
        let step = min(abs(remaining), tuning.runSpeed * moment.elapsed)

        if abs(remaining) <= step + 2 {
            if yarn.height <= tuning.pawReach {
                return startBat(isLeft: isLeft, jump: 0, moment, dx: remaining)
            }
            if yarn.height <= tuning.jumpReach, yarn.velocity.dy <= 0 {
                let jump = max(2, Int((yarn.height / 4).rounded()))
                return startBat(isLeft: isLeft, jump: jump, moment, dx: remaining)
            }
        }
        if abs(remaining) > step + 2 {
            let frame = steps?.frame(at: moment.now) ?? 0
            return ActionStep(
                pose: Pose(animation: Cat.Animation.run, frame: frame, isFlipped: remaining < 0),
                dx: remaining < 0 ? -step : step)
        }
        // Underneath a ball too high to reach: sit and watch it.
        let gaze = Gaze(x: isLeft ? -1 : 1, y: yarn.height > tuning.pawReach ? -1 : 1)
        return ActionStep(pose: Pose(animation: .sit, eyes: .open(gaze)), dx: remaining)
    }

    private func startBat(isLeft: Bool, jump: Int, _ moment: Moment, dx: CGFloat) -> ActionStep {
        phase = .batting(startedAt: moment.now, isLeft: isLeft, jump: jump, hasHit: false)
        return ActionStep(pose: swatPose(isLeft: isLeft, frame: looks.swat.frames[0], lift: 0), dx: dx)
    }

    /// A swat, from the ground or in a hop. The ball is hit as the paw comes through, if it is still in reach.
    private func bat(
        _ yarn: Yarn, _ moment: Moment, startedAt: Date, isLeft: Bool, jump: Int, hasHit: Bool
    ) -> ActionStep {
        let playback = Playback(clip: looks.swat, startedAt: startedAt)
        guard let frame = playback.frame(at: moment.now) else {
            if isBored(yarn) { return goHome(moment) }
            phase = .chasing
            steps = Playback(clip: looks.run, startedAt: moment.now)
            return chase(yarn, moment)
        }
        let progress = moment.now.timeIntervalSince(startedAt) / looks.swat.duration
        let lift = Int((sin(.pi * progress) * Double(jump)).rounded())
        var step = ActionStep(pose: swatPose(isLeft: isLeft, frame: frame, lift: lift))

        if !hasHit, frame >= looks.hitFrame {
            phase = .batting(startedAt: startedAt, isLeft: isLeft, jump: jump, hasHit: true)
            let reachesAcross = abs(yarn.x - moment.world.position.x) <= tuning.reach + 28
            let reachesUp = yarn.height <= (jump > 0 ? tuning.jumpReach + 20 : tuning.pawReach + 12)
            if reachesAcross, reachesUp, !yarn.isHeld {
                let across = random.value(in: tuning.batAcross)
                let up = random.value(in: tuning.batUp)
                let hits = random.value(in: 0...1) >= tuning.missChance
                if hits, isCornered(yarn, moment, isLeft: isLeft) {
                    // Up and back over the cat's head, out towards the open screen.
                    step.bat = CGVector(dx: isLeft ? across : -across, dy: up)
                } else if hits {
                    step.bat = CGVector(dx: isLeft ? -across : across, dy: up * (jump > 0 ? 0.5 : 1))
                }
            }
        }
        return step
    }

    private func swatPose(isLeft: Bool, frame: Int, lift: Int) -> Pose {
        Pose(animation: isLeft ? Cat.Animation.swatLeft : Cat.Animation.swatRight, frame: frame, lift: lift)
    }

    /// Whether the ball is close to the side of the screen it would be batted towards.
    private func isCornered(_ yarn: Yarn, _ moment: Moment, isLeft: Bool) -> Bool {
        let walkable = moment.world.onScreenX
        let room = isLeft ? yarn.x - walkable.lowerBound : walkable.upperBound - yarn.x
        return room < tuning.hookWithin
    }

    /// Played long enough with this ball, and nobody is holding it.
    private func isBored(_ yarn: Yarn) -> Bool {
        !yarn.isHeld && played >= boredAfter
    }

    private func goHome(_ moment: Moment) -> ActionStep {
        phase = .goingHome
        boredOf = game
        steps = Playback(clip: looks.walk, startedAt: moment.now)
        return walkHome(moment)
    }

    /// Bored: walks back home and finishes there.
    private func walkHome(_ moment: Moment) -> ActionStep {
        let x = moment.world.position.x
        let home = (moment.memory.homeX ?? x).clamped(to: moment.world.onScreenX)
        let remaining = home - x
        let step = min(abs(remaining), tuning.walkSpeed * moment.elapsed)
        let frame = steps?.frame(at: moment.now) ?? 0
        return ActionStep(
            pose: Pose(animation: Cat.Animation.walk, frame: frame, isFlipped: remaining < 0),
            dx: remaining < 0 ? -step : step, isLast: abs(remaining) <= step)
    }
}
