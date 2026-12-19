// The yarn video, made 2026-12-02. The cat plays squash with a ball of yarn against the edge of the screen, and
// swats it in mid-air on the drop.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-02-yarn.sh builds them.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// The cat plays squash with a ball of yarn against the edge of the screen, and swats it in mid-air on the drop.
struct YarnVideo: Video {
    let name = "yarn"
    #if PICTURE
    func scene(_ t: Double) -> Shot { yarnScene(t) }
    var captions: [(Double, String)] { yarnCaptions }
    var pixelCaptions: PixelCaptions? { yarnPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.yarn() }
    #endif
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

// MARK: - Picture

#if PICTURE

/// The ball of yarn, drawn in front of the cat.
extension YarnBall: Layer {
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawYarn(self, ctx: ctx) }
}

/// The ball of yarn, its threads turned by how far it has rolled, with a ground shadow while it is down.
func drawYarn(_ ball: YarnBall, ctx: CGContext) {
    let p = spritePixel
    if ball.height == 0 {
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: ball.x - 20 + 2 * p, y: ground - p, width: 6 * p, height: p))
    }
    let turned = Int((ball.rolled / p).rounded(.down))
    drawSprite("toy-yarn-\(((turned % 4) + 4) % 4)", x: ball.x - 20, y: ground - p - 40 - ball.height, ctx: ctx)
}

/// The ball's whole flight, from the app's own physics in shared.swift.
let flight = flyYarn()

/// Every swat at the ball: when the paw comes through, and whether it hits. The paw is on the left.
let swats: [(at: Double, hits: Bool)] =
    YarnCue.rally.map { ($0, true) } + [(YarnCue.whiff, false)] + YarnCue.bats.map { ($0, true) }
/// Where the cat stands for each swat: the ball at its left paw, 44 points from its middle. For the miss, that
/// is where the ball was when the cursor took it.
func standing(at t: Double) -> Double { flight.ball(at: t == YarnCue.whiff ? YarnCue.yoink : t).x - 20 }

/// Points a second, as in the app's CatTuning.
let runSpeed = 220.0
let walkSpeed = 40.0

/// A move along the Dock at a steady speed, starting at `start`: where the cat is, and whether it is moving.
func move(_ t: Double, from: Double, to: Double, start: Double, speed: Double) -> (x: Double, moving: Bool) {
    let travelled = max(0, t - start) * speed
    let distance = abs(to - from)
    guard travelled < distance else { return (to, false) }
    return (from + (to > from ? travelled : -travelled), t >= start)
}

/// The middle of the ball, in screen points.
func middle(of ball: YarnBall) -> CGPoint { CGPoint(x: ball.x, y: ground - 24 - ball.height) }

/// Eyes on the ball: up at it when it is high, and wide when it is close and low.
func eyes(onBall ball: YarnBall, catX: Double) -> Eyes {
    let dx = ball.x - (catX + 64)
    if ball.height < 30 && abs(dx) < 130 { return .named("hunting") }
    return .gaze(dx > 20 ? 1 : dx < -20 ? -1 : 0, ball.height > 30 ? -1 : 1)
}

