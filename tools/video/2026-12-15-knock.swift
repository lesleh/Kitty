// The knock video, made 2026-12-15, from the user's storyboard: ginger knocks an icon off the Dock, and the cursor,
// which is you, puts it back. He knocks off 2 more before you can react, and you put those back too. You warn him,
// he lifts his paw very slowly and knocks off 2 at once. So you fetch a ball of yarn, dangle it, and throw it on the
// drop. He pounces and plays with it while you fix the Dock, then knocks the yarn away, walks back and knocks the
// first icon off again, which is frame 0.
//
// The Dock is the one drawn from scratch in picture/dock.swift, and the yarn is the app's toy. The thud comes from
// 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// Ginger knocks the Dock's icons off faster than you can put them back, until you throw him some yarn.
struct KnockVideo: Video {
    let name = "knock"
    #if PICTURE
    func scene(_ t: Double) -> Shot { knockScene(t) }
    var captions: [(Double, String)] { knockCaptions }
    var pixelCaptions: PixelCaptions? {
        PixelCaptions(
            knockCaptions, hits: knocks.map { ($0.at, $0.at == KnockCue.double) } + [(KnockCue.drop, true)],
            impacts: [KnockCue.double])
    }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.knock() }
    #endif
}

/// When things happen in the knock video.
enum KnockCue {
    /// You warn him, and he lifts his paw very slowly while the camera pushes in.
    static let warn = 6.0
    static let lift = 6.9
    /// The swat that takes 2 icons at once, on bar 5's downbeat.
    static let double = 8.0
    /// You leave, and come back dangling a ball of yarn, swinging it on the beat.
    static let leave = 8.2
    static let yarnIn = 9.6
    static let dangle = 10.8
    static let sway = 11.0
    /// He crouches and wiggles, then holds still through the hush.
    static let wiggle = 12.0
    static let hush = Music.breakdown
    /// You throw the yarn on the drop, and he pounces on it.
    static let drop = Music.drop
    static let pounce = 0.35
    /// He bats it up on every beat while you fix the Dock, then knocks it away.
    static let juggles = [15.0, 15.5, 16.0, 16.5, 17.0]
    static let away = 17.5
    /// He walks back to the first icon.
    static let walk = 18.0
    static let home = 19.0
    /// The swat that frame 0 is the end of: it hits Maps this long before the loop.
    static let loopSwat = duration - 0.1
}

/// The captions, from the user's storyboard.
let knockCaptions: [(Double, String)] = [
    (0, "mate..."),
    (2.5, "*wtf*"),
    (KnockCue.warn, "don't you *dare*"),
    (KnockCue.double, ""),
    (16.0, "get a *cat*,\nthey said"),
    (18.0, "it'll be *fun*,\nthey said"),
]

/// One icon knocked off the Dock: when the paw hits it, where it lands below the Dock, how long it is in the air,
/// and when the cursor picks it up and when it gets it back in place.
struct Knock {
    let app: String
    let at: Double
    let landX: Double
    var flight = 0.32
    let fetch: (grab: Double, arrive: Double)
}

/// Every knock, in order. Maps is knocked just before the loop, so frame 0 has it in the air. Where 2 go in one
/// swat, the one he stands by comes first.
let knocks: [Knock] = [
    Knock(app: "maps", at: KnockCue.loopSwat - duration, landX: 150, fetch: (0.9, 1.9)),
    Knock(app: "photos", at: 2.5, landX: 182, fetch: (3.9, 4.7)),
    Knock(app: "facetime", at: 3.0, landX: 208, fetch: (5.0, 5.8)),
    Knock(app: "photos", at: KnockCue.double, landX: 186, flight: 0.36, fetch: (16.1, 16.9)),
    Knock(app: "maps", at: KnockCue.double, landX: 146, flight: 0.3, fetch: (15.0, 15.8)),
]

// MARK: - Picture

#if PICTURE

let knockGravity = 2000.0

