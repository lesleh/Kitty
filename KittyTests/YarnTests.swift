import CoreGraphics
import Foundation
import Testing

@testable import Kitty

@MainActor
struct YarnTests {
    private let ceiling = YarnTuning().ceiling
    private let play = CatTuning().yarn
    private let start = Date(timeIntervalSinceReferenceDate: 0)
    /// Long enough for the cat to get bored of a ball and walk home from anywhere it chased it.
    private let boredAndHome: Double = 75
    /// A screen wide enough that no throw here reaches its sides.
    private let wideRoom = Room(walls: 0...100_000, roof: 800)

    /// A cat at x 900 that has just been given a ball of yarn.
    private func game(seed: UInt64 = 1) -> PetSim {
        let sim = PetSim(x: 900, seed: seed)
        sim.run(1, cursor: .farAway)
        sim.giveYarn()
        return sim
    }

    /// Throws a ball, with no cat, by dragging it `step` points a tick from 500 across and 100 up, and reports how
    /// high it went and where it came to rest.
    private func throwBall(by step: CGVector) -> (highest: CGFloat, restedAt: CGFloat) {
        let room = Playroom()
        var now = start
        room.give(near: 500, room: wideRoom, now: now)
        room.grab(now: now)
        for tick in 0...4 {
            now += PetSim.tick
            room.drag(
                toX: 500 + CGFloat(tick) * step.dx, height: 100 + CGFloat(tick) * step.dy, room: wideRoom, now: now)
        }
        room.release(now: now)
        var highest: CGFloat = 0
        for _ in 0..<(30 * 20) {
            now += PetSim.tick
            room.update(now: now, petX: 500, petIsAwake: false, bat: nil, room: wideRoom)
            highest = max(highest, room.yarn?.height ?? 0)
        }
        #expect(room.yarn?.isResting == true)
        return (highest, room.yarn?.x ?? 0)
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
        sim.hold(atX: sim.x - 44, height: ceiling, for: 1)
        sim.letGo()
        let batsBefore = sim.bats.count
        var waitedLookingUp = false
        sim.run(1, cursor: .farAway) { sim in
            if (sim.yarn?.height ?? 0) > play.jumpReach, sim.eyes == .open(x: -1, y: -1) { waitedLookingUp = true }
        }
        #expect(waitedLookingUp)
        let hop = sim.bats.dropFirst(batsBefore).first
        #expect(hop.map { $0.lift > 0 } == true)
    }

    @Test func afterTwentyToThirtySecondsOfPlayTheCatGetsBoredAndWalksHome() {
        // A swat in progress finishes before the cat walks off.
        let latest = play.boredAfter.upperBound + 1
        for seed: UInt64 in 1...4 {
            let sim = game(seed: seed)
            var played: TimeInterval = 0
            var walkedOffAfter: TimeInterval?
            var batsWhenWalkedOff = 0
            var gotHome = false
            sim.run(boredAndHome, cursor: .farAway) { sim in
                played += PetSim.tick
                if walkedOffAfter == nil, sim.isWalking {
                    walkedOffAfter = played
                    batsWhenWalkedOff = sim.bats.count
                }
                // Home, though it may wander off again later.
                if walkedOffAfter != nil, abs(sim.x - 900) < 3 { gotHome = true }
            }
            let walked = walkedOffAfter ?? 0
            #expect(walked >= play.boredAfter.lowerBound && walked <= latest, "Walked off after \(walked) seconds")
            #expect(sim.bats.count == batsWhenWalkedOff, "No bats on the way home")
            #expect(gotHome)
            #expect(sim.yarn != nil, "The ball stays where it stopped")
        }
    }

    @Test func timeTheBallIsHeldDoesNotCountTowardsBoredom() {
        let sim = game()
        sim.run(1, cursor: .farAway)
        var walkedOff = false
        sim.hold(atX: 600, height: 300, for: 40) { sim in
            if sim.isWalking { walkedOff = true }
        }
        sim.letGo()
        sim.run(play.boredAfter.lowerBound - 1, cursor: .farAway) { sim in
            if sim.isWalking { walkedOff = true }
        }
        #expect(!walkedOff)
    }

