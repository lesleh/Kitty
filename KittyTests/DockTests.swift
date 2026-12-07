import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct DockTests {
    @Test func itWalksBackOverTheDockWhenTheDockShrinks() {
        let sim = PetSim()
        sim.run(1, cursor: .farAway)
        sim.onScreenX = 72...1520
        var walked = false
        sim.run(3, cursor: .farAway) { walked = walked || ($0.isWalking && $0.isFacingLeft) }
        #expect(walked)
        #expect(sim.onScreenX.contains(sim.x))
    }

    @Test func itCrouchesAsItLandsThenSulks() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(by: CGVector(dx: 0, dy: 400), over: 1)
        sim.land()
        #expect(sim.isCrouching)
        sim.run(0.5, cursor: .farAwayStill)
        #expect(!sim.isCrouching)
        #expect(sim.eyes == .fedUp)
    }

    @Test func itHangsStillAtTheEndOfTheDockAsTheCursorCarriesOn() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(over: 4)
        sim.hand = CGPoint(x: sim.x, y: sim.y + 20)
        var leans: Set<Int> = []
        sim.carry(by: CGVector(dx: 400, dy: 0), over: 0.3) { leans.insert($0.dangle?.lean ?? 99) }
        #expect(leans == [0])
    }
}