/// Each app's slot at `t`: how wide it is (0 to 1), whether its icon is away from it, and its bounce.
func knockSlot(_ app: String, _ t: Double) -> (weight: Double, away: Bool, lift: Double) {
    var events: [(at: Double, knock: Bool, arrive: Double)] = []
    for knock in knocks where knock.app == app {
        events.append((knock.at, true, 0))
        events.append((knock.fetch.grab, false, knock.fetch.arrive))
    }
    if app == "maps" { events.append((KnockCue.loopSwat, true, 0)) }
    var state = (weight: 1.0, away: false, lift: 0.0)
    for event in events.sorted(by: { $0.at < $1.at }) where t >= event.at {
        if event.knock {
            state = (1 - easeInOut(clamp01((t - event.at) / 0.25)), true, 0)
        } else if t < event.arrive {
            state = (easeInOut(clamp01((t - event.arrive + 0.2) / 0.2)), true, 0)
        } else {
            state = (1, false, hop(t - event.arrive, height: 5))
        }
    }
    return state
}

func knockWeights(_ t: Double) -> [String: Double] {
    Dictionary(uniqueKeysWithValues: MacDock.apps.map { ($0, knockSlot($0, t).weight) })
}

/// An icon's centre in its Dock slot at `t`.
func knockSlotCentre(_ app: String, _ t: Double) -> CGPoint {
    CGPoint(x: MacDock.layout(knockWeights(t)).centres[app]!, y: MacDock.iconTop + MacDock.icon / 2)
}

/// One trip of an icon out of the Dock: knocked off, lying below it, then dragged back by the cursor.
struct Piece {
    let name: String
    let launch: Double
    let from: CGPoint
    let land: CGPoint
    let landAt: Double
    let tilt: Double
    let turns: Double
    let leave: Double
    let arrive: Double
    let to: CGPoint

    /// Whether it is lying on the floor at `t`, rather than in the air or in the Dock.
    func settled(_ t: Double) -> Bool { t >= landAt && t < leave }

    /// Where it is at `t`, and its angle, or nil if it is in the Dock.
    func at(_ t: Double) -> (centre: CGPoint, angle: Double)? {
        guard t >= launch && t < arrive else { return nil }
        let angle = tilt + turns * 2 * .pi
        if t < landAt {
            let s = t - launch
            let span = landAt - launch
            let vy = (land.y - from.y - 0.5 * knockGravity * span * span) / span
            return (
                CGPoint(x: lerp(from.x, land.x, s / span), y: from.y + vy * s + 0.5 * knockGravity * s * s),
                lerp(0, angle, s / span)
            )
        }
        if t < leave { return (CGPoint(x: land.x, y: land.y - hop(t - landAt, height: 4)), angle) }
        let u = easeInOut(clamp01((t - leave) / (arrive - leave)))
        return (
            CGPoint(x: lerp(land.x, to.x, u), y: lerp(land.y, to.y, u) - 24 * sin(.pi * u)),
            lerp(angle.truncatingRemainder(dividingBy: 2 * .pi), 0, u)
        )
    }
}

/// Where an icon comes to rest at `x`, on whatever is already lying there at `t`.
func knockRest(_ pieces: [Piece], x: Double, at t: Double) -> CGPoint {
    let under = pieces.filter { $0.settled(t) && abs($0.land.x - x) < 19 }.map {
        MacDock.screenBottom - $0.land.y + 12.5
    }
    return CGPoint(x: x, y: MacDock.screenBottom - (under.max() ?? 0) - 14)
}

/// Every trip, worked out once in the order they land, so each lands on what is already there.
let knockPieces: [Piece] = {
    var pieces: [Piece] = []
    for (i, knock) in knocks.sorted(by: { $0.at + $0.flight < $1.at + $1.flight }).enumerated() {
        let landAt = knock.at + knock.flight
        pieces.append(
            Piece(
                name: knock.app, launch: knock.at, from: knockSlotCentre(knock.app, knock.at - 0.001),
                land: knockRest(pieces, x: knock.landX, at: landAt), landAt: landAt,
                tilt: (hash(i * 31 + 7) - 0.5) * 0.5, turns: -(0.5 + 0.5 * hash(i * 17 + 3)),
                leave: knock.fetch.grab, arrive: knock.fetch.arrive,
                to: knockSlotCentre(knock.app, knock.fetch.arrive)))
    }
    return pieces
}()

/// The trip a knock starts.
func knockPiece(_ k: Int) -> Piece {
    knockPieces.first { $0.launch == knocks[k].at && $0.name == knocks[k].app }!
}