    @Test func throwingTheBallAgainStartsANewGame() {
        let sim = game()
        sim.run(boredAndHome, cursor: .farAway)
        let bored = sim.bats.count
        sim.run(5, cursor: .farAway)
        #expect(sim.bats.count == bored, "A bored cat leaves the ball alone")

        let ball = sim.yarn?.x ?? 0
        sim.flick(through: [(ball, 0), (ball + 10, 0), (ball + 20, 0)])
        sim.run(10, cursor: .farAway)
        #expect(sim.bats.count > bored)
    }

    @Test func aBoredCatComesBackToChaseTheBallWhenItIsPickedUp() {
        let sim = game()
        sim.run(boredAndHome, cursor: .farAway)
        let bored = sim.bats.count
        sim.run(5, cursor: .farAway)
        #expect(sim.bats.count == bored, "Bored of this ball")

        sim.hold(atX: 500, height: 0, for: 3)
        #expect(abs(sim.x - 500) <= play.reach + 4, "Ran over to the held ball")
        sim.hold(atX: 1300, height: 40, for: 5)
        #expect(abs(sim.x - 1300) <= play.reach + 4, "Followed it across")
        #expect(sim.bats.count == bored, "Swats at a held ball are not bats")
    }

    @Test func theCatSwatsAtAHeldBallWithoutMovingIt() {
        let sim = game()
        sim.run(boredAndHome, cursor: .farAway)
        var swatted = false
        sim.hold(atX: 700, height: 0, for: 4) { sim in
            if sim.swat != nil { swatted = true }
        }
        #expect(swatted)
        #expect(sim.yarn?.x == 700)
        #expect(sim.yarn?.height == 0)
    }

    @Test func theCatSitsAndWatchesABallHeldTooHigh() {
        let sim = game()
        sim.run(boredAndHome, cursor: .farAway)
        let home = sim.x
        var watched = true
        sim.hold(atX: home - 400, height: 400, for: 3) { sim in
            if sim.x != home || sim.eyes != .open(x: -1, y: -1) { watched = false }
        }
        #expect(watched, "Sat where it was, looking up at the ball")

        sim.hold(atX: home + 400, height: 400, for: 1)
        #expect(sim.eyes == .open(x: 1, y: -1), "Its eyes follow the ball across")

        sim.hold(atX: home + 400, height: 0, for: 3)
        #expect(abs(sim.x - (home + 400)) <= play.reach + 4, "Brought down low, the ball gets chased again")
    }

    @Test func aBallAgainstTheSideOfTheScreenGetsHookedBackOut() {
        for seed: UInt64 in 1...6 {
            let sim = PetSim(x: 300, seed: seed)
            sim.run(1, cursor: .farAway)
            sim.giveYarn()
            // Drop the ball against the left side of the screen, on the far side of the cat from the open screen.
            sim.hold(atX: 30, height: 0, for: 1)
            sim.letGo()
            var furthest: CGFloat = 0
            sim.run(15, cursor: .farAway) { sim in furthest = max(furthest, sim.yarn?.x ?? 0) }
            #expect(furthest > 300, "Seed \(seed): the ball got no further than \(furthest)")
        }
    }

    @Test func theCatSometimesMissesABallInReach() {
        var hits = 0
        var misses = 0
        for seed: UInt64 in 1...8 {
            let sim = game(seed: seed)
            // The bat count when a swat started at a still ball in reach, until that swat ends.
            var swing: Int?
            var lastFrame: Int?
            sim.run(20, cursor: .farAway) { sim in
                let frame = sim.swat?.frame
                // A missed ball is still in reach, so the next swat can start in the tick the last one ends.
                let started = frame == 0 && lastFrame != 0
                if let before = swing, frame == nil || started {
                    if sim.bats.count > before { hits += 1 } else { misses += 1 }
                    swing = nil
                }
                if started, let yarn = sim.yarn, yarn.isResting, abs(yarn.x - sim.x) <= play.reach + 4 {
                    swing = sim.bats.count
                }
                lastFrame = frame
            }
        }
        #expect(misses > 0, "\(hits) hits, \(misses) misses")
        #expect(hits > misses * 3)
    }

