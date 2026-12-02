import CoreGraphics
import Foundation

/// How a ball of yarn moves, and how long it stays out.
struct YarnTuning {
    /// Points a second, every second.
    var gravity: CGFloat = 1600
    /// The highest the bottom of the ball can go: about one cat height, as high as a cat could knock it.
    var ceiling: CGFloat = 112
    /// Half the ball's width, so it bounces off the side of the screen at its edge.
    var radius: CGFloat = 20
    /// The share of its fall speed a ball keeps when it bounces off the ground.
    var bounce: CGFloat = 0.45
    /// Bounces slower than this, in points a second, stop and the ball rolls instead.
    var slowestBounce: CGFloat = 90
    /// The share of its speed across that a ball keeps on each bounce off the ground.
    var grip: CGFloat = 0.8
    /// The share of its speed a ball keeps when it bounces off the side of the screen.
    var wallBounce: CGFloat = 0.6
    /// How quickly a rolling ball slows, in points a second, every second.
    var rollingFriction: CGFloat = 220
    /// The fastest a flick can send the ball across, in points a second.
    var fastest: CGFloat = 1200
    /// A ball nobody touches for this long fades away, over `fadeFor`.
    var fadeAfter: TimeInterval = 120
    var fadeFor: TimeInterval = 2
    /// A new ball fades in over this long.
    var appearFor: TimeInterval = 0.3
    /// How long between balls that turn up on their own, while the pet is awake.
    var timeBetweenVisits: ClosedRange<TimeInterval> = 600...1800
    /// How far from the pet a ball that turns up on its own starts rolling, and how far short of it it stops.
    var visitFrom: CGFloat = 320
    var visitStopsShort: CGFloat = 90
}

/// A ball of yarn on the ground the pet sits on. Screen points, y pointing up.
struct Yarn: Equatable {
    /// The middle of the ball, across the screen.
    var x: CGFloat
    /// How far the bottom of the ball is above the ground.
    var height: CGFloat = 0
    var velocity = CGVector.zero
    /// How far it has rolled, which turns its threads.
    var rolled: CGFloat = 0
    /// Held by the cursor.
    var isHeld = false
    /// Goes up by one each time a ball is given or thrown, so a pet bored of one game notices a new one.
    var game: Int
    var appearedAt: Date
    /// When anyone last touched it. Left alone long enough, it fades away.
    var touchedAt: Date

    /// On the ground and still.
    var isResting: Bool { height == 0 && velocity == .zero }

    /// How see-through to draw it, from 0 to 1: fading in when it appears, and out when left alone.
    func opacity(at now: Date, tuning: YarnTuning) -> Double {
        let fadeIn = now.timeIntervalSince(appearedAt) / tuning.appearFor
        let fadeOut = 1 - (now.timeIntervalSince(touchedAt) - tuning.fadeAfter) / tuning.fadeFor
        return min(fadeIn, fadeOut).clamped(to: 0...1)
    }

    /// Whether it has faded away completely.
    func isGone(at now: Date, tuning: YarnTuning) -> Bool {
        now.timeIntervalSince(touchedAt) >= tuning.fadeAfter + tuning.fadeFor
    }

    /// A velocity cut down so the ball rises no higher than the ceiling and goes across no faster than a flick.
    static func capped(_ velocity: CGVector, from height: CGFloat, tuning: YarnTuning) -> CGVector {
        let highestRise = (2 * tuning.gravity * max(0, tuning.ceiling - height)).squareRoot()
        return CGVector(
            dx: velocity.dx.clamped(to: -tuning.fastest...tuning.fastest), dy: min(velocity.dy, highestRise))
    }

    /// Moves the ball on by `elapsed` seconds: falling, bouncing off the ground and the sides, and rolling to a stop.
    /// `walls` is the screen's width.
    mutating func move(by elapsed: TimeInterval, walls: ClosedRange<CGFloat>, tuning: YarnTuning) {
        guard !isHeld else { return }
        let time = CGFloat(elapsed)
        if height > 0 || velocity.dy > 0 {
            velocity.dy -= tuning.gravity * time
            height += velocity.dy * time
            if height <= 0 {
                height = 0
                let landing = -velocity.dy
                velocity.dy = landing * tuning.bounce >= tuning.slowestBounce ? landing * tuning.bounce : 0
                velocity.dx *= tuning.grip
            }
            height = min(height, tuning.ceiling)
        } else {
            let slowing = tuning.rollingFriction * time
            velocity.dx = abs(velocity.dx) <= slowing ? 0 : velocity.dx - (velocity.dx > 0 ? slowing : -slowing)
        }

        x += velocity.dx * time
        rolled += velocity.dx * time
        let lowest = walls.lowerBound + tuning.radius
        let highest = max(lowest, walls.upperBound - tuning.radius)
        if x < lowest {
            x = lowest
            velocity.dx = abs(velocity.dx) * tuning.wallBounce
        } else if x > highest {
            x = highest
            velocity.dx = -abs(velocity.dx) * tuning.wallBounce
        }
    }
}
