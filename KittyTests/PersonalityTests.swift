import CoreGraphics
import Testing

@testable import Kitty

/// The small things that give the cat character.
@MainActor
struct PersonalityTests {
    @Test func getsTheZoomiesNowAndThen() {
        let sim = PetSim()
        var runs = 0
        var wasRunning = false
        var fastest: CGFloat = 0
        var previousX = sim.x
        sim.run(900, cursor: .farAway) { sim in
            if sim.isRunning {
                if !wasRunning { runs += 1 }
                fastest = max(fastest, abs(sim.x - previousX) / PetSim.tick)
                #expect(sim.allowedX.contains(sim.x))
            }
            wasRunning = sim.isRunning
            previousX = sim.x
        }
        #expect(runs >= 3)
        #expect(fastest > 150)
    }

    @Test func blepsNowAndThenButOnlyWhileSittingStill() {
        let sim = PetSim()
        var bleps = 0
        var wasBlepping = false
        sim.run(600, cursor: .farAway) { sim in
            let blepping = sim.pose.mouth == Cat.Mouth.tongue
            if blepping {
                #expect(sim.pose.animation == .sit)
                if !wasBlepping { bleps += 1 }
            }
            wasBlepping = blepping
        }
        #expect(bleps >= 3)
    }

    /// The ear-flick frame has the tail at rest, so a twitch never shows the tail mid-swish.
    @Test func twitchesAnEarWithADoubleFlick() {
        let sim = PetSim()
        var sequence = ""
        sim.run(120, cursor: .farAway) { sim in
            if let tail = sim.tailFrame, sequence.last.map(String.init) != String(tail) {
                sequence += String(tail)
            }
        }
        #expect(sequence.contains("0303"))
    }

    @Test func purrsAfterThreePatsInARow() {
        let sim = PetSim()
        sim.run(1, cursor: .farAway)
        for _ in 0..<3 {
            sim.pet()
            sim.run(0.3, cursor: .farAway)
        }
        var shivers = Set<Int>()
        sim.run(2.5, cursor: .farAway) { sim in
            #expect(sim.pose.effects == [Cat.Effect.purr])
            #expect(sim.eyes == .happy && sim.pose.mouth == nil)
            shivers.insert(sim.pose.offsetX)
        }
        #expect(shivers == [0, 1])
        sim.run(0.4, cursor: .farAway)
        #expect(!sim.pose.effects.contains(Cat.Effect.purr))
        #expect(sim.pose.offsetX == 0)
    }

    @Test func oneOrTwoPatsStillGetTheHeart() {
        let sim = PetSim()
        sim.pet()
        sim.run(0.3, cursor: .farAway)
        sim.pet()
        sim.run(0.3, cursor: .farAway)
        #expect(sim.showsHeart)
    }

    private func zoomiesIn15Minutes(hour: Int) -> Int {
        let sim = PetSim(hour: hour)
        var runs = 0
        var wasRunning = false
        sim.run(900, cursor: .farAway) { sim in
            if sim.isRunning && !wasRunning { runs += 1 }
            wasRunning = sim.isRunning
        }
        return runs
    }

    @Test func napsSoonerAtNight() {
        let sim = PetSim(hour: 2)
        sim.run(7.9, cursor: .farAwayStill)
        #expect(!sim.isAsleep)
        sim.run(0.3, cursor: .farAwayStill)
        #expect(sim.isAsleep)
    }

    @Test func noZoomiesAtNightAndMoreInTheEvening() {
        #expect(zoomiesIn15Minutes(hour: 2) == 0)
        #expect(zoomiesIn15Minutes(hour: 19) > zoomiesIn15Minutes(hour: 12))
    }

    @Test func groomsItselfNowAndThen() {
        let sim = PetSim()
        var washes = 0
        var frames = Set<Int>()
        var wasGrooming = false
        sim.run(300, cursor: .farAway) { sim in
            let grooming = sim.pose.animation == Cat.Animation.groom
            if grooming {
                frames.insert(sim.pose.frame)
                #expect(sim.pose.eyes == nil)
                if !wasGrooming { washes += 1 }
            }
            wasGrooming = grooming
        }
        #expect(washes >= 3)
        #expect(frames == [0, 1, 2, 3])
    }

