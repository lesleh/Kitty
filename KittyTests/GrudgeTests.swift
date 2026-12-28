import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct GrudgeTests {
    private func carriedAndPutDown() -> PetSim {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(by: CGVector(dx: -200, dy: 0), over: 1)
        sim.putDown()
        return sim
    }

    @Test func putDownItSulksWithFedUpEyesThenGetsOverIt() {
        let sim = carriedAndPutDown()
        sim.run(1, cursor: .farAwayStill)
        #expect(sim.pose.animation == .sit)
        #expect(sim.eyes == .fedUp)
        #expect(sim.pose.mouth == Cat.Mouth.flat)
        sim.run(4, cursor: .farAwayStill)
        #expect(sim.eyes != .fedUp)
        #expect(sim.pose.mouth != Cat.Mouth.flat)
    }

    @Test func itSulksEvenWithTheCursorClose() {
        let sim = carriedAndPutDown()
        sim.run(1, cursor: .still(CGVector(dx: 0, dy: 100)))
        #expect(sim.eyes == .fedUp)
    }

    @Test func aPatMakesUpForIt() {
        let sim = carriedAndPutDown()
        sim.run(0.5, cursor: .farAwayStill)
        sim.pet()
        sim.run(2, cursor: .farAwayStill)
        #expect(sim.eyes != .fedUp)
    }

    @Test func putDownItSwatsAMovingCursorStraightAway() {
        let sim = carriedAndPutDown()
        var swattedAt: Double?
        var time = 0.0
        sim.run(1, cursor: .moving(CGVector(dx: -60, dy: 0))) { sim in
            time += PetSim.tick
            if swattedAt == nil, sim.swat != nil { swattedAt = time }
        }
        #expect(swattedAt != nil && swattedAt! < 0.1)
    }

    @Test func pettedItStillRestsBeforeSwatting() {
        let sim = PetSim()
        sim.run(1, cursor: .farAwayStill)
        sim.pet()
        var swattedAt: Double?
        var time = 0.0
        sim.run(3, cursor: .moving(CGVector(dx: -60, dy: 0))) { sim in
            time += PetSim.tick
            if swattedAt == nil, sim.swat != nil { swattedAt = time }
        }
        #expect(swattedAt != nil && swattedAt! > 0.7)
    }
}
