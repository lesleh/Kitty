import CoreGraphics
import Foundation

@testable import Kitty

/// A repeatable random number generator for tests (SplitMix64).
struct SeededRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

/// Where the cursor is, relative to where the cat's eyes were at the start of the test or its last drop
/// (y pointing up, as on screen). The cursor stays put on screen if the cat walks off.
enum Cursor {
    /// Wiggles 3pt left and right every tick, which counts as moving.
    case moving(CGVector)
    case still(CGVector)

    static let farAway = Cursor.moving(CGVector(dx: 600, dy: 300))
    static let farAwayStill = Cursor.still(CGVector(dx: 600, dy: 300))
}

/// What the eyes look like, as drawn.
enum SeenEyes: Equatable {
    case open(x: Int, y: Int)
    case closed
    case happy
    case hunting
    case fedUp
    /// Eyes in the art that the tests do not name.
    case other(String)
}

/// Runs a pet in fake time at 30 ticks a second and reports what you would see.
/// Tests talk only to this, so they keep working while the pet's insides change.
final class PetSim {
    static let tick: TimeInterval = 1.0 / 30
    /// A 1728pt-wide screen with a 128pt-wide cat: its centre can be from 72 to 1656.
    static let screen: ClosedRange<CGFloat> = 72...1656
    /// The screen's edges and top, which the ball of yarn bounces off.
    static let room = Room(walls: 0...1728, roof: 800)

    /// Midnight UTC on a day in 2026; runs start at `hour` past it.
    private static let midnight = Date(timeIntervalSinceReferenceDate: 799_977_600)
    private(set) var now: Date
    private(set) var x: CGFloat
    let y: CGFloat = 200
    private var tickCount = 0
    private var anchor: CGPoint
    private var lastMouse: CGPoint
    let brain: Brain
    let playroom: Playroom
    /// Where the cat's centre can be with it all over the Dock. Narrow it to shrink the Dock.
    var onScreenX = PetSim.screen
    /// Where a held cat hangs from, when not the cursor: the end of the Dock, past which the cursor goes on.
    var hand: CGPoint?
    /// Every time the cat hit the ball: how high the ball was, and how high the cat had hopped.
    private(set) var bats: [(height: CGFloat, lift: Int)] = []

    /// Starts at midday by default, when the cat is neither sleepy nor lively. Without `lifelikeSleep`, the cat
    /// never naps with the cursor busy, sleeps after exactly `sleepAfter` and wakes the moment the cursor moves,
    /// so tests can name those times.
    init(x: CGFloat = 1584, seed: UInt64 = 1, hour: Int = 12, lifelikeSleep: Bool = false) {
        self.x = x
        now = Self.midnight + TimeInterval(hour) * 3600
        anchor = CGPoint(x: x, y: y)
        lastMouse = CGPoint(x: x + 600, y: y + 300)
        var tuning = CatTuning()
        tuning.calendar.timeZone = TimeZone(identifier: "UTC")!
        if !lifelikeSleep {
            tuning.timeBetweenNaps = [:]
            tuning.sleepSpread = 1...1
            tuning.wakeDelay = 0...0
        }
        brain = Cat(tuning: tuning).makeBrain(now: now, random: Randomness(SeededRandom(state: seed)))
        playroom = Playroom(random: Randomness(SeededRandom(state: seed &+ 1000)))
    }

    /// Runs for `seconds`, calling `each` after every tick.
    func run(_ seconds: Double, cursor: Cursor, each: (PetSim) -> Void = { _ in }) {
        for _ in 0..<Int((seconds / Self.tick).rounded()) {
            step(cursor: cursor, by: Self.tick)
            each(self)
        }
    }

    /// One tick after a gap of `seconds`, as after the Mac wakes from sleep.
    func step(cursor: Cursor, by seconds: TimeInterval) {
        now += seconds
        tickCount += 1
        let mouse: CGPoint
        switch cursor {
        case .moving(let offset):
            mouse = CGPoint(x: anchor.x + offset.dx + CGFloat(tickCount % 2) * 3, y: anchor.y + offset.dy)
        case .still(let offset):
            mouse = CGPoint(x: anchor.x + offset.dx, y: anchor.y + offset.dy)
        }
        update(mouse: mouse)
    }

    /// One tick, with time already moved on, and the cursor at `mouse`.
    private func update(mouse: CGPoint) {
        lastMouse = mouse
        let step = brain.update(
            World(
                now: now, cursor: mouse, position: CGPoint(x: x, y: y), onScreenX: onScreenX, yarn: playroom.yarn,
                hand: hand))
        x += step.dx
        if step.bat != nil, let yarn = playroom.yarn { bats.append((yarn.height, pose.lift)) }
        playroom.update(now: now, petX: x, petIsAwake: !brain.isAsleep, bat: step.bat, room: Self.room)
    }

    /// Hands events over straight away, with no time passing and the cursor where it was.
    private func deliver(_ events: [PetEvent]) {
        x +=
            brain.update(
                World(
                    now: now, cursor: lastMouse, position: CGPoint(x: x, y: y), onScreenX: onScreenX, events: events,
                    yarn: playroom.yarn, hand: hand)
            ).dx
    }

    func pet() {
        deliver([.petted])
    }

    /// Picks the cat up and drops it at `x`, as a drag does.
    func drop(atX newX: CGFloat) {
        deliver([.pickedUp])
        x = newX
        anchor = CGPoint(x: x, y: y)
        deliver([.dropped(x: newX)])
    }

