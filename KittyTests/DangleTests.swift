import CoreGraphics
import Testing

@testable import Kitty

@MainActor
struct DangleTests {
    @Test func pickingUpTheCatHangsItByTheScruffLookingFedUp() {
        let sim = PetSim()
        sim.run(1, cursor: .farAway)
        sim.pickUp()
        sim.carry(over: 4)
        #expect(sim.dangle?.lean == 0 && sim.dangle?.swing == 0)
        #expect(sim.eyes == .fedUp)
    }

    @Test func itsLegsSwingAsItLeavesTheGround() {
        let sim = PetSim()
        sim.pickUp()
        var swings: Set<Int> = []
        sim.carry(over: 1) { swings.insert($0.dangle?.swing ?? 0) }
        #expect(swings.contains { $0 > 0 } && swings.contains { $0 < 0 })
    }

    @Test func carryingItRightSwingsItsBodyBackThenForward() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(over: 4)
        var leans: [Int] = []
        sim.carry(by: CGVector(dx: 300, dy: 0), over: 0.3) { leans.append($0.dangle?.lean ?? 0) }
        #expect(leans.min()! < 0)
        leans = []
        sim.carry(over: 1) { leans.append($0.dangle?.lean ?? 0) }
        #expect(leans.max()! > 0)
    }

    @Test func itsLegsAndTailKeepSwingingAfterItsBodySettles() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(over: 4)
        sim.carry(by: CGVector(dx: -300, dy: 0), over: 0.3)
        var settled: Double?
        var time = 0.0
        var lastSwing: Double?
        sim.carry(over: 6) { sim in
            time += PetSim.tick
            if sim.dangle?.lean != 0 { settled = nil } else if settled == nil { settled = time }
            if sim.dangle?.swing != 0 { lastSwing = time }
        }
        #expect(settled != nil && lastSwing != nil)
        #expect(lastSwing! > settled! + 0.5)
        #expect(sim.dangle?.lean == 0 && sim.dangle?.swing == 0)
    }

    @Test func itLooksFedUpHoweverHardItIsSwung() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(over: 4)
        var eyes: [SeenEyes?] = []
        sim.carry(by: CGVector(dx: 500, dy: 0), over: 0.2) { eyes.append($0.eyes) }
        sim.carry(by: CGVector(dx: -500, dy: 0), over: 0.2) { eyes.append($0.eyes) }
        sim.carry(over: 2) { eyes.append($0.eyes) }
        #expect(eyes.allSatisfy { $0 == .fedUp })
    }

    @Test func carryingItAtASteadySpeedLetsItHangStraight() {
        var dangle = Dangle(hand: .zero)
        for tick in 1...300 {
            dangle.update(hand: CGPoint(x: CGFloat(tick) * 10, y: 0), elapsed: PetSim.tick)
        }
        #expect(abs(dangle.bodyAngle) < 0.02 && abs(dangle.limbAngle) < 0.05)
    }

    @Test func liftingItStraightUpDoesNotSwingIt() {
        var dangle = Dangle(hand: .zero, tuning: Dangle.Tuning(pickUpKick: 0))
        for tick in 1...60 {
            dangle.update(hand: CGPoint(x: 0, y: CGFloat(tick * tick)), elapsed: PetSim.tick)
        }
        #expect(dangle.bodyAngle == 0 && dangle.limbAngle == 0)
    }

    @Test func puttingItDownSitsItThere() {
        let sim = PetSim()
        sim.pickUp()
        sim.carry(by: CGVector(dx: -400, dy: 0), over: 1)
        sim.putDown()
        #expect(sim.dangle == nil)
        #expect(sim.pose.animation == .sit)
        #expect(sim.brain.homeX == sim.x)
    }

    @Test func everyCoatHasEveryDanglingFrame() {
        let looks = Cat.dangling
        for pet in Pet.allCases {
            #expect(
                pet.art.frames(looks.animation).count == (2 * looks.leans + 1) * (2 * looks.swings + 1), "\(pet)")
            #expect(pet.art.holdAt != nil, "\(pet)")
        }
    }
}
