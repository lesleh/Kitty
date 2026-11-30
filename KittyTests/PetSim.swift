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
}

/// Runs a pet in fake time at 30 ticks a second and reports what you would see.
/// Tests talk only to this, so they keep working while the pet's insides change.
final class PetSim {
    static let tick: TimeInterval = 1.0 / 30
    /// A 1728pt-wide screen with a 128pt-wide cat: its centre can be from 72 to 1656.
    static let screen: ClosedRange<CGFloat> = 72...1656

    private(set) var now = Date(timeIntervalSinceReferenceDate: 800_000_000)
    private(set) var x: CGFloat
    let y: CGFloat = 200
    private var tickCount = 0
    private var anchor: CGPoint
    let model: PetModel

    init(x: CGFloat = 1584, seed: UInt64 = 1) {
        self.x = x
        anchor = CGPoint(x: x, y: y)
        model = PetModel(now: now, random: Randomness(SeededRandom(state: seed)))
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
        x += model.update(mouse: mouse, catCentre: CGPoint(x: x, y: y), onScreenX: Self.screen, now: now)
    }

    func pet() {
        model.pet(now: now)
    }

    /// Drops the cat at `x`, as at the end of a drag.
    func drop(atX newX: CGFloat) {
        x = newX
        anchor = CGPoint(x: x, y: y)
        model.placed(atX: newX, now: now)
    }

    var allowedX: ClosedRange<CGFloat> { model.walkableX(onScreenX: Self.screen) }

    // What you would see.

    var isAsleep: Bool { model.mood == .asleep }

    var isWalking: Bool {
        if case .walking = model.activity, !isAsleep { return true }
        return false
    }

    var isFacingLeft: Bool { model.isFacingLeft }

    /// The swat being drawn: which paw and which frame.
    var swat: (isLeft: Bool, frame: Int)? {
        guard !isAsleep, !isWalking, let swat = model.swat else { return nil }
        return (swat.isLeft, swat.frame)
    }

    var isSittingStill: Bool { !isAsleep && !isWalking && swat == nil }

    /// The eyes drawn on the sitting cat, or nil when the pose has its own eyes.
    var eyes: SeenEyes? {
        guard isSittingStill else { return nil }
        if model.mood == .happy { return .happy }
        if model.isHunting { return .hunting }
        if model.isBlinking { return .closed }
        return .open(x: model.gaze.x, y: model.gaze.y)
    }

    var isMouthOpen: Bool { isSittingStill && model.mood == .happy }
    var showsHeart: Bool { isMouthOpen }
    /// Tail position while sitting still: 0 at rest, 1 up, 2 down.
    var tailFrame: Int? { isSittingStill && model.mood != .happy ? model.tailFrame : (isSittingStill ? 0 : nil) }
    var breathFrame: Int? { isAsleep ? model.breathFrame : nil }
    var walkFrame: Int? { isWalking ? model.stepFrame % 4 : nil }
    var hops: Int { model.petCount }
}