/// One of his swats at an icon: when it hits, where he stands for it (by the window's left edge), and when he is
/// in place for it.
struct KnockSwat {
    let at: Double
    let x: Double
    let ready: Double
}

/// Where he must stand for a left swat to reach a point.
func knockStand(reach x: Double, at t: Double) -> Double {
    // His left swat reaches 7 points left of the window's left edge.
    let (left, right, _) = MacDock.layout(knockWeights(t))
    return min(max(x - 7, left - 62), right - 82)
}

let knockSwats: [KnockSwat] = {
    var swats: [KnockSwat] = []
    for (k, knock) in knocks.enumerated() where !swats.contains(where: { $0.at == knock.at }) {
        let reach = knockPiece(k).from.x + MacDock.icon / 2
        // He is in place for the double before the warning, so the slow lift is all he does.
        let ready = knock.at == KnockCue.double ? KnockCue.warn - 0.1 : knock.at - 0.26
        swats.append(KnockSwat(at: knock.at, x: knockStand(reach: reach, at: knock.at - 0.001), ready: ready))
    }
    swats.append(KnockSwat(at: KnockCue.loopSwat, x: swats[0].x, ready: KnockCue.home))
    return swats.sorted { $0.at < $1.at }
}()

/// Where he is while he plays with the yarn: where the pounce lands, by the window's left edge.
let knockPlayX = 146.0

/// Where the cursor waits at the start and the end, so the loop meets.
let knockCursorHome = CGPoint(x: 185, y: 618)
/// Where you warn him from, beside his face, where you dangle the yarn, and where you go to get it.
let knockWarnPoint = CGPoint(x: 262, y: 690)
let knockDanglePoint = CGPoint(x: 175, y: 630)
let knockOffscreen = CGPoint(x: 430, y: 560)
/// Where the cursor's hand ends up as it throws the yarn.
let knockThrowPoint = CGPoint(x: knockDanglePoint.x - 14, y: knockDanglePoint.y + 16)

/// The cursor at `t`: where it points and how far its button is pressed.
func knockCursor(_ t: Double) -> (point: CGPoint, press: Double) {
    let grip = CGPoint(x: -4, y: -6)
    func held(_ k: Int, _ t: Double) -> CGPoint {
        let piece = knockPiece(k)
        let c = piece.at(t)?.centre ?? knockSlotCentre(piece.name, t)
        return CGPoint(x: c.x + grip.x, y: c.y + grip.y)
    }
    func above(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x, y: p.y - 14) }
    func move(_ a: CGPoint, _ b: CGPoint, _ from: Double, _ to: Double) -> CGPoint {
        lerp(a, b, easeInOut(clamp01((t - from) / (to - from))))
    }
    // Each fetch, by its knock, and when it sets off for the icon on the floor from where it last was. After the
    // throw, the fetches start from where it let go of the yarn.
    let fetches: [(k: Int, setOff: Double)] = [(0, 0.4), (1, 3.4), (2, 4.75), (4, 14.5), (3, 15.85)]
    var point = knockCursorHome
    var press = 0.0
    var last = knockCursorHome
    for (k, setOff) in fetches where t >= setOff {
        let fetch = knocks[k].fetch
        if k == 4 { last = knockThrowPoint }
        if t < fetch.grab {
            point = move(last, held(k, fetch.grab), setOff, fetch.grab)
        } else if t < fetch.arrive {
            point = held(k, t)
            press = 1
        } else {
            point = move(held(k, fetch.arrive), above(held(k, fetch.arrive)), fetch.arrive, fetch.arrive + 0.3)
        }
        last = above(held(k, fetch.arrive))
    }
    if t >= 5.85 && t < KnockCue.drop {
        point = move(last, knockWarnPoint, 5.85, KnockCue.warn)
        if t >= KnockCue.warn && t < 6.8 {
            // The wagging finger.
            point.x += 10 * sin(2 * .pi * (t - KnockCue.warn) / 0.5)
        }
        if t >= 6.8 { point.y += 1.2 * sin(t * 40) }
        if t >= KnockCue.leave {
            point = lerp(knockWarnPoint, knockOffscreen, easeIn(clamp01((t - KnockCue.leave) / 0.8)))
        }
        if t >= KnockCue.yarnIn { point = move(knockOffscreen, knockDanglePoint, KnockCue.yarnIn, KnockCue.dangle) }
        if t >= KnockCue.sway && t < KnockCue.hush {
            // Swinging the yarn on the beat, 2 swings, back in the middle for the hush.
            point.x += 16 * sin(2 * .pi * (t - KnockCue.sway))
        }
    }
    if t >= KnockCue.drop && t < 14.5 {
        point = move(knockDanglePoint, knockThrowPoint, KnockCue.drop, KnockCue.drop + 0.12)
    }
    if t >= 17.2 { point = move(last, knockCursorHome, KnockCue.walk, KnockCue.home) }
    // Jolted by the knocks right beside it.
    for jolt in [2.5, 3.0, KnockCue.double] where t >= jolt && t < jolt + 0.4 {
        point.x += 7 * exp(-(t - jolt) * 10) * sin((t - jolt) * 70)
    }
    return (point, press)
}

