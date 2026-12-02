// Timing and maths shared by the picture and the sound of the TikTok videos.

import Foundation

/// The videos the scripts make. They share the music, so they share its length and shape.
enum Video: String, CaseIterable {
    /// The cat versus the cursor: swats, pats, a pounce, zoomies and a nap.
    case cursor
    /// The four coats, one at a time, ending on a mystery cat and "which colour next?".
    case coats
    /// A guessing game: a mystery cat changes shape one clue at a time, and turns out to be the Sphynx.
    case sphynx
    /// The cat plays squash with a ball of yarn against the edge of the screen, and swats it in mid-air on the drop.
    case yarn
}

/// The video's length in seconds.
let duration = 20.0

/// The shape of the music, which every video is cut to.
enum Music {
    /// The drums drop out and the music builds.
    static let breakdown = 13.0
    /// The drums come back with a crash.
    static let drop = 14.0
}

/// When things happen, in seconds from the start. The picture and the sound both use these, so they stay in time.
enum Cue {
    /// The moments the cat's paw hits the cursor. The first is on the first frame.
    static let swats = [0.0, 2.0]
    /// The flash-forward: a glimpse of a later moment starts at each of these times.
    static let glimpses = [0.5, 0.75, 1.0, 1.25]
    /// The story picks up again after the flash-forward.
    static let story = 1.5
    /// Clicks on the cat's head. The last one starts the purr.
    static let pats = [3.5, 4.5, 4.75, 5.0]
    /// The crouch before the pounce, shifting side to side every 0.12 seconds, 6 times.
    static let wiggle = 6.88
    static let leap = 7.6
    static let landing = 8.5
    static let zoomies = 9.0
    static let groom = 11.0
    static let nap = Music.breakdown
    static let wake = Music.drop
    static let coats = 16.0
    static let outro = 18.0
}

/// When things happen in the coat showcase. Its shots reuse the cursor video's, moved in time.
enum CoatCue {
    /// The row of cats bats the cursor along, one swat a beat. The first lands on the first frame.
    static let swats = [0.0, 0.5, 1.0, 1.5]
    static let ginger = 2.0
    static let calico = 4.0
    static let black = 7.0
    /// The black cat's pounce is the cursor video's, a second later.
    static let wiggle = Cue.wiggle + 1
    static let leap = Cue.leap + 1
    static let landing = Cue.landing + 1
    static let tabby = 10.0
    /// The tabby's pats are the cursor video's, 7 seconds later. The last one starts the purr.
    static let pats = Cue.pats.map { $0 + 7 }
    static let lightsOut = Music.breakdown
    static let reveal = Music.drop
    static let guesses = 16.0
    static let mysterySwat = 17.0
    static let outro = 18.0
}

/// When things happen in the Sphynx video.
enum SphynxCue {
    /// The mystery cat swats the cursor on the first frame.
    static let swat = 0.0
    /// A new clue every 2 seconds: ears, tail, cold, eyes.
    static let clues = [2.0, 4.0, 6.0, 8.0]
    /// The ears grow a step on each of these beats, then the tail thins on each of the next.
    static let earSteps = [2.5, 3.0, 3.5]
    static let tailSteps = [4.5, 5.0]
    /// The eyes close, then open aqua.
    static let blink = 8.4
    static let aqua = 8.55
    static let lastChance = 10.0
    /// The butt wiggle at the cursor, a shift every 0.12 seconds.
    static let wiggle = 10.6
    /// A drumroll under the music's build, then the reveal on the drop.
    static let drumroll = Music.breakdown
    static let reveal = Music.drop
    static let groom = 15.5
    static let outro = 18.0
    /// The Sphynx turns back into a mystery cat, so the loop starts on the next mystery.
    static let lightsOff = 19.55
}

/// When things happen in the yarn video. A release from the cursor starts a new game in the app, so the
/// cat gets bored after the second game's third bat.
enum YarnCue {
    /// The rally against the left edge of the screen: the paw hits the ball on each of these beats.
    static let rally = [0.0, 2.0, 4.0]
    /// The cursor snatches the ball just before the paw comes through, so the swat on the beat misses.
    static let yoink = 5.875
    static let whiff = 6.0
    /// The cursor lets go, and the ball lands at the paw on the next beat.
    static let letGo = 10.625
    static let bats = [11.0, 12.625]
    /// The breakdown plays in slow motion, and the paw meets the ball in mid-air on the drop.
    static let slowMotion = Music.breakdown
    static let airSwat = Music.drop
    static let bored = 15.0
    static let outro = 18.0
    /// The cursor grabs the ball and flicks it back to the cat, which swats it on the loop's first frame.
    static let grab = 18.5
    static let flick = 18.75
    /// The ball's speed through the breakdown, so it reaches the paw on the drop.
    static let slowRate = 0.244
}

