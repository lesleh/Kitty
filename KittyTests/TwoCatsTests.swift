import CoreGraphics
import Foundation
import Testing

@testable import Kitty

@MainActor
struct TwoCatsTests {
    private let apart = CatTuning().keepApart

    @Test func twoCatsOnOneSpotShuffleApart() {
        let sim = PairSim(xs: [800, 800])
        sim.run(5)
        #expect(sim.distance >= apart - 1)
        #expect(sim.pose(0).animation == .sit && sim.pose(1).animation == .sit)
    }

    @Test func aCatAtTheEndOfTheDockStillGetsRoom() {
        let sim = PairSim(xs: [PetSim.screen.lowerBound, PetSim.screen.lowerBound + 10])
        sim.run(5)
        #expect(sim.distance >= apart - 1)
        #expect(sim.xs.allSatisfy { PetSim.screen.contains($0) })
    }

    @Test func sittingCatsNeverOverlap() {
        let sim = PairSim(xs: [700, 900], playtime: Playtime.Tuning(timeBetween: 20...40))
        var overlaps = 0
        sim.run(600) { sim in
            if sim.pose(0).animation == .sit, sim.pose(1).animation == .sit, sim.distance < apart - 1 {
                overlaps += 1
            }
        }
        #expect(overlaps == 0)
    }

    @Test func slappingPawsTakesTurnsLeftCatFirst() {
        let sim = PairSim(xs: [600, 1000], playtime: Playtime.Tuning(timeBetween: 1...1, slapChance: 1))
        var slaps: [(cat: Int, animation: AnimationName)] = []
        var wasSwatting = [false, false]
        var distanceWhileSlapping: [CGFloat] = []
        sim.runFirstGame(within: 30) { sim in
            for cat in 0..<2 {
                let animation = sim.pose(cat).animation
                let swatting = animation == Cat.Animation.swatLeft || animation == Cat.Animation.swatRight
                if swatting && !wasSwatting[cat] {
                    slaps.append((cat, animation))
                    distanceWhileSlapping.append(sim.distance)
                }
                wasSwatting[cat] = swatting
            }
        }
        #expect(slaps.count >= 4)
        #expect(slaps.enumerated().allSatisfy { $0.element.cat == $0.offset % 2 })
        #expect(slaps.allSatisfy { $0.animation == ($0.cat == 0 ? Cat.Animation.swatRight : Cat.Animation.swatLeft) })
        // 104 points apart, and the swatting cat leans back 4 for the wind-up.
        #expect(distanceWhileSlapping.allSatisfy { abs($0 - 108) < 1 })
        #expect(!sim.brains[0].isPlayingTogether && !sim.brains[1].isPlayingTogether)
    }

    @Test func oneCatChasesTheOtherThenBothSettle() {
        let sim = PairSim(xs: [700, 900], playtime: Playtime.Tuning(timeBetween: 1...1, slapChance: 0))
        var running = [false, false]
        sim.runFirstGame(within: 30) { sim in
            for cat in 0..<2 where sim.pose(cat).animation == Cat.Animation.run {
                running[cat] = true
            }
        }
        #expect(running == [true, true])
        #expect(!sim.brains[0].isPlayingTogether && !sim.brains[1].isPlayingTogether)
    }

    @Test func noGameWhileOneCatIsBusy() {
        let playtime = Playtime(tuning: Playtime.Tuning(timeBetween: 0...0))
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let players = [
            Playtime.Player(x: 500, isIdle: true, onScreenX: 72...1656),
            Playtime.Player(x: 700, isIdle: false, onScreenX: 72...1656),
        ]
        _ = playtime.update(now: start, players: players)
        #expect(playtime.update(now: start + 1, players: players) == nil)
    }

    @Test func slapsAlternateAndFitAtTheEndOfTheDock() {
        let playtime = Playtime(tuning: Playtime.Tuning(slaps: 6...6))
        let start = Date(timeIntervalSinceReferenceDate: 0)
        let games = playtime.slapPaws(
            Playtime.Player(x: 1650, isIdle: true, onScreenX: 72...1656),
            Playtime.Player(x: 1600, isIdle: true, onScreenX: 72...1656), now: start)
        guard case .slapPaws(let rightStands, false, let rightSlaps, _) = games?[0],
            case .slapPaws(let leftStands, true, let leftSlaps, _) = games?[1]
        else {
            Issue.record("Expected the first player on the right and the second on the left")
            return
        }
        #expect(rightStands == 1656 && leftStands == 1552)
        #expect(leftSlaps.count == 3 && rightSlaps.count == 3)
        #expect(zip(leftSlaps, rightSlaps).allSatisfy { $0 < $1 })
    }

    @Test func dozesOffApartFromAnotherCat() {
        let times = [UInt64(1), 2].map { seed -> Double in
            let sim = PetSim(seed: seed, lifelikeSleep: true)
            var time = 0.0
            while !sim.isAsleep && time < 60 {
                sim.run(PetSim.tick, cursor: .farAwayStill)
                time += PetSim.tick
            }
            return time
        }
        #expect(times.allSatisfy { (20...40).contains($0) })
        #expect(abs(times[0] - times[1]) > 1)
    }

    @Test func napsNowAndThenWithTheCursorBusyAndWakesByItself() {
        let sim = PetSim(lifelikeSleep: true)
        var naps = 0
        var wakes = 0
        var wasAsleep = false
        sim.run(30 * 60, cursor: .farAway) { sim in
            if sim.isAsleep && !wasAsleep { naps += 1 }
            if !sim.isAsleep && wasAsleep { wakes += 1 }
            wasAsleep = sim.isAsleep
        }
        #expect(naps >= 1)
        #expect(wakes >= 1)
    }
}