/// How far below the cursor the yarn hangs, and where the yarn's middle sits on the Dock when it is down.
let knockThread = 66.0
let knockYarnRest = MacDock.top - spritePixel - 20

/// The ball of yarn's centre at `t`, and how far it has turned, or nil when it is out of the picture.
func knockYarn(_ t: Double) -> (centre: CGPoint, turn: Int)? {
    let landing = CGPoint(x: knockPlayX + 4, y: knockYarnRest)
    if t < KnockCue.yarnIn { return nil }
    if t < KnockCue.drop {
        let hand = knockCursor(t).point
        // It swings a little behind the hand.
        var lag = 0.0
        if t >= KnockCue.sway && t < KnockCue.hush { lag = -5 * cos(2 * .pi * (t - KnockCue.sway)) }
        return (CGPoint(x: hand.x + lag, y: hand.y + knockThread), 0)
    }
    let release = CGPoint(x: knockDanglePoint.x, y: knockDanglePoint.y + knockThread)
    let landAt = KnockCue.drop + KnockCue.pounce
    if t < landAt {
        let s = t - KnockCue.drop
        let span = KnockCue.pounce
        let vy = (landing.y - release.y - 800 * span * span) / span
        return (CGPoint(x: lerp(release.x, landing.x, s / span), y: release.y + vy * s + 800 * s * s), Int(s * 20))
    }
    // Batted up on each beat, falling back to his paw.
    for hit in KnockCue.juggles where t >= hit && t < hit + 0.44 {
        let s = t - hit
        return (CGPoint(x: landing.x, y: landing.y - (352 * s - 800 * s * s)), Int(t * 14))
    }
    if t >= KnockCue.away {
        let s = t - KnockCue.away
        let c = CGPoint(x: landing.x - 520 * s, y: landing.y - 480 * s + 800 * s * s)
        return c.x < -40 || c.y > 900 ? nil : (c, Int(t * 18))
    }
    return (CGPoint(x: landing.x, y: landing.y - hop(t - landAt, height: 6)), 0)
}

