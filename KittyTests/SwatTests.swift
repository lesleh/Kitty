import CoreGraphics
import Foundation
import Testing

@testable import Kitty

@MainActor
struct SwatTests {
    private struct Watched {
        var starts: [(isLeft: Bool, at: Double)] = []
        var frames: [Int] = []
        var everHunting = false
        var swatTicks = 0
    }

    private func watch(_ cursor: Cursor, seconds: Double = 5, petAt: Double? = nil) -> Watched {
        let sim = PetSim()
        var watched = Watched()
        var time = 0.0
        var wasSwatting = false
        var petted = false
        sim.run(seconds, cursor: cursor) { sim in
            time += PetSim.tick
            if let petAt, !petted, time >= petAt {
                sim.pet()
                petted = true
            }
            if sim.eyes == .hunting { watched.everHunting = true }
            if let swat = sim.swat {
                watched.swatTicks += 1
                if !wasSwatting { watched.starts.append((swat.isLeft, time)) }
                if watched.frames.last != swat.frame { watched.frames.append(swat.frame) }
            } else if wasSwatting {
                watched.frames.append(-1)
            }
            wasSwatting = sim.swat != nil
        }
        return watched
    }

    @Test func swatsAMovingCursorOnTheLeftWithTheLeftPaw() {
        let watched = watch(.moving(CGVector(dx: -60, dy: 0)))
        #expect(watched.starts.count == 4)
        #expect(watched.starts.allSatisfy { $0.isLeft })
        #expect(Array(watched.frames.prefix(6)) == [0, 1, 2, 3, 4, -1])
        #expect(watched.everHunting)
    }

    @Test func swatsAMovingCursorOnTheRightWithTheRightPaw() {
        let watched = watch(.moving(CGVector(dx: 60, dy: 0)))
        #expect(watched.starts.count == 4)
        #expect(watched.starts.allSatisfy { !$0.isLeft })
    }

    @Test func eachSwatLastsAboutHalfASecondThenRests() {
        let watched = watch(.moving(CGVector(dx: -60, dy: 0)))
        // 0.56 seconds of swat, then 0.8 seconds of rest: a new swat every 1.4 seconds.
        let gaps = zip(watched.starts.dropFirst(), watched.starts).map { $0.at - $1.at }
        #expect(gaps.allSatisfy { abs($0 - 1.4) < 0.05 })
        let perSwat = Double(watched.swatTicks) * PetSim.tick / Double(watched.starts.count)
        #expect(abs(perSwat - 0.56) < 0.05)
    }

    @Test func lungesAtTheCursorThenComesBack() {
        let sim = PetSim()
        let home = sim.x
        var xs: [CGFloat] = []
        sim.run(0.7, cursor: .moving(CGVector(dx: -60, dy: 0))) { sim in
            if sim.swat != nil { xs.append(sim.x - home) }
        }
        #expect(xs.max() == 4)
        #expect(xs.min() == -8)
        #expect(sim.x == home)
    }

    @Test func aStillCursorGetsOneSwatWhenItArrivesThenNone() {
        let watched = watch(.still(CGVector(dx: -60, dy: 0)))
        #expect(watched.starts.count == 1)
    }

    @Test func leavesACursorOverItsFaceAlone() {
        let watched = watch(.moving(CGVector(dx: 10, dy: 0)))
        #expect(watched.starts.isEmpty)
    }

    @Test func watchesACursorOutOfReachWithoutSwatting() {
        let watched = watch(.moving(CGVector(dx: -100, dy: 0)))
        #expect(watched.starts.isEmpty)
        #expect(watched.everHunting)
    }

    @Test func ignoresAFarCursorAndDoesNotHunt() {
        let watched = watch(.moving(CGVector(dx: 200, dy: 0)))
        #expect(watched.starts.isEmpty)
        #expect(!watched.everHunting)
    }

    @Test func ignoresACursorAboveItsEars() {
        let watched = watch(.moving(CGVector(dx: -60, dy: 90)))
        #expect(watched.starts.isEmpty)
    }

    @Test func pettingStopsASwat() {
        let sim = PetSim()
        sim.run(0.1, cursor: .moving(CGVector(dx: -60, dy: 0)))
        #expect(sim.swat != nil)
        sim.pet()
        sim.run(PetSim.tick, cursor: .moving(CGVector(dx: -60, dy: 0)))
        #expect(sim.swat == nil)
        #expect(sim.eyes == .happy)
    }
}