    @Test func aPatInterruptsAWash() {
        let sim = PetSim()
        var guardTicks = 0
        while sim.pose.animation != Cat.Animation.groom && guardTicks < 9000 {
            sim.run(PetSim.tick, cursor: .farAway)
            guardTicks += 1
        }
        #expect(sim.pose.animation == Cat.Animation.groom)
        sim.pet()
        #expect(sim.eyes == .happy)
    }

    @Test func yawnsAndStretchesOnWaking() {
        let sim = PetSim()
        sim.run(21, cursor: .farAwayStill)
        #expect(sim.isAsleep)
        // Getting up takes 0.3 seconds, over the start of the yawn.
        sim.run(0.5, cursor: .farAway)
        #expect(sim.pose.mouth == Cat.Mouth.yawn && sim.eyes == .closed)
        sim.run(1, cursor: .farAway)
        #expect(sim.pose.animation == Cat.Animation.stretch)
        sim.run(1.6, cursor: .farAway)
        #expect(sim.pose.animation == .sit)
    }

    @Test func aPatWakesItWithoutAYawn() {
        let sim = PetSim()
        sim.run(21, cursor: .farAwayStill)
        sim.pet()
        #expect(sim.eyes == .happy)
        sim.run(1.6, cursor: .farAwayStill)
        #expect(sim.pose.mouth != Cat.Mouth.yawn)
    }

    @Test func kneadsWhenTheCursorRestsOnItsFace() {
        let sim = PetSim()
        sim.run(1.2, cursor: .still(CGVector(dx: 0, dy: 10)))
        #expect(sim.pose.animation != Cat.Animation.knead)
        var frames = Set<Int>()
        sim.run(2, cursor: .still(CGVector(dx: 0, dy: 10))) { sim in
            if sim.pose.animation == Cat.Animation.knead { frames.insert(sim.pose.frame) }
        }
        #expect(frames == [0, 1])
        #expect(sim.eyes == .happy && sim.pose.effects == [Cat.Effect.purr])
        sim.run(PetSim.tick * 2, cursor: .moving(CGVector(dx: 0, dy: 10)))
        #expect(sim.pose.animation != Cat.Animation.knead)
    }

    @Test(arguments: [200.0, -200.0])
    func pouncesOnACursorParkedNearby(side: Double) {
        let sim = PetSim(x: 800)
        let cursorX = sim.x + CGFloat(side)
        var windUp: [Int] = []
        var landed = false
        var highest = 0
        var flipped: Bool?
        sim.run(4, cursor: .still(CGVector(dx: side, dy: 0))) { sim in
            if sim.pose.animation == Cat.Animation.pounce {
                if windUp.last != sim.pose.frame { windUp.append(sim.pose.frame) }
                #expect(sim.pose.isFlipped == (side < 0))
                #expect(sim.x == 800)
            }
            if sim.isCrouching {
                #expect(flipped != nil, "Crouches only after the leap")
                landed = true
            }
            if sim.pose.animation == Cat.Animation.leap {
                highest = max(highest, sim.pose.lift)
                flipped = sim.pose.isFlipped
            }
        }
        // Kneels, ears back, ears further back, then two wiggles.
        #expect(windUp == [0, 1, 2, 3, 4, 5, 6, 3, 4, 5, 6])
        #expect(landed)
        #expect(highest == 6)
        #expect(flipped == (side < 0))
        // Landed just short of the cursor, and sitting again.
        #expect(abs(abs(sim.x - cursorX) - 30) < 1)
        #expect(sim.pose.animation != Cat.Animation.leap)
    }

    @Test func leavesAFarOffCursorAlone() {
        let sim = PetSim(x: 800)
        sim.run(3, cursor: .still(CGVector(dx: 400, dy: 0))) { sim in
            #expect(sim.pose.animation != Cat.Animation.pounce && sim.pose.animation != Cat.Animation.leap)
        }
        #expect(sim.x == 800)
    }
}