/// Where he is at `t`, and his pose.
func knockCat(_ t: Double) -> (x: Double, pose: Pose) {
    let next = knockSwats.first { $0.at + 0.15 > t } ?? knockSwats.last!
    let previous = knockSwats.last { $0.at + 0.15 <= t } ?? knockSwats.first!
    var x = previous.x
    var pose = Pose(eyes: .gaze(-1, 1))
    // A quick hop into place for the next swat.
    let hopFrom = max(next.ready - 0.3, previous.at + 0.15)
    if t >= hopFrom {
        let u = clamp01((t - hopFrom) / max(next.ready - hopFrom, 0.01))
        x = lerp(previous.x, next.x, easeInOut(u))
        if u < 1 && abs(next.x - previous.x) > 2 { pose.lift = (sin(.pi * u) * 4).rounded() }
    }
    let cursor = knockCursor(t).point
    let yarn = knockYarn(t)?.centre
    func look(at p: CGPoint) -> Eyes { .gaze(p.x > x + 64 ? 1 : -1, p.y > MacDock.top - 30 ? 1 : p.y < 680 ? -1 : 0) }
    // Watching the cursor put things back, innocently.
    for (from, to) in [(0.9, 1.9), (3.9, 5.8)] where t >= from && t < to { pose.eyes = look(at: cursor) }
    // Eye contact with the camera.
    for (from, to) in [(1.9, 2.2), (KnockCue.warn, KnockCue.lift)] where t >= from && t < to { pose.eyes = .gaze(0, 0) }
    // The yarn: he watches you go and come back with it, crouches and wiggles, then holds still in the hush.
    if t >= KnockCue.double + 0.15 && t < KnockCue.loopSwat - 0.26 {
        x = knockSwats.first { $0.at == KnockCue.double }!.x
        pose = Pose(eyes: look(at: yarn ?? cursor))
        if t >= KnockCue.wiggle && t < KnockCue.drop {
            let frame = t < KnockCue.hush ? Int((t - KnockCue.wiggle) / 0.125) % 2 : 0
            pose = Pose(animation: "crouch", frame: frame)
            // The bum wiggle.
            if t < KnockCue.hush { pose.offsetX = Int((t - KnockCue.wiggle) / 0.125) % 2 }
        }
        if t >= KnockCue.drop {
            // The pounce, to the left.
            let u = clamp01((t - KnockCue.drop) / KnockCue.pounce)
            x = lerp(x, knockPlayX, u)
            pose = Pose(animation: "leap", flipped: true, lift: (sin(.pi * u) * 6).rounded())
        }
        if t >= KnockCue.drop + KnockCue.pounce {
            x = knockPlayX
            pose = Pose(eyes: .gaze(-1, yarn.map { $0.y < knockYarnRest - 20 } == true ? -1 : 1))
        }
        if t >= KnockCue.walk {
            // Bored of it: back to the first icon.
            let u = clamp01((t - KnockCue.walk) / (KnockCue.home - KnockCue.walk))
            x = lerp(knockPlayX, next.x, u)
            pose = u < 1 ? Pose(animation: "walk", frame: Int(t / 0.08) % 4) : Pose(eyes: .gaze(0, 0))
        }
    }
    // The slow lift before the double, the crouch before the loop, then the swats.
    if t >= KnockCue.lift && t < KnockCue.double - swatHitsAfter {
        pose = Pose(animation: "swat-left", frame: t < 7.3 ? 0 : 1)
    }
    if t >= KnockCue.loopSwat - 0.45 && t < KnockCue.loopSwat - 0.21 {
        let frame = Int((t - KnockCue.loopSwat) / 0.08) % 2 == 0 ? 0 : 1
        pose = Pose(animation: "crouch", frame: frame)
    }
    for at in knockSwats.map(\.at) + KnockCue.juggles + [KnockCue.away] {
        if let frame = clipFrame(swatClip.0, swatClip.1, t - at + swatHitsAfter) {
            pose = Pose(animation: "swat-left", frame: frame)
        }
    }
    return (x, pose)
}

/// How far in the camera is, and where it looks, wide enough for him and the icons on the floor.
let knockZoom = 1.5
func knockCameraX(_ t: Double) -> Double {
    // It follows his recent position, so it drifts with him rather than jumping on each hop.
    let samples = (0...8).map { knockCat(t - 0.35 * Double($0) / 8).x }
    let halfWidth = MacDock.centre / knockZoom
    return samples.reduce(0, +) / Double(samples.count) + 140 - halfWidth
}

/// An app's icon, centred on a point and turned by an angle.
func knockIcon(_ name: String, _ at: (centre: CGPoint, angle: Double), ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: at.centre.x, y: at.centre.y)
    ctx.rotate(by: at.angle)
    drawImage(
        sprite("dock-\(name)"),
        in: CGRect(x: -MacDock.icon / 2, y: -MacDock.icon / 2, width: MacDock.icon, height: MacDock.icon), ctx: ctx)
    ctx.restoreGState()
}