/// The cat: where it stands and what it does, chasing the ball as the app's PlayWithYarn does.
func yarnCat(_ t: Double, ball: YarnBall) -> (x: Double, pose: Pose) {
    let spots = swats.map { standing(at: $0.at) }
    let airSpot = standing(at: YarnCue.airSwat)
    // The swat clips, timed so the paw comes through on each swat's beat. The loop's first swat winds up
    // at the very end.
    for swat in swats + [(duration, true)] {
        let since = t - swat.at + swatHitsAfter
        if let frame = clipFrame(swatClip.0, swatClip.1, since) {
            // The fifth bat cuts its follow-through short to dash under the ball.
            if swat.at == YarnCue.bats[1] && since > swatHitsAfter + 0.14 { break }
            let x = swat.at == duration ? home : spots[swats.firstIndex { $0.at == swat.at }!]
            return (x, Pose(animation: "swat-left", frame: frame))
        }
    }

    // The air swat, in the ball's slow-motion time: a dash under the ball, then a hop that meets it.
    let clock = yarnClock(t)
    let dashFrom = YarnCue.bats[1] + 0.14
    let hitClock = yarnClock(YarnCue.airSwat)
    let hopStart = hitClock - swatHitsAfter
    let hopEnd = hopStart + swatClip.1.reduce(0, +)
    if clock >= dashFrom && clock < hopEnd {
        let dash = move(clock, from: spots[4], to: airSpot, start: dashFrom, speed: runSpeed)
        if clock >= hopStart, let frame = clipFrame(swatClip.0, swatClip.1, clock - hopStart) {
            let lift = sin(.pi * (clock - hopStart) / (hopEnd - hopStart)) * 11
            return (dash.x, Pose(animation: "swat-left", frame: frame, lift: lift.rounded()))
        }
        return (dash.x, Pose(animation: "walk", frame: Int(clock / 0.07) % 4, flipped: true))
    }

    // Bored: it sits a moment where it landed, then walks home.
    if t >= videoTime(hopEnd) {
        let walkFrom = 14.8
        let walk = move(t, from: airSpot, to: home, start: walkFrom, speed: walkSpeed)
        if walk.moving { return (walk.x, Pose(animation: "walk", frame: Int(t / 0.15) % 4)) }
        var pose = Pose(eyes: t < walkFrom ? .gaze(0, 0) : eyes(onBall: ball, catX: walk.x))
        if t < walkFrom { pose.eyes = .named("closed") }
        return (walk.x, pose)
    }

    // Running to the ball between swats, then sitting with eyes on it.
    let runs: [(start: Double, from: Double, to: Double)] = [
        (0.35, home, spots[0 + 1]), (2.35, spots[1], spots[2]), (5.0, spots[2], spots[3]),
        (YarnCue.bats[0] + 0.9, spots[4], spots[5]),
    ]
    var x = home
    for run in runs where t >= run.start {
        let step = move(t, from: run.from, to: run.to, start: run.start, speed: runSpeed)
        x = step.x
        if step.moving {
            return (x, Pose(animation: "walk", frame: Int(t / 0.07) % 4, flipped: run.to < run.from))
        }
    }
    var pose = Pose(eyes: eyes(onBall: ball, catX: x))
    if t > 2.6 && t < 3.4, let frame = clipFrame(swish, every: 0.18, t - 2.6) { pose.frame = frame }
    return (x, pose)
}

/// Where the cursor's tip is while it holds the ball: just off its middle.
func holding(_ ball: YarnBall) -> CGPoint { middle(of: ball).applying(.init(translationX: 6, y: 4)) }

/// The cursor: it snatches the ball, dangles it and drops it, then flicks it home at the end.
func yarnCursor(_ t: Double, ball: YarnBall, into shot: inout Shot) {
    let grab = holding(flight.ball(at: YarnCue.yoink))
    let drop = holding(flight.ball(at: YarnCue.letGo - 0.01))
    let flickFrom = holding(flight.ball(at: YarnCue.grab))
    let flickTo = holding(flight.ball(at: YarnCue.flick - 0.01))
    switch t {
    case 5.4..<YarnCue.yoink:
        shot.cursor = path([Key(5.4, 340, 560), Key(YarnCue.yoink, grab.x, grab.y, easeOut)], t)
    case YarnCue.yoink..<YarnCue.letGo:
        shot.cursor = holding(ball)
    case YarnCue.letGo..<11.3:
        shot.cursor = path([Key(YarnCue.letGo, drop.x, drop.y), Key(11.3, 360, 540, easeIn)], t)
    case 18.1..<YarnCue.grab:
        shot.cursor = path([Key(18.1, -20, 640), Key(YarnCue.grab, flickFrom.x, flickFrom.y, easeOut)], t)
    case YarnCue.grab..<YarnCue.flick:
        shot.cursor = holding(ball)
    case YarnCue.flick..<19.6:
        shot.cursor = path(
            [
                Key(YarnCue.flick, flickTo.x, flickTo.y), Key(19.0, flickTo.x + 40, flickTo.y - 30, easeOut),
                Key(19.6, -20, 600, easeIn),
            ], t)
    default: break
    }
    for (press, release) in [(YarnCue.yoink, YarnCue.letGo), (YarnCue.grab, YarnCue.flick)] {
        if let cursor = shot.cursor, t >= press && t < release {
            shot.cursorPress = 1
            clicks([press], at: cursor, t, into: &shot)
        }
    }
}