    /// Grabs the cat by the scruff, with the cursor on its head.
    func pickUp() {
        lastMouse = CGPoint(x: x, y: y + 20)
        deliver([.pickedUp])
    }

    /// Carries a held cat by `offset` at an even speed over `seconds`, a tick at a time. A zero offset holds it still.
    func carry(by offset: CGVector = .zero, over seconds: Double, each: (PetSim) -> Void = { _ in }) {
        let ticks = Int((seconds / Self.tick).rounded())
        let start = lastMouse
        for tick in 1...ticks {
            now += Self.tick
            tickCount += 1
            let t = CGFloat(tick) / CGFloat(ticks)
            update(mouse: CGPoint(x: start.x + offset.dx * t, y: start.y + offset.dy * t))
            each(self)
        }
    }

    /// Lets go of a held cat where it is.
    func putDown() {
        x = lastMouse.x
        anchor = CGPoint(x: x, y: y)
        deliver([.dropped(x: x)])
    }

    /// Lets go of a held cat above the Dock, so it starts to fall.
    func letGoInTheAir() {
        hand = nil
        x = lastMouse.x
        deliver([.letGo])
    }

    /// A falling cat lands on the Dock, straight below where it was let go.
    func land() {
        anchor = CGPoint(x: x, y: y)
        deliver([.dropped(x: x), .landed])
    }

    /// Picks Give yarn from the menu.
    func giveYarn() {
        playroom.give(near: x, room: Self.room, now: now)
    }

    /// Grabs the ball with the cursor, drags it through `points` one tick apart, and lets go.
    func flick(through points: [(x: CGFloat, height: CGFloat)]) {
        playroom.grab(now: now)
        for point in points {
            step(cursor: .farAway, by: Self.tick)
            playroom.drag(toX: point.x, height: point.height, room: Self.room, now: now)
        }
        playroom.release(now: now)
    }

    /// Grabs the ball and holds it at `x`, with its bottom `height` above the ground, for `seconds`. The cursor
    /// sits on the ball, which is `eyeHeight` below the cat's eyes when on the ground.
    func hold(atX ballX: CGFloat, height: CGFloat, for seconds: Double, each: (PetSim) -> Void = { _ in }) {
        if playroom.yarn?.isHeld != true { playroom.grab(now: now) }
        playroom.drag(toX: ballX, height: height, room: Self.room, now: now)
        let cursor = CGVector(dx: ballX - anchor.x, dy: height - Self.eyeHeight)
        run(seconds, cursor: .moving(cursor)) { sim in
            sim.playroom.drag(toX: ballX, height: height, room: Self.room, now: sim.now)
            each(sim)
        }
    }

    /// Lets go of a held ball without throwing it.
    func letGo() {
        playroom.release(now: now)
    }

    /// Roughly how high the cat's eyes are above its ground, for pointing the cursor at a held ball.
    static let eyeHeight: CGFloat = 40

    var allowedX: ClosedRange<CGFloat> {
        Wander.walkableX(home: brain.homeX, onScreenX: Self.screen, radius: CatTuning().wanderRadius)
    }

    // What you would see, read from the pose the view draws.

    var pose: Pose { brain.pose }
    var isAsleep: Bool { brain.isAsleep }
    var isWalking: Bool { pose.animation == Cat.Animation.walk }
    var isRunning: Bool { pose.animation == Cat.Animation.run }
    var isCrouching: Bool { pose.animation == Cat.Animation.crouch }
    var isFalling: Bool { pose.animation == Cat.Animation.fall }
    var isFacingLeft: Bool { pose.isFlipped }

    /// The swat being drawn: which paw and which frame.
    var swat: (isLeft: Bool, frame: Int)? {
        switch pose.animation {
        case Cat.Animation.swatLeft: (true, pose.frame)
        case Cat.Animation.swatRight: (false, pose.frame)
        default: nil
        }
    }

    /// The eyes drawn on the sitting cat, or nil when the pose has its own eyes.
    var eyes: SeenEyes? {
        switch pose.eyes {
        case .open(let gaze): .open(x: gaze.x, y: gaze.y)
        case .named(Cat.Eyes.closed): .closed
        case .named(Cat.Eyes.happy): .happy
        case .named(Cat.Eyes.hunting): .hunting
        case .named(Cat.Eyes.fedUp): .fedUp
        case .named(let other): .other(other.rawValue)
        case nil: nil
        }
    }

    /// While held: how far the body leans and the legs and tail swing, in frame steps, positive to the right.
    var dangle: (lean: Int, swing: Int)? {
        guard pose.animation == Cat.Animation.dangle else { return nil }
        let swings = 2 * Cat.dangling.swings + 1
        return (pose.frame / swings - Cat.dangling.leans, pose.frame % swings - Cat.dangling.swings)
    }

    var isMouthOpen: Bool { pose.mouth == Cat.Mouth.open }
    var showsHeart: Bool { pose.effects.contains(Cat.Effect.heart) }
    /// Tail position while sitting: 0 at rest, 1 up, 2 down.
    var tailFrame: Int? { pose.animation == .sit ? pose.frame : nil }
    var breathFrame: Int? { pose.animation == Cat.Animation.sleep ? pose.frame : nil }
    var walkFrame: Int? { isWalking ? pose.frame : nil }
    var hops: Int { pose.hops }
    var yarn: Yarn? { playroom.yarn }
}