// MARK: - The ball of yarn

/// How the app's ball of yarn moves: the numbers in YarnTuning, in Kitty/Toys/Yarn.swift.
enum YarnPhysics {
    static let gravity = 1600.0
    static let ceiling = 112.0
    static let radius = 20.0
    static let bounce = 0.45
    static let slowestBounce = 90.0
    static let grip = 0.8
    static let wallBounce = 0.6
    static let rollingFriction = 220.0
}

/// The ball at one moment, in screen points: `x` is its middle and `height` its bottom above the Dock.
struct YarnBall {
    var x: Double
    var height = 0.0
    var vx = 0.0
    var vy = 0.0
    /// How far it has rolled, which turns its threads.
    var rolled = 0.0
    var held = false
}

/// Something the ball did that makes a sound, with how fast it was going.
enum YarnEvent {
    case bounce(at: Double, speed: Double)
    case wall(at: Double, speed: Double)
}

/// What the video does to the ball.
enum YarnControl {
    /// A bat, as the app's cat makes it: capped so the ball rises no higher than the ceiling.
    case hit(at: Double, vx: Double, vy: Double)
    /// The cursor holds the ball, moving it through `keys` of time, x and height, then lets go.
    case hold(keys: [(t: Double, x: Double, height: Double)], release: (vx: Double, vy: Double))
}

/// Where the ball starts, at the paw of the cat at home, and everything done to it.
let yarnStart = YarnBall(x: 200)
let yarnControls: [YarnControl] = [
    // The rally: high lobs that hit the edge of the screen in the air and drop back to the cat.
    .hit(at: YarnCue.rally[0], vx: -300, vy: 560),
    .hit(at: YarnCue.rally[1], vx: -250, vy: 500),
    .hit(at: YarnCue.rally[2], vx: -300, vy: 560),
    // Snatched from under the paw, lifted over the cat's head, swayed on the beat and dropped at the paw.
    .hold(
        keys: [
            (YarnCue.yoink, YarnSpot.yoink, 0), (6.1, YarnSpot.yoink + 8, 40),
            (7.0, YarnSpot.overCat, YarnPhysics.ceiling),
            (8.0, YarnSpot.overCat, YarnPhysics.ceiling), (8.5, YarnSpot.overCat - 45, YarnPhysics.ceiling),
            (9.0, YarnSpot.overCat + 45, YarnPhysics.ceiling), (9.5, YarnSpot.overCat - 45, YarnPhysics.ceiling),
            (10.0, YarnSpot.overCat + 45, YarnPhysics.ceiling), (10.5, YarnSpot.yoink, YarnPhysics.ceiling),
            (YarnCue.letGo, YarnSpot.yoink, YarnPhysics.ceiling),
        ], release: (0, 0)),
    .hit(at: YarnCue.bats[0], vx: -300, vy: 560),
    // Straight up, as far as a bat can go, so it comes down to the paw on the drop.
    .hit(at: YarnCue.bats[1], vx: -150, vy: 560),
    .hit(at: YarnCue.airSwat, vx: -200, vy: 200),
    // Flicked back along the Dock to the cat at home, where it stops at the paw just before the loop.
    .hold(
        keys: [(YarnCue.grab, YarnSpot.left, 0), (YarnCue.flick, YarnSpot.left + 12, 0)],
        release: (YarnSpot.flickSpeed, 0)),
]

/// Where the ball is at moments the cursor needs, from the flight above.
enum YarnSpot {
    /// Where the third bat leaves it, at the paw.
    static let yoink = 169.9
    /// Over the head of the cat, which sits with that paw under it.
    static let overCat = yoink + 44
    /// Where the air swat leaves it.
    static let left = 86.4
    /// Fast enough that it stops at the paw of the cat at home.
    static var flickSpeed: Double { (2 * YarnPhysics.rollingFriction * (yarnStart.x - left - 12)).squareRoot() }
}