/// The camera: the opening framing, pulled out to show the whole court, in close for the held ball and the
/// air swat, along with the cat on its walk home, and back to the opening for the loop.
func yarnCamera(_ t: Double, catX: Double) -> Camera {
    let court = Camera(x: 163, zoom: 1.45, feet: 1420, below: 20)
    let held = Camera(x: standing(at: YarnCue.whiff) + 64, zoom: 2.05, feet: 1500)
    let air = Camera(x: 100, zoom: 2.2, feet: 1520)
    func blend(_ a: Camera, _ b: Camera, _ progress: Double) -> Camera {
        let u = clamp01(progress)
        return Camera(
            x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
            below: lerp(a.below, b.below, u))
    }
    switch t {
    case ..<0.3: return opening
    case ..<0.9: return blend(opening, court, easeInOut((t - 0.3) / 0.6))
    case ..<5.5:
        var camera = court
        camera.zoom += ramp(t, 0.9, 5.5, 0, 0.12, { $0 })
        return camera
    case ..<6.1: return blend(court, held, easeInOut((t - 5.5) / 0.6))
    case ..<YarnCue.letGo:
        var camera = held
        camera.zoom += ramp(t, 6.1, YarnCue.letGo, 0, 0.15, { $0 })
        return camera
    case ..<11.3: return blend(held, court, easeInOut((t - YarnCue.letGo) / 0.675))
    case ..<YarnCue.bats[1]: return court
    case ..<YarnCue.airSwat:
        var camera = blend(court, air, easeInOut((t - YarnCue.bats[1]) / 0.5))
        camera.zoom += ramp(t, YarnCue.slowMotion, YarnCue.airSwat, 0, 0.35, easeIn)
        return camera
    case ..<14.7:
        var camera = air
        camera.zoom += 0.35
        return blend(camera, court, easeInOut((t - YarnCue.airSwat) / 0.7))
    case ..<18.1:
        let follow = Camera(x: catX + 64, zoom: 1.75, feet: 1440, below: 20)
        return blend(court, follow, easeInOut(clamp01((t - 14.7) / 0.8)))
    case ..<19.2:
        let follow = Camera(x: catX + 64, zoom: 1.75, feet: 1440, below: 20)
        return blend(follow, court, easeInOut((t - 18.1) / 0.6))
    default: return blend(court, opening, easeInOut(clamp01((t - 19.2) / 0.75)))
    }
}

func yarnScene(_ t: Double) -> Shot {
    var shot = Shot()
    let ball = flight.ball(at: t)
    shot.add(ball)
    let cat = yarnCat(t, ball: ball)
    shot.catX = cat.x
    shot.pose = cat.pose
    yarnCursor(t, ball: ball, into: &shot)
    shot.camera = yarnCamera(t, catX: cat.x)

    // A hit lands on every swat: a punch in, a shake, a flash, and the combo count.
    let hits = YarnCue.rally + YarnCue.bats + [YarnCue.airSwat]
    for (n, at) in hits.enumerated() where t >= at {
        let big = at == YarnCue.airSwat
        shot.camera.zoom += punch(t, at, big ? 0.2 : 0.08)
        shot.shake += shake(t, at, big ? 28 : 14)
        shot.flash = max(shot.flash, (big ? 0.6 : 0.2) * exp(-(t - at) * (big ? 8 : 16)))
        // Up and to the left of the ball, above the cat's head and inside the left edge of the screen.
        let ball = middle(of: flight.ball(at: at))
        let spot = CGPoint(x: max(ball.x - 30, big ? 34 : 22), y: ball.y - (big ? 40 : 60))
        shot.add(Pop(text: "x\(n + 1)", at: spot, age: t - at, size: big ? 34 : 20))
    }
    if t >= YarnCue.whiff {
        let spot = CGPoint(x: standing(at: YarnCue.whiff) - 30, y: ground - 20)
        shot.add(
            Pop(text: "miss", at: spot, age: t - YarnCue.whiff, size: 16, colour: CGColor(gray: 0.5, alpha: 1)))
    }
    // The breakdown dims the lights and shakes harder towards the drop.
    if t >= YarnCue.slowMotion && t < YarnCue.airSwat {
        shot.night = 0.4
        shot.shake += ramp(t, YarnCue.slowMotion, YarnCue.airSwat, 0, 6, easeIn)
    } else if t >= YarnCue.airSwat {
        shot.night = 0.4 * (1 - clamp01((t - YarnCue.airSwat) / 0.15))
        shot.add(Confetti(at: middle(of: flight.ball(at: YarnCue.airSwat)), age: t - YarnCue.airSwat, seed: 7))
    }
    if t >= 14.35 {
        shot.add(Dust(at: CGPoint(x: standing(at: YarnCue.airSwat) + 64, y: ground), age: t - 14.35, seed: 8))
    }
    return shot
}

