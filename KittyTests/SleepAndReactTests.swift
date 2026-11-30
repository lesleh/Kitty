import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct SleepAndReactTests {
    @Test func fallsAsleepAfterTwentySecondsWithoutCursorMovement() {
        let sim = PetSim()
        sim.run(19.9, cursor: .farAwayStill)
        #expect(!sim.isAsleep)
        sim.run(0.3, cursor: .farAwayStill)
        #expect(sim.isAsleep)
    }

    @Test func movingTheCursorWakesIt() {
        let sim = PetSim()
        sim.run(21, cursor: .farAwayStill)
        #expect(sim.isAsleep)
        sim.run(PetSim.tick * 2, cursor: .farAway)
        #expect(!sim.isAsleep)
    }

    @Test func breathesEveryOnePointFourSeconds() {
        let sim = PetSim()
        sim.run(21, cursor: .farAwayStill)
        var changes: [Double] = []
        var last = sim.breathFrame
        var time = 0.0
        sim.run(10, cursor: .farAwayStill) { sim in
            time += PetSim.tick
            if sim.breathFrame != last { changes.append(time) }
            last = sim.breathFrame
        }
        let gaps = zip(changes.dropFirst(), changes).map { $0 - $1 }
        #expect(gaps.count >= 5)
        #expect(gaps.allSatisfy { abs($0 - 1.4) < 0.05 })
    }

    @Test func pettingShowsAHappyFaceAndHeartForOneAndAHalfSeconds() {
        let sim = PetSim()
        sim.run(1, cursor: .farAway)
        sim.pet()
        #expect(sim.hops == 1)
        sim.run(1.4, cursor: .farAway)
        #expect(sim.eyes == .happy)
        #expect(sim.isMouthOpen && sim.showsHeart)
        sim.run(0.2, cursor: .farAway)
        #expect(sim.eyes != .happy)
        #expect(!sim.showsHeart)
    }

    @Test func pettingAgainRestartsTheHappyTimeAndHopsAgain() {
        let sim = PetSim()
        sim.pet()
        sim.run(1, cursor: .farAway)
        sim.pet()
        #expect(sim.hops == 2)
        sim.run(1.4, cursor: .farAway)
        #expect(sim.eyes == .happy)
    }

    @Test func pettingStopsAWalk() {
        let sim = PetSim()
        var guardTicks = 0
        while !sim.isWalking && guardTicks < 18000 {
            sim.run(PetSim.tick, cursor: .farAway)
            guardTicks += 1
        }
        #expect(sim.isWalking)
        sim.pet()
        sim.run(PetSim.tick, cursor: .farAway)
        #expect(!sim.isWalking)
        #expect(sim.eyes == .happy)
    }

    @Test func droppingTheCatStopsAWalk() {
        let sim = PetSim()
        var guardTicks = 0
        while !sim.isWalking && guardTicks < 18000 {
            sim.run(PetSim.tick, cursor: .farAway)
            guardTicks += 1
        }
        sim.drop(atX: 800)
        sim.run(PetSim.tick, cursor: .farAway)
        #expect(!sim.isWalking)
        #expect(sim.x == 800)
    }
}