/// The ball's whole video, worked out once: a sample every 1/600 seconds, and the sounds it makes.
struct YarnFlight {
    static let rate = 600.0
    let samples: [YarnBall]
    let events: [YarnEvent]

    func ball(at t: Double) -> YarnBall {
        samples[min(samples.count - 1, max(0, Int((t * Self.rate).rounded())))]
    }
}

/// How fast the ball's time runs: slow through the breakdown, so it hangs in the air.
func yarnSpeed(at t: Double) -> Double {
    t >= YarnCue.slowMotion && t < YarnCue.airSwat ? YarnCue.slowRate : 1
}

/// The ball's time at video time `t`: behind by however much the slow motion held it back.
func yarnClock(_ t: Double) -> Double {
    guard t > YarnCue.slowMotion else { return t }
    let slow = min(t, YarnCue.airSwat) - YarnCue.slowMotion
    return YarnCue.slowMotion + slow * YarnCue.slowRate + max(0, t - YarnCue.airSwat)
}

/// The video time at the ball's time `clock`, the other way round from `yarnClock`.
func videoTime(_ clock: Double) -> Double {
    guard clock > YarnCue.slowMotion else { return clock }
    let slowEnd = YarnCue.slowMotion + (YarnCue.airSwat - YarnCue.slowMotion) * YarnCue.slowRate
    if clock <= slowEnd { return YarnCue.slowMotion + (clock - YarnCue.slowMotion) / YarnCue.slowRate }
    return YarnCue.airSwat + clock - slowEnd
}

/// Smooth start and stop, for moves the cursor makes.
func smooth(_ x: Double) -> Double { x * x * (3 - 2 * x) }

func flyYarn() -> YarnFlight {
    var ball = yarnStart
    var samples: [YarnBall] = []
    var events: [YarnEvent] = []
    let dt = 1 / YarnFlight.rate
    let steps = Int(duration * YarnFlight.rate)
    for n in 0...steps {
        let t = Double(n) / YarnFlight.rate
        ball.held = false
        for control in yarnControls {
            switch control {
            case .hit(let at, let vx, let vy) where abs(t - at) < dt / 2:
                ball.vx = vx
                ball.vy = min(vy, (2 * YarnPhysics.gravity * max(0, YarnPhysics.ceiling - ball.height)).squareRoot())
            case .hold(let keys, let release) where t >= keys[0].t && t < keys[keys.count - 1].t:
                let (a, b) = zip(keys, keys.dropFirst()).first { t < $0.1.t }!
                let u = smooth((t - a.t) / (b.t - a.t))
                let x = lerp(a.x, b.x, u)
                ball.rolled += x - ball.x
                ball.x = x
                ball.height = min(lerp(a.height, b.height, u), YarnPhysics.ceiling)
                ball.held = true
                if t + dt >= keys[keys.count - 1].t {
                    ball.vx = release.vx
                    ball.vy = release.vy
                }
            default: break
            }
        }
        samples.append(ball)
        if !ball.held { move(&ball, by: dt * yarnSpeed(at: t), at: t, events: &events) }
    }
    return YarnFlight(samples: samples, events: events)
}

/// The app's Yarn.move: falling, bouncing off the Dock and the edge of the screen, and rolling to a stop.
func move(_ ball: inout YarnBall, by time: Double, at t: Double, events: inout [YarnEvent]) {
    if ball.height > 0 || ball.vy > 0 {
        ball.vy -= YarnPhysics.gravity * time
        ball.height += ball.vy * time
        if ball.height <= 0 {
            ball.height = 0
            let landing = -ball.vy
            events.append(.bounce(at: t, speed: landing))
            ball.vy = landing * YarnPhysics.bounce >= YarnPhysics.slowestBounce ? landing * YarnPhysics.bounce : 0
            ball.vx *= YarnPhysics.grip
        }
        ball.height = min(ball.height, YarnPhysics.ceiling)
    } else {
        let slowing = YarnPhysics.rollingFriction * time
        ball.vx = abs(ball.vx) <= slowing ? 0 : ball.vx - (ball.vx > 0 ? slowing : -slowing)
    }
    ball.x += ball.vx * time
    ball.rolled += ball.vx * time
    if ball.x < YarnPhysics.radius {
        ball.x = YarnPhysics.radius
        events.append(.wall(at: t, speed: abs(ball.vx)))
        ball.vx = abs(ball.vx) * YarnPhysics.wallBounce
    }
}

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