func knockScene(_ t: Double) -> Shot {
    var shot = Shot(coat: .ginger)
    let cat = knockCat(t)
    shot.catX = cat.x
    shot.pose = cat.pose
    // It reaches below the screenshot so the icons on the floor clear TikTok's caption.
    shot.camera = Camera(x: knockCameraX(t), zoom: knockZoom, below: 200, middle: 703)
    if t >= KnockCue.warn && t < KnockCue.double - 0.05 {
        // A slow push in on the warning and the lift, cut back to wide for the swat.
        let u = easeInOut(clamp01((t - KnockCue.warn) / (KnockCue.double - 0.05 - KnockCue.warn)))
        shot.camera = Camera(
            x: lerp(shot.camera.x, cat.x + 64, u), zoom: lerp(knockZoom, 2.4, u), below: 200,
            middle: lerp(703, 718, u))
    }
    let weights = knockWeights(t)
    let away = Set(MacDock.apps.filter { knockSlot($0, t).away })
    let lift = Dictionary(uniqueKeysWithValues: MacDock.apps.map { ($0, knockSlot($0, t).lift) })
    let cursor = knockCursor(t)
    // Icons lying on the floor go behind the Dock, which macOS keeps on top. Icons in the air go in front.
    func pieces(settled: Bool, ctx: CGContext) {
        for piece in knockPieces {
            for when in piece.launch < 0 ? [t, t - duration] : [t] where piece.settled(when) == settled {
                if let at = piece.at(when) { knockIcon(piece.name, at, ctx: ctx) }
            }
        }
    }
    shot.layers.append(
        Drawing(depth: .desktop) { ctx in
            MacDock.drawGround(ctx: ctx)
            ctx.interpolationQuality = .high
            pieces(settled: true, ctx: ctx)
            MacDock.draw(weights: weights, hidden: away, lift: lift, tilt: [:], ctx: ctx)
        })
    shot.draw(.front) { ctx in
        ctx.interpolationQuality = .high
        pieces(settled: false, ctx: ctx)
        if let yarn = knockYarn(t) {
            if t < KnockCue.drop {
                // The thread up to the cursor.
                ctx.setStrokeColor(CGColor(gray: 0.15, alpha: 0.8))
                ctx.setLineWidth(1.2)
                ctx.move(to: cursor.point)
                ctx.addLine(to: CGPoint(x: yarn.centre.x, y: yarn.centre.y - 16))
                ctx.strokePath()
            }
            drawSprite(
                "toy-yarn-\(((yarn.turn % 4) + 4) % 4)", x: yarn.centre.x - 20, y: yarn.centre.y - 20, ctx: ctx)
        }
        ctx.saveGState()
        ctx.translateBy(x: cursor.point.x, y: cursor.point.y)
        ctx.scaleBy(x: 1.4, y: 1.4)
        drawCursor(at: .zero, press: cursor.press, ctx: ctx)
        ctx.restoreGState()
    }
    // A jolt on every hit, bigger for the double, and the pounce landing on the drop.
    for swat in knockSwats {
        let big = swat.at == KnockCue.double ? 12.0 : 5
        shot.shake += shake(t, swat.at, big)
        shot.camera.zoom += punch(t, swat.at, big > 10 ? 0.06 : 0.02)
    }
    shot.shake += shake(t, KnockCue.drop + KnockCue.pounce, 16)
    shot.camera.zoom += punch(t, KnockCue.drop, 0.06)
    return shot
}

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The knock video's sound effects.
    func knock() {
        // Each swat, each icon popping out of the Dock and landing, and the cursor putting it back.
        var swiped: Set<Double> = []
        for (i, knock) in knocks.enumerated() {
            for at in knock.at < 0 ? [knock.at + duration] : [knock.at] {
                if !swiped.contains(at) { swipe(at - 0.08, gain: 0.5) }
                swiped.insert(at)
                pop(at, 1.3 + 0.05 * Double(i % 4))
            }
            thud(knock.at + knock.flight, gain: 0.45)
            click(knock.fetch.grab)
            pop(knock.fetch.arrive, 1.8)
        }
        // The yarn: thrown, the pounce and its landing, each bat up, and the last one sending it away.
        whoosh(KnockCue.drop, length: KnockCue.pounce, gain: 0.3)
        swipe(KnockCue.drop, gain: 0.5)
        thud(KnockCue.drop + KnockCue.pounce, gain: 0.6)
        for hit in KnockCue.juggles {
            swipe(hit - 0.08, gain: 0.3)
            pop(hit, 0.8)
        }
        swipe(KnockCue.away - 0.08, gain: 0.5)
        whoosh(KnockCue.away, length: 0.5, gain: 0.25)
    }
}

#endif
