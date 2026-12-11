import CoreGraphics
import Foundation

@testable import Kitty

/// Runs two cats on one Dock in fake time at 30 ticks a second, as the household does. The cursor stays far off
/// and keeps moving, so neither cat sleeps.
final class PairSim {
    private(set) var now: Date
    private(set) var xs: [CGFloat]
    let brains: [Brain]
    let playtime: Playtime
    private var tickCount = 0

    /// No games unless `playtime` says otherwise.
    init(
        xs: [CGFloat], seed: UInt64 = 1,
        playtime tuning: Playtime.Tuning = Playtime.Tuning(timeBetween: 3600...3600)
    ) {
        self.xs = xs
        now = Date(timeIntervalSinceReferenceDate: 799_977_600 + 12 * 3600)
        var cat = CatTuning()
        cat.calendar.timeZone = TimeZone(identifier: "UTC")!
        cat.timeBetweenNaps = [:]
        brains = xs.indices.map { index in
            Cat(tuning: cat).makeBrain(
                now: Date(timeIntervalSinceReferenceDate: 799_977_600 + 12 * 3600),
                random: Randomness(SeededRandom(state: seed &+ UInt64(index) * 77)))
        }
        playtime = Playtime(tuning: tuning, random: Randomness(SeededRandom(state: seed &+ 500)))
    }

    /// Runs until the first game is over, or for `seconds` at most.
    func runFirstGame(within seconds: Double, each: (PairSim) -> Void = { _ in }) {
        var hasPlayed = false
        run(seconds) { sim in
            guard !sim.isOver else { return }
            let playing = sim.brains.contains(where: \.isPlayingTogether)
            if hasPlayed && !playing { sim.isOver = true }
            hasPlayed = hasPlayed || playing
            if !sim.isOver { each(sim) }
        }
    }

    /// Set to stop `run` early.
    private var isOver = false

    func run(_ seconds: Double, each: (PairSim) -> Void = { _ in }) {
        isOver = false
        for _ in 0..<Int((seconds / PetSim.tick).rounded()) where !isOver {
            now += PetSim.tick
            tickCount += 1
            let cursor = CGPoint(x: 900 + CGFloat(tickCount % 2) * 3, y: 900)
            let neighbours = Household.neighbours(
                of: xs.indices.map {
                    Neighbour(
                        x: xs[$0], isOnLeft: false, isIdle: brains[$0].isIdle,
                        isPlayingTogether: brains[$0].isPlayingTogether)
                })
            let games = playtime.update(
                now: now,
                players: xs.indices.map {
                    Playtime.Player(x: xs[$0], isIdle: brains[$0].isIdle, onScreenX: PetSim.screen)
                })
            for index in brains.indices {
                let step = brains[index].update(
                    World(
                        now: now, cursor: cursor, position: CGPoint(x: xs[index], y: 200), onScreenX: PetSim.screen,
                        neighbours: neighbours[index], game: games?[index]))
                xs[index] += step.dx
            }
            each(self)
        }
    }

    var distance: CGFloat { abs(xs[0] - xs[1]) }
    func pose(_ index: Int) -> Pose { brains[index].pose }
}
