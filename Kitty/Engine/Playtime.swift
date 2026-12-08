import CoreGraphics
import Foundation

/// Two spots side by side, `apart` from each other.
enum SideBySide {
    /// Spots either side of `mid`, moved together to fit in `range`. Nil when the range is too narrow for both.
    static func spots(around mid: CGFloat, apart: CGFloat, within range: ClosedRange<CGFloat>)
        -> (left: CGFloat, right: CGFloat)?
    {
        guard range.upperBound - range.lowerBound >= apart else { return nil }
        let left = (mid - apart / 2).clamped(to: range.lowerBound...(range.upperBound - apart))
        return (left, left + apart)
    }
}

/// Now and then, starts a game for two pets that are both awake and sitting about: they meet and slap paws,
/// taking turns, or one runs back and forth while the other chases it.
final class Playtime {
    struct Tuning {
        /// Time from one game to the next.
        var timeBetween: ClosedRange<TimeInterval> = 60...180
        /// The chance a game is slapping paws rather than a chase.
        var slapChance: Double = 0.5
        /// How far apart the pets' centres are while they slap paws: close enough for a swat to reach.
        var apart: CGFloat = 104
        /// Pets further apart than this chase rather than walk all the way over to slap paws.
        var meetWithin: CGFloat = 400
        /// The pets' walking speed, in points a second, for working out when both have arrived.
        var walkSpeed: CGFloat = 40
        /// A pause after arriving, facing each other, before the first slap.
        var settleFor: TimeInterval = 0.6
        /// Time from one slap to the next, the pets taking turns.
        var slapEvery: TimeInterval = 0.55
        var slaps: ClosedRange<Int> = 4...8
        /// How long one swat takes.
        var swatFor: TimeInterval = 0.56
        /// How far either side of the pets' midpoint the runner turns.
        var chaseRadius: CGFloat = 260
        /// How many times the runner sets off, turning between each.
        var laps: ClosedRange<Int> = 2...4
    }

    /// One pet, as the game sees it.
    struct Player {
        var x: CGFloat
        var isIdle: Bool
        /// Where the pet's centre can be with the whole pet over the Dock.
        var onScreenX: ClosedRange<CGFloat>
    }

    let tuning: Tuning
    private let random: Randomness
    private var nextGameAt: Date?

    init(tuning: Tuning = Tuning(), random: Randomness = Randomness()) {
        self.tuning = tuning
        self.random = random
    }

    /// Call on every tick. Returns each player's part, in order, on the tick a game starts, and nil otherwise.
    /// Only the first two players play.
    func update(now: Date, players: [Player]) -> [Game]? {
        guard let nextGameAt else {
            schedule(now)
            return nil
        }
        guard now >= nextGameAt, players.count >= 2, players[0].isIdle, players[1].isIdle else { return nil }
        schedule(now)
        let (a, b) = (players[0], players[1])
        let slap = abs(a.x - b.x) <= tuning.meetWithin && random.interval(0...1) < tuning.slapChance
        let games = slap ? slapPaws(a, b, now: now) : chase(a, b)
        return games.map { $0 + Array(repeating: .chase, count: players.count - 2) }
    }

    private func schedule(_ now: Date) {
        nextGameAt = now + random.interval(tuning.timeBetween)
    }

    /// The pets meet in the middle, then take turns to swat, the pet on the left first.
    func slapPaws(_ a: Player, _ b: Player, now: Date) -> [Game]? {
        guard
            let spots = SideBySide.spots(
                around: (a.x + b.x) / 2, apart: tuning.apart, within: a.onScreenX.clamped(to: b.onScreenX))
        else { return nil }
        let aIsLeft = a.x <= b.x
        let aStands = aIsLeft ? spots.left : spots.right
        let bStands = aIsLeft ? spots.right : spots.left
        let walk = max(abs(a.x - aStands), abs(b.x - bStands)) / tuning.walkSpeed
        let first = now + TimeInterval(walk) + tuning.settleFor
        let times = (0..<random.count(in: tuning.slaps)).map { first + Double($0) * tuning.slapEvery }
        let endsAt = (times.last ?? first) + tuning.swatFor + tuning.settleFor
        // Even slaps are the left pet's, odd ones the right pet's.
        let leftSlaps = times.enumerated().filter { $0.offset % 2 == 0 }.map(\.element)
        let rightSlaps = times.enumerated().filter { $0.offset % 2 == 1 }.map(\.element)
        return [
            .slapPaws(
                standAt: aStands, partnerIsRight: aIsLeft, slapsAt: aIsLeft ? leftSlaps : rightSlaps, endsAt: endsAt),
            .slapPaws(
                standAt: bStands, partnerIsRight: !aIsLeft, slapsAt: aIsLeft ? rightSlaps : leftSlaps, endsAt: endsAt),
        ]
    }

    /// One pet, chosen at random, runs away from the other, turning at each end of a stretch around them both.
    func chase(_ a: Player, _ b: Player) -> [Game]? {
        let range = a.onScreenX.clamped(to: b.onScreenX)
        let mid = (a.x + b.x) / 2
        let ends = max(range.lowerBound, mid - tuning.chaseRadius)...min(range.upperBound, mid + tuning.chaseRadius)
        guard ends.upperBound - ends.lowerBound >= 2 * tuning.apart else { return nil }
        let aRuns = random.count(in: 0...1) == 0
        let (runner, chaser) = aRuns ? (a, b) : (b, a)
        // First away from the chaser, then back and forth.
        let firstRight = runner.x >= chaser.x
        let spots = (0..<random.count(in: tuning.laps)).map { lap in
            (lap % 2 == 0) == firstRight ? ends.upperBound : ends.lowerBound
        }
        return aRuns ? [.runAway(to: spots), .chase] : [.chase, .runAway(to: spots)]
    }
}
