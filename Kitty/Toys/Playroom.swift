import CoreGraphics
import Foundation
import Observation

/// Looks after the ball of yarn: brings it out, moves it, passes on the pet's bats and the cursor's throws,
/// and takes it away once it has been left alone.
@Observable
final class Playroom {
    /// The ball, while there is one out. The view reads only this.
    private(set) var yarn: Yarn?

    @ObservationIgnored let tuning: YarnTuning
    @ObservationIgnored private let random: Randomness
    @ObservationIgnored private var games = 0
    @ObservationIgnored private var lastUpdateAt: Date?
    @ObservationIgnored private var nextVisitAt: Date?
    /// Where the cursor has dragged the ball lately, to work out how hard it was thrown.
    @ObservationIgnored private var drags: [(at: Date, x: CGFloat, height: CGFloat)] = []

    init(tuning: YarnTuning = YarnTuning(), random: Randomness = Randomness()) {
        self.tuning = tuning
        self.random = random
    }

    /// Tosses a new ball in beside the pet, on whichever side has more room. Any ball already out goes.
    func give(near petX: CGFloat, room: Room, now: Date) {
        let towardsRight = room.walls.upperBound - petX > petX - room.walls.lowerBound
        let side: CGFloat = towardsRight ? 1 : -1
        bringOut(
            Yarn(
                x: petX + side * 90, height: tuning.ceiling * 0.8, velocity: CGVector(dx: side * 50, dy: 0),
                game: games + 1, appearedAt: now, touchedAt: now),
            room: room)
    }

    /// Call on every tick. `bat` is how the pet hit the ball this tick, if it did.
    func update(now: Date, petX: CGFloat, petIsAwake: Bool, bat: CGVector?, room: Room) {
        let elapsed = min(lastUpdateAt.map { now.timeIntervalSince($0) } ?? 0, 0.1)
        lastUpdateAt = now
        if nextVisitAt == nil { scheduleVisit(now) }

        guard var ball = yarn else {
            if petIsAwake, now >= nextVisitAt ?? .distantFuture { visit(petX: petX, room: room, now: now) }
            return
        }
        if let bat, !ball.isHeld {
            ball.velocity = Yarn.batted(bat, from: ball.height, tuning: tuning)
            ball.touchedAt = now
        }
        ball.move(by: elapsed, in: room, tuning: tuning)
        if ball.isGone(at: now, tuning: tuning) {
            yarn = nil
            scheduleVisit(now)
        } else if ball != yarn {
            yarn = ball
        }
    }

    /// The cursor picks the ball up. This counts as a new game, so even a bored pet comes back to play.
    func grab(now: Date) {
        guard var ball = yarn else { return }
        ball.isHeld = true
        ball.velocity = .zero
        ball.touchedAt = now
        games += 1
        ball.game = games
        yarn = ball
        drags = [(now, ball.x, ball.height)]
    }

    /// The cursor drags the ball to `x`, with its bottom `height` above the ground. It stays on screen.
    func drag(toX x: CGFloat, height: CGFloat, room: Room, now: Date) {
        guard var ball = yarn, ball.isHeld else { return }
        let lowest = room.walls.lowerBound + tuning.radius
        let newX = x.clamped(to: lowest...max(lowest, room.walls.upperBound - tuning.radius))
        ball.rolled += newX - ball.x
        ball.x = newX
        ball.height = height.clamped(to: 0...max(0, room.roof))
        ball.touchedAt = now
        yarn = ball
        drags.append((now, ball.x, ball.height))
        drags.removeAll { now.timeIntervalSince($0.at) > tuning.throwSample }
    }

    /// The cursor lets go, throwing the ball as fast as the cursor moved it just before. A ball held still is
    /// dropped.
    func release(now: Date) {
        guard var ball = yarn, ball.isHeld else { return }
        ball.isHeld = false
        // The ball is where the cursor left it, so a cursor that stopped before letting go throws nothing.
        drags.append((now, ball.x, ball.height))
        drags.removeAll { now.timeIntervalSince($0.at) > tuning.throwSample }
        if let first = drags.first, let last = drags.last, last.at > first.at {
            let time = CGFloat(last.at.timeIntervalSince(first.at))
            let speed = CGVector(dx: (last.x - first.x) / time, dy: (last.height - first.height) / time)
            ball.velocity = Yarn.thrown(speed, tuning: tuning)
        }
        ball.touchedAt = now
        yarn = ball
        drags = []
    }

    /// A ball turns up on its own, rolling in towards the pet from the side with more room.
    private func visit(petX: CGFloat, room: Room, now: Date) {
        let fromRight = room.walls.upperBound - petX > petX - room.walls.lowerBound
        let side: CGFloat = fromRight ? 1 : -1
        let lowest = room.walls.lowerBound + tuning.radius
        let start = (petX + side * tuning.visitFrom).clamped(
            to: lowest...max(lowest, room.walls.upperBound - tuning.radius))
        // Fast enough that rolling friction stops it just short of the pet.
        let distance = max(0, abs(start - petX) - tuning.visitStopsShort)
        let speed = (2 * tuning.rollingFriction * distance).squareRoot()
        bringOut(
            Yarn(
                x: start, velocity: CGVector(dx: -side * speed, dy: 0), game: games + 1, appearedAt: now, touchedAt: now
            ),
            room: room)
    }

    private func bringOut(_ ball: Yarn, room: Room) {
        games = ball.game
        var ball = ball
        ball.move(by: 0, in: room, tuning: tuning)
        yarn = ball
        drags = []
    }

    private func scheduleVisit(_ now: Date) {
        nextVisitAt = now + random.interval(tuning.timeBetweenVisits)
    }
}
