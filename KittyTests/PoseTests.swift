import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct PoseTests {
    @Test func aSleepingPetShowsZsThatRiseWithEachBreath() {
        let sim = PetSim()
        sim.run(21, cursor: .farAwayStill)
        var seen: Set<Int> = []
        sim.run(3, cursor: .farAwayStill) { sim in
            #expect(sim.pose.effects == [Cat.Effect.sleep] && sim.pose.effectsRise == sim.pose.frame)
            seen.insert(sim.pose.frame)
        }
        #expect(seen == [0, 1])
    }

    @Test func swatAndWalkFramesCarryTheirOwnEyes() {
        let sim = PetSim()
        sim.run(0.2, cursor: .moving(CGVector(dx: -60, dy: 0)))
        #expect(sim.swat != nil)
        #expect(sim.pose.eyes == nil)
    }

    @Test func aHappyPetSitsWithItsTailAtRest() {
        let sim = PetSim()
        sim.run(0.5, cursor: .farAway)
        sim.pet()
        sim.run(0.5, cursor: .farAway)
        #expect(
            sim.pose
                == Pose(
                    animation: .sit, eyes: .named(Cat.Eyes.happy), mouth: Cat.Mouth.open, effects: [Cat.Effect.heart],
                    hops: 1))
    }
}