    @Test func theCursorCarriesTheBallAnywhereOnScreen() {
        let carried = Playroom()
        carried.give(near: 500, room: wideRoom, now: start)
        carried.grab(now: start)
        carried.drag(toX: 500, height: 600, room: wideRoom, now: start + 0.1)
        #expect(carried.yarn?.height == 600, "Well above one cat height")
        carried.drag(toX: 500, height: 5000, room: wideRoom, now: start + 0.2)
        #expect(carried.yarn?.height == wideRoom.roof, "No higher than the top of the screen")
    }

    @Test func aHarderThrowGoesHigherAndFurther() {
        let gentle = throwBall(by: CGVector(dx: 8, dy: 8))
        let hard = throwBall(by: CGVector(dx: 40, dy: 40))
        #expect(hard.highest > gentle.highest)
        #expect(hard.restedAt > gentle.restedAt)
        #expect(hard.highest > ceiling, "A throw is not held to one cat height")
    }

    @Test func aThrownBallBouncesOffTheTopOfTheScreen() {
        let thrown = throwBall(by: CGVector(dx: 0, dy: 150))
        #expect(thrown.highest == wideRoom.roof)
        #expect(thrown.restedAt == 500, "Straight up comes straight down")
    }

    @Test func aBallLetGoAfterTheCursorStopsJustDrops() {
        let room = Playroom()
        room.give(near: 500, room: wideRoom, now: start)
        room.grab(now: start)
        var now = start
        for step in 1...5 {
            now += PetSim.tick
            room.drag(toX: 500 + CGFloat(step) * 40, height: 200, room: wideRoom, now: now)
        }
        // Held still for a moment, with no drags, before letting go.
        now += 0.3
        room.release(now: now)
        #expect(room.yarn?.velocity == .zero)
    }

    @Test func noThrowIsFasterThanTheFastestThrow() {
        let room = Playroom()
        room.give(near: 500, room: wideRoom, now: start)
        room.grab(now: start)
        room.drag(toX: 500, height: 100, room: wideRoom, now: start + 0.01)
        room.drag(toX: 5000, height: 400, room: wideRoom, now: start + 0.02)
        room.release(now: start + 0.02)
        let velocity = room.yarn?.velocity ?? .zero
        let speed = (velocity.dx * velocity.dx + velocity.dy * velocity.dy).squareRoot()
        #expect(abs(speed - YarnTuning().fastestThrow) < 0.001)
        #expect(velocity.dx > velocity.dy, "Slowed down, but still in the direction it was thrown")
    }

    @Test func theBallBouncesOffTheSidesOfTheScreenAndSlowsToAStop() {
        let tuning = YarnTuning()
        var yarn = Yarn(
            x: 100, height: 50, velocity: CGVector(dx: -1000, dy: 300), game: 1, appearedAt: .now, touchedAt: .now)
        var bouncedOffWall = false
        for _ in 0..<300 {
            yarn.move(by: 1.0 / 30, in: Room(walls: 0...1000, roof: 800), tuning: tuning)
            #expect((tuning.radius...(1000 - tuning.radius)).contains(yarn.x))
            if yarn.velocity.dx > 0 { bouncedOffWall = true }
        }
        #expect(bouncedOffWall)
        #expect(yarn.isResting)
    }

    @Test func aBallLeftAloneFadesAwayAfterACoupleOfMinutes() {
        let sim = game()
        sim.run(boredAndHome, cursor: .farAway)
        #expect(sim.yarn != nil)
        sim.run(125, cursor: .farAway)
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