let yarnCaptions: [(Double, String)] = [
    (0.0, "my Mac cat is\n*having a ball*\n~wait for the jump"),
    (YarnCue.rally[1], "it plays *squash*\nwith my screen"),
    (YarnCue.yoink, "*yoink*"),
    (8.0, "hanging by\na *thread*"),
    (YarnCue.bats[0], "it's *on a roll*"),
    (YarnCue.slowMotion, "wait for it..."),
    (YarnCue.airSwat, "*AIR SWAT*"),
    (YarnCue.bored, "aaand it's\n*over it*"),
    (YarnCue.outro, "what should it\nlearn *next*?"),
]

/// The captions in the pixel look, knocked by every swat. AIR SWAT lands with an impact frame.
let yarnPixelCaptions = PixelCaptions(
    yarnCaptions, hits: (YarnCue.rally + YarnCue.bats).map { ($0, false) } + [(YarnCue.airSwat, true)],
    impacts: [YarnCue.airSwat], style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The yarn video's sound effects.
    func yarn() {
        // Each hit: a swipe, and a chime a step higher for each one in the combo. The chime is a triangle
        // wave with a short fade-in, because a square wave's hard edge on the beat pushes the encoded peak
        // over full scale.
        func chime(_ at: Double, _ note: Int, gain: Double = 0.14) {
            let f = midi(note)
            track.add(at: at, length: 0.16, gain: gain) { u in triangle(u * f) * min(1, u * 300) * exp(-u * 22) }
        }
        let hits = YarnCue.rally + YarnCue.bats
        for (hit, note) in zip(hits, [84, 86, 88, 89, 91]) {
            swipe(hit)
            chime(hit + 0.04, note)
        }
        // The ball's own sounds, from its flight: a soft thud for each bounce, a boing off the edge of the screen.
        for event in flyYarn().events {
            switch event {
            case .bounce(let at, let speed) where speed > 80:
                track.add(
                    at: at, length: 0.09, gain: 0.5 * min(1, speed / 600),
                    glide(from: 220, to: 90, over: 0.08) >>> { $0 * exp(-$1 * 35) })
            case .wall(let at, let speed):
                track.add(at: at, length: 0.22, gain: 0.22 * min(1, speed / 300)) { u in
                    triangle(u * (330 + 260 * sin(2 * .pi * 18 * u) * exp(-u * 12))) * exp(-u * 14)
                }
            default: break
            }
        }
        // The yoink: a click, a whoosh up and a rising pop, then the paw swipes at nothing.
        click(YarnCue.yoink)
        whoosh(YarnCue.yoink - 0.02, length: 0.2, gain: 0.3)
        pop(YarnCue.yoink, 1.3)
        swipe(YarnCue.whiff)
        chime(YarnCue.whiff + 0.05, 72, gain: 0.1)
        // The ball sways on the beat while the cursor holds it, then a falling whistle when it lets go.
        for at in [8.5, 9.0, 9.5, 10.0] { tick(at, gain: 0.08) }
        click(YarnCue.letGo)
        track.add(
            at: YarnCue.letGo, length: 0.37, gain: 0.1,
            glide(from: 1400, to: 500, over: 0.37) >>> { s, u in s * min(1, u * 40) * (1 - u / 0.37) })
        // The drumroll: hits closer together and louder towards the drop.
        var at = YarnCue.slowMotion
        while at < YarnCue.airSwat - 0.03 {
            let u = (at - YarnCue.slowMotion) / (YarnCue.airSwat - YarnCue.slowMotion)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
        // The air swat: a whoosh, the swipe, a burst, a thud and a sparkle.
        whoosh(YarnCue.airSwat - 0.1, length: 0.3, gain: 0.4)
        swipe(YarnCue.airSwat)
        pop(YarnCue.airSwat, 0.9)
        chime(YarnCue.airSwat + 0.04, 96)
        track.add(
            at: YarnCue.airSwat, length: 0.3, gain: 0.8,
            glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        sparkle(YarnCue.airSwat + 0.08)
        sigh(YarnCue.bored + 0.1)
        sparkle(YarnCue.outro)
        // The cursor grabs the ball and flicks it home.
        click(YarnCue.grab)
        whoosh(YarnCue.flick - 0.05, length: 0.2, gain: 0.25)
    }
}

#endif
