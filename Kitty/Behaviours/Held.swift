import CoreGraphics
import Foundation

/// Being dragged, then falling back to the Dock. Nothing else starts until the pet is down; the brain makes
/// where it lands its new home.
/// A pet with dangling art hangs from the cursor and swings as it moves. Any other pet sits.
final class Held: Action {
    /// The dangling frames in the pet's art: a grid of body leans, each with every swing of the legs and tail.
    struct Looks {
        var animation: AnimationName
        /// Lean steps each way, and swing steps each way.
        var leans: Int
        var swings: Int
        /// The swing each step stands for, in radians.
        var leanStep: CGFloat
        var swingStep: CGFloat
        /// Eyes while hanging, however hard it is swung.
        var eyes: FaceName
    }

    let looks: Looks?
    let tuning: Dangle.Tuning
    private var dangle: Dangle?

    init(looks: Looks? = nil, tuning: Dangle.Tuning = Dangle.Tuning()) {
        self.looks = looks
        self.tuning = tuning
    }

    var priority: Int { 100 }
    var interrupts: Bool { true }
    var showsSittingDetails: Bool { looks == nil }

    func wants(_ moment: Moment) -> Bool { moment.happened(.pickedUp) }

    func start(_ moment: Moment) {
        dangle = Dangle(hand: moment.world.hand ?? moment.world.cursor, tuning: tuning)
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.droppedAt != nil { return nil }
        guard let looks, var dangle else {
            return ActionStep(pose: Pose(animation: .sit, eyes: .open(Gaze())))
        }
        dangle.update(hand: moment.world.hand ?? moment.world.cursor, elapsed: moment.elapsed)
        self.dangle = dangle

        let lean = Self.step(dangle.bodyAngle, by: looks.leanStep, upTo: looks.leans)
        let swing = Self.step(dangle.limbAngle, by: looks.swingStep, upTo: looks.swings)
        return ActionStep(
            pose: Pose(
                animation: looks.animation, frame: (lean + looks.leans) * (2 * looks.swings + 1) + swing + looks.swings,
                eyes: .named(looks.eyes)))
    }

    func stop(_ moment: Moment) {
        dangle = nil
    }

    /// The nearest step to an angle, no further than `upTo` steps either way.
    private static func step(_ angle: CGFloat, by size: CGFloat, upTo most: Int) -> Int {
        Int((angle / size).rounded()).clamped(to: -most...most)
    }
}
