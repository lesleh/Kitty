import CoreGraphics
import Foundation
import Testing

@testable import Kitty

@MainActor
struct YarnTests {
    private let ceiling = YarnTuning().ceiling
    private let play = CatTuning().yarn

    /// A cat at x 900 that has just been given a ball of yarn.
    private func game(seed: UInt64 = 1) -> PetSim {
        let sim = PetSim(x: 900, seed: seed)
        sim.run(1, cursor: .farAway)
        sim.giveYarn()
        return sim
    }

    @Test func givingYarnTossesInABallThatTheCatRunsAfterAndBats() {
        let sim = game()
        #expect(sim.yarn != nil)
        var ran = false
        sim.run(3, cursor: .farAway) { sim in
            if sim.isRunning { ran = true }
        }
        #expect(ran)
        #expect(!sim.bats.isEmpty)
    }

    @Test func aBatNeverSendsTheBallHigherThanOneCatHeight() {
        for seed: UInt64 in 1...8 {
            let sim = game(seed: seed)
            var highest: CGFloat = 0
            sim.run(20, cursor: .farAway) { sim in highest = max(highest, sim.yarn?.height ?? 0) }
            #expect(highest <= ceiling)
            #expect(highest > ceiling / 4, "Bats send the ball up in an arc")
        }
    }

    @Test func theCatOnlyJumpsForALowBall() {
        for seed: UInt64 in 1...8 {
            let sim = game(seed: seed)
            sim.run(20, cursor: .farAway)
            for bat in sim.bats {
                #expect(bat.height <= (bat.lift > 0 ? play.jumpReach + 20 : play.pawReach + 12))
            }
        }
    }

    @Test func theCatWaitsUnderAHighBallThenHopsAndSwatsAsItComesDown() {
        let sim = game()
        sim.run(1.5, cursor: .farAway)
        // Hold the ball still at the ceiling beside the cat, then let go so it drops.
        let besideCat = (x: sim.x - 44, height: ceiling)
        sim.flick(through: Array(repeating: besideCat, count: 10))
        let batsBefore = sim.bats.count
        var waitedLookingUp = false
        sim.run(1, cursor: .farAway) { sim in
            if (sim.yarn?.height ?? 0) > play.jumpReach, sim.eyes == .open(x: -1, y: -1) { waitedLookingUp = true }
        }
        #expect(waitedLookingUp)
        let hop = sim.bats.dropFirst(batsBefore).first
        #expect(hop.map { $0.lift > 0 } == true)
    }

    @Test func afterAFewBatsTheCatGetsBoredAndWalksHome() {
        for seed: UInt64 in 1...4 {
            let sim = game(seed: seed)
            // How many bats there had been each time the cat was at home.
            var batsWhenHome: Set<Int> = []
            sim.run(45, cursor: .farAway) { sim in
                // Within one tick of walking: the next walk can start in the tick this one ends.
                if abs(sim.x - 900) < 3 { batsWhenHome.insert(sim.bats.count) }
            }
            #expect(play.batsBeforeBored.contains(sim.bats.count))
            #expect(batsWhenHome.contains(sim.bats.count), "Back home after the last bat")
            #expect(sim.yarn != nil, "The ball stays where it stopped")
        }
    }

    @Test func throwingTheBallAgainStartsANewGame() {
        let sim = game()
        sim.run(45, cursor: .farAway)
        let bored = sim.bats.count
        sim.run(5, cursor: .farAway)
        #expect(sim.bats.count == bored, "A bored cat leaves the ball alone")

        let ball = sim.yarn?.x ?? 0
        sim.flick(through: [(ball, 0), (ball + 10, 0), (ball + 20, 0)])
        sim.run(10, cursor: .farAway)
        #expect(sim.bats.count > bored)
    }

    @Test func aFlickIsCappedAtOneCatHeight() {
        let sim = game()
        sim.run(1, cursor: .farAway)
        let x = sim.yarn?.x ?? 0
        sim.flick(through: [(x, 0), (x, 60), (x, 500)])
        #expect(sim.yarn?.height == ceiling, "A held ball stays below the ceiling")
        var highest: CGFloat = 0
        sim.run(2, cursor: .farAway) { sim in highest = max(highest, sim.yarn?.height ?? 0) }
        #expect(highest <= ceiling)
    }

    @Test func theBallBouncesOffTheSidesOfTheScreenAndSlowsToAStop() {
        let tuning = YarnTuning()
        var yarn = Yarn(
            x: 100, height: 50, velocity: CGVector(dx: -1000, dy: 300), game: 1, appearedAt: .now, touchedAt: .now)
        var bouncedOffWall = false
        for _ in 0..<300 {
            yarn.move(by: 1.0 / 30, walls: 0...1000, tuning: tuning)
            #expect((tuning.radius...(1000 - tuning.radius)).contains(yarn.x))
            if yarn.velocity.dx > 0 { bouncedOffWall = true }
        }
        #expect(bouncedOffWall)
        #expect(yarn.isResting)
    }

    @Test func aBallLeftAloneFadesAwayAfterACoupleOfMinutes() {
        let sim = game()
        sim.run(45, cursor: .farAway)
        #expect(sim.yarn != nil)
        sim.run(90, cursor: .farAway)
        #expect(sim.yarn == nil)
    }

    @Test func aBallTurnsUpNowAndThenWhileTheCatIsAwake() {
        let sim = PetSim(x: 900)
        var turnedUp = false
        sim.run(31 * 60, cursor: .farAway) { sim in
            if sim.yarn != nil { turnedUp = true }
        }
        #expect(turnedUp)
        #expect(!sim.bats.isEmpty)
    }

    @Test func noBallTurnsUpWhileTheCatSleeps() {
        let sim = PetSim(x: 900)
        var turnedUp = false
        sim.run(31 * 60, cursor: .farAwayStill) { sim in
            if sim.yarn != nil { turnedUp = true }
        }
        #expect(sim.isAsleep)
        #expect(!turnedUp)
    }
}
