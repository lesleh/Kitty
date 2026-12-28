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

    @Test func itFallsLookingScaredWithItsLegsPaddling() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(by: CGVector(dx: 0, dy: 400), over: 1)
        sim.letGoInTheAir()
        var frames: Set<Int> = []
        sim.run(0.5, cursor: .farAway) { frames.insert($0.isFalling ? $0.pose.frame : -1) }
        #expect(frames == [0, 1])
        #expect(sim.pose.eyes == .named(Cat.Eyes.scared))
    }

    @Test func pickingItUpMidFallCatchesIt() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(over: 1)
        sim.letGoInTheAir()
        sim.run(0.2, cursor: .farAway)
        sim.pickUp()
        sim.carry(over: 0.5)
        #expect(sim.dangle != nil)
    }

    @Test func itCrouchesAsItLandsThenSulks() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(by: CGVector(dx: 0, dy: 400), over: 1)
        sim.letGoInTheAir()
        sim.run(0.3, cursor: .farAwayStill)
        sim.land()
        #expect(sim.isCrouching)
        sim.run(0.4, cursor: .farAwayStill)
        #expect(!sim.isCrouching)
        // Fed up for a second, apart from any blink.
        var eyes: Set<String> = []
        sim.run(1, cursor: .farAwayStill) { eyes.insert("\($0.eyes.map { "\($0)" } ?? "none")") }
        #expect(eyes.isSubset(of: ["fedUp", "closed"]) && eyes.contains("fedUp"))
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
