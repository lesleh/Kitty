import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct WanderTests {
    /// Runs 10 minutes with a moving cursor far away and returns how far the cat went.
    private func wander(_ sim: PetSim) -> (walks: Int, lowest: CGFloat, highest: CGFloat) {
        var walks = 0
        var wasWalking = false
        var lowest = sim.x
        var highest = sim.x
        sim.run(600, cursor: .farAway) { sim in
            lowest = min(lowest, sim.x)
            highest = max(highest, sim.x)
            if sim.isWalking && !wasWalking { walks += 1 }
            wasWalking = sim.isWalking
        }
        return (walks, lowest, highest)
    }

    @Test func staysNearHomeInTheCorner() {
        let sim = PetSim(x: 1584)
        let result = wander(sim)
        #expect(result.walks > 10)
        #expect(sim.allowedX == 1434...1656)
        #expect(result.lowest >= 1434 - 1)
        #expect(result.highest <= 1656 + 1)
    }

    @Test func droppingMovesHome() {
        let sim = PetSim()
        sim.drop(atX: 500)
        let result = wander(sim)
        #expect(sim.allowedX == 350...650)
        #expect(result.lowest >= 349 && result.highest <= 651)
    }

    @Test func staysOnScreenNearTheLeftEdge() {
        let sim = PetSim()
        sim.drop(atX: 90)
        let result = wander(sim)
        #expect(sim.allowedX == 72...240)
        #expect(result.lowest >= 71)
    }

    @Test func walksBackOnScreenWhenDroppedOffIt() {
        let sim = PetSim()
        sim.drop(atX: 3000)
        _ = wander(sim)
        #expect(sim.allowedX == 1506...1656)
        #expect((1505...1657).contains(sim.x))
    }

    @Test func facesTheWayItWalksAndCyclesFourFrames() {
        let sim = PetSim()
        var frames = Set<Int>()
        var checked = 0
        var previousX = sim.x
        sim.run(120, cursor: .farAway) { sim in
            if let frame = sim.walkFrame {
                frames.insert(frame)
                if sim.x != previousX {
                    #expect(sim.isFacingLeft == (sim.x < previousX))
                    checked += 1
                }
            }
            previousX = sim.x
        }
        #expect(frames == [0, 1, 2, 3])
        #expect(checked > 0)
    }

    @Test func aLongGapBetweenTicksDoesNotMakeTheCatJump() {
        let sim = PetSim()
        sim.run(60, cursor: .farAway) { _ in }
        // Find a moment mid-walk, then skip 10 seconds in one tick. Walks can be minutes apart near the
        // edge of home, so allow up to 10 minutes to find one.
        var guardTicks = 0
        while !sim.isWalking && guardTicks < 18000 {
            sim.run(PetSim.tick, cursor: .farAway)
            guardTicks += 1
        }
        #expect(sim.isWalking)
        let before = sim.x
        sim.step(cursor: .farAway, by: 10)
        // At most 0.1 seconds of walking at 40 points a second.
        #expect(abs(sim.x - before) <= 4.01)
    }
}
