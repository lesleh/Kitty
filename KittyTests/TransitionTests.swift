import CoreGraphics
import Testing

@testable import Kitty

/// The frames between sitting, walking and sleeping.
@MainActor
struct TransitionTests {
    /// Each new animation and frame shown, such as "walk 0".
    private func shown(_ sim: PetSim) -> String { "\(sim.pose.animation.rawValue) \(sim.pose.frame)" }

    /// Runs until the cat shows `animation`, for up to 10 minutes.
    private func run(_ sim: PetSim, until animation: AnimationName, cursor: Cursor = .farAway) {
        var ticks = 0
        while sim.pose.animation != animation && ticks < 18000 {
            sim.run(PetSim.tick, cursor: cursor)
            ticks += 1
        }
        #expect(sim.pose.animation == animation)
    }

    @Test func standsUpToWalkWithoutSlidingAndSitsDownAfter() {
        let sim = PetSim()
        run(sim, until: Cat.Animation.standUp)
        let start = sim.x
        var up: [String] = []
        var isFacingLeft = sim.isFacingLeft
        while sim.pose.animation == Cat.Animation.standUp {
            #expect(sim.x == start)
            if up.last != shown(sim) { up.append(shown(sim)) }
            isFacingLeft = sim.isFacingLeft
            sim.run(PetSim.tick, cursor: .farAway)
        }
        #expect(up == ["stand-up 0", "stand-up 1"])
        #expect(sim.isWalking && sim.isFacingLeft == isFacingLeft)

        run(sim, until: Cat.Animation.standUp)
        #expect(sim.x != start)
        var down: [String] = []
        while sim.pose.animation == Cat.Animation.standUp {
            #expect(sim.isFacingLeft == isFacingLeft)
            if down.last != shown(sim) { down.append(shown(sim)) }
            sim.run(PetSim.tick, cursor: .farAway)
        }
        #expect(down == ["stand-up 1", "stand-up 0"])
        #expect(sim.pose.animation == .sit)
    }

    @Test func liesDownToSleepAndGetsUpToYawn() {
        let sim = PetSim()
        var frames: [Int] = []
        let note = { (sim: PetSim) in
            if sim.pose.animation == Cat.Animation.lieDown, frames.last != sim.pose.frame {
                frames.append(sim.pose.frame)
            }
        }
        sim.run(20.9, cursor: .farAwayStill, each: note)
        #expect(frames == [0, 1])
        #expect(sim.breathFrame == 0)
        frames = []
        sim.run(0.5, cursor: .farAway, each: note)
        #expect(frames == [1, 0])
        #expect(sim.pose.mouth == Cat.Mouth.yawn)
    }

    @Test func noZsUntilItHasLainDown() {
        let sim = PetSim()
        run(sim, until: Cat.Animation.lieDown, cursor: .farAwayStill)
        #expect(sim.isAsleep && sim.pose.effects.isEmpty)
    }

    @Test(arguments: [Cat.Animation.standUp, Cat.Animation.lieDown])
    func aPatCutsATransitionShort(animation: AnimationName) {
        let sim = PetSim()
        run(sim, until: animation, cursor: animation == Cat.Animation.lieDown ? .farAwayStill : .farAway)
        sim.pet()
        #expect(sim.eyes == .happy && sim.showsHeart)
    }

    @Test func aPatOnASleepingCatWakesItAtOnce() {
        let sim = PetSim()
        sim.run(22, cursor: .farAwayStill)
        sim.pet()
        #expect(sim.pose.animation == .sit && sim.eyes == .happy)
    }

    @Test func pickingItUpCutsATransitionShort() {
        let sim = PetSim()
        run(sim, until: Cat.Animation.standUp)
        sim.pickUp()
        #expect(sim.pose.animation == Cat.Animation.dangle)
    }
}
