// The replay video, made 2026-12-06: the swat is too fast to see, so it gets a sports-style instant replay.
// The old cat swats a cursor out of reach and misses by a mile, frozen with a line measuring the gap. Then
// the new swat in slow motion from two angles, with telestrator lines and ghosts of each pose, freezing on the
// raised paw before the drop, where the paw meets the cursor. Back at full speed, the last swat winds up into
// the first frame.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. The old swat's sprites come from stages/replay.py, and the thud from
// 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// A sports-style instant replay of the swat: the old cat misses by a mile, then the new swat in slow motion, from
/// two angles, until the paw meets the cursor on the drop.
struct ReplayVideo: Video {
    let name = "replay"
    #if PICTURE
    func scene(_ t: Double) -> Shot { replayScene(t) }
    var captions: [(Double, String)] { replayCaptions }
    var pixelCaptions: PixelCaptions? { replayPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.replay() }
    #endif
}

/// When things happen in the replay video.
enum ReplayCue {
    /// The paw hits on these, at full speed.
    static let hookHits = [0.0, 1.5]
    /// The REPLAY badge comes in, on the old cat.
    static let replay = 2.0
    /// The old swat at quarter speed. Its paw comes down at `oldHit`, where the replay pauses.
    static let oldSlow = 4.0
    static let oldHit = 3.0
    static let oldStart = oldHit - 0.21 * oldSlow
    static let oldResume = 4.5
    /// The new cat, angle one: an eighth of full speed up to the raised paw, where it pauses.
    static let rebuilt = 6.0
    static let newSlow = 8.0
    static let angleOneStart = 6.5
    static let pawPath = 7.3
    static let pawCircle = 8.3
    /// Angle two, close on the paw and the cursor.
    static let angleTwo = 10.0
    static let angleTwoStart = 10.25
    static let prediction = 11.5
    static let checking = Music.breakdown
    /// The paw meets the cursor, and holds there a moment before the swat plays on.
    static let contact = Music.drop
    static let hitStop = 0.25
    static let payoff = 14.5
    /// Back at full speed: left, right, then the swat that winds up into frame 0.
    static let payoffHits = [15.5, 17.0]
    static let question = 16.0
}

// MARK: - Picture

#if PICTURE

/// How far the cat moves towards the cursor in each swat frame, in points, as `swatLunge` in the app's
/// CatTuning.swift.
let replayLunge = [-4.0, -4, 8, 8, 0]
/// The old swat timing, before it was retimed.
let oldSwatClip = ([0, 1, 2, 3, 4], [0.14, 0.07, 0.07, 0.16, 0.12])

/// Where the cursor waits for each swat, in screen points, y pointing down. Beside the face, where the paw
/// lands, and for the old cat 110 points out, inside its old swat zone but past its paw.
enum ReplaySpot {
    static let face = CGPoint(x: home + faceOffset.x, y: ground + faceOffset.y)
    static let right = CGPoint(x: face.x + 56, y: 690)
    static let left = CGPoint(x: face.x - 56, y: 690)
    static let old = CGPoint(x: face.x + 110, y: 690)
    static let away = CGPoint(x: 430, y: 600)
}

/// A cursor that keeps moving a little, as a cat only swats a moving one. `speed` slows it for the replays.
func jiggle(_ point: CGPoint, _ t: Double, speed: Double = 1) -> CGPoint {
    let phase = 2 * .pi * 10 * t * speed
    return CGPoint(x: point.x + 2 * sin(phase), y: point.y + 1.5 * cos(phase * 0.5))
}

/// The cursor's path after the drop: to the left for one swat, back for the next, off to the side, then
/// back in for the swat that frame 0 is the middle of.
let payoffCursor = [
    Key(ReplayCue.payoff, ReplaySpot.right.x, ReplaySpot.right.y),
    Key(15.0, ReplaySpot.right.x, ReplaySpot.right.y),
    Key(15.25, ReplaySpot.left.x, ReplaySpot.left.y, easeOut),
    Key(16.5, ReplaySpot.left.x, ReplaySpot.left.y),
    Key(16.75, ReplaySpot.right.x, ReplaySpot.right.y, easeOut),
    Key(17.6, ReplaySpot.right.x, ReplaySpot.right.y),
    Key(18.6, ReplaySpot.away.x, ReplaySpot.away.y),
    Key(19.5, ReplaySpot.away.x - 10, ReplaySpot.away.y + 6),
    Key(19.75, ReplaySpot.right.x, ReplaySpot.right.y, easeOut),
]

/// A swat's frame `t` seconds into it, for a swat whose paw hits at `hit`. A hit stop holds the strike frame.
func replaySwatFrame(_ t: Double, hit: Double, hitStop: Double = 0) -> Int? {
    var u = t - hit
    if u >= 0 { u = max(0, u - hitStop) }
    // The frame times add up to a hair over swatHitsAfter, which would show the wind-up on the hit.
    return clipFrame(swatClip.0, swatClip.1, u + swatHitsAfter + 1e-9)
}

/// The cat in a swat frame or sitting, with the lunge applied, swatting towards `cursor`.
func swattingCat(frame: Int?, right: Bool, cursor: CGPoint) -> (pose: Pose, x: Double) {
    guard let frame else { return (Pose(eyes: eyes(lookingAt: cursor, catX: home)), home) }
    return (
        Pose(animation: right ? "swat-right" : "swat-left", frame: frame), home + replayLunge[frame] * (right ? 1 : -1)
    )
}

/// A point on the cat's 32-pixel frame, in screen points, for a cat `lunge` points from home.
func onCat(_ x: Double, _ y: Double, lunge: Double = 0) -> CGPoint {
    CGPoint(x: home + lunge + x * spritePixel, y: ground - 32 * spritePixel + y * spritePixel)
}

// MARK: Telestrator

let telestratorYellow = CGColor(srgbRed: 1, green: 0.86, blue: 0.12, alpha: 1)

/// Points along a quadratic curve.
func curve(_ a: CGPoint, _ control: CGPoint, _ b: CGPoint, steps: Int = 24) -> [CGPoint] {
    (0...steps).map { i in
        let u = Double(i) / Double(steps)
        return lerp(lerp(a, control, u), lerp(control, b, u), u)
    }
}

/// The part of a line drawn `progress` of the way along it.
func partOf(_ points: [CGPoint], _ progress: Double) -> [CGPoint] {
    let lengths = zip(points, points.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
    var left = lengths.reduce(0, +) * clamp01(progress)
    var out = [points[0]]
    for (i, length) in lengths.enumerated() {
        if left >= length {
            out.append(points[i + 1])
            left -= length
        } else {
            out.append(lerp(points[i], points[i + 1], length > 0 ? left / length : 0))
            break
        }
    }
    return out
}

/// A telestrator line, as a sports replay draws over the picture: yellow with a dark edge, drawing itself on.
func drawTelestrator(_ points: [CGPoint], age: Double, over: Double = 0.4, dashed: Bool = false, ctx: CGContext) {
    guard age >= 0, points.count > 1 else { return }
    let drawn = partOf(points, easeOut(clamp01(age / over)))
    ctx.saveGState()
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    if dashed { ctx.setLineDash(phase: 0, lengths: [6, 6]) }
    for (colour, lineWidth) in [(pixelPlum, 5.0), (telestratorYellow, 2.6)] {
        ctx.setStrokeColor(colour)
        ctx.setLineWidth(lineWidth)
        ctx.addLines(between: drawn)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

/// A wobbly telestrator ring round a point, drawing itself on.
func drawTelestratorRing(round centre: CGPoint, radius: Double, age: Double, ctx: CGContext) {
    let points = (0...40).map { i -> CGPoint in
        let a = -Double.pi / 2 + 2.15 * .pi * Double(i) / 40
        let r = radius * (1 + 0.06 * sin(Double(i) * 0.9))
        return CGPoint(x: centre.x + r * cos(a), y: centre.y + r * sin(a))
    }
    drawTelestrator(points, age: age, over: 0.35, ctx: ctx)
}

/// A measuring line with an end stop at each end, for the gap between the old paw and the cursor.
func drawMeasure(from a: CGPoint, to b: CGPoint, age: Double, ctx: CGContext) {
    guard age >= 0 else { return }
    drawTelestrator([a, b], age: age, over: 0.3, ctx: ctx)
    let end = lerp(a, b, easeOut(clamp01(age / 0.3)))
    for p in [a, end] { drawTelestrator([CGPoint(x: p.x, y: p.y - 7), CGPoint(x: p.x, y: p.y + 7)], age: 1, ctx: ctx) }
}

/// Faded copies of the poses the cat has been through, behind it, so a slow move shows its whole path.
func drawGhosts(_ ghosts: [(pose: Pose, x: Double, alpha: Double)], t: Double, ctx: CGContext) {
    for ghost in ghosts {
        ctx.saveGState()
        ctx.setAlpha(ghost.alpha)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawCat(coat: .ginger, catX: ghost.x, pose: ghost.pose, t: t, ctx: ctx)
        ctx.endTransparencyLayer()
        ctx.restoreGState()
    }
}

// MARK: Broadcast look

let replayRed = CGColor(srgbRed: 0.86, green: 0.12, blue: 0.14, alpha: 1)

/// The REPLAY badge in the top corner, with a red light that blinks on the beat, and faster in the hush.
func drawReplayBadge(_ t: Double, ctx: CGContext) {
    let age = t - ReplayCue.replay
    guard age >= 0 else { return }
    let px = 6.0
    let text = "REPLAY"
    let box = CGRect(x: 56, y: 186, width: pixelTextWidth(text, px: px) + 10 * px + 34, height: 7 * px + 30)
    let scale = age < 0.15 ? lerp(0.4, 1, easeOutBack(age / 0.15)) : 1
    ctx.saveGState()
    ctx.translateBy(x: box.midX, y: box.midY)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -box.midX, y: -box.midY)
    ctx.setFillColor(pixelPlum)
    ctx.addPath(pixelBoxPath(box.insetBy(dx: -6, dy: -6), step: 6))
    ctx.fillPath()
    ctx.setFillColor(pixelCream)
    ctx.addPath(pixelBoxPath(box, step: 6))
    ctx.fillPath()
    let blink = t >= ReplayCue.checking ? 0.125 : 0.5
    if (t / blink).truncatingRemainder(dividingBy: 2) < 1 {
        ctx.setFillColor(replayRed)
        ctx.fill(CGRect(x: box.minX + 17, y: box.midY - 2 * px, width: 4 * px, height: 4 * px))
    }
    drawPixelText(text, at: CGPoint(x: box.minX + 17 + 6 * px, y: box.minY + 15), px: px, colour: pixelPlum, ctx: ctx)
    ctx.restoreGState()
}

/// Faint scan lines and a cool tint over the replays, as a broadcast replay looks.
func drawBroadcast(_ t: Double, ctx: CGContext) {
    ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.16, blue: 0.32, alpha: 0.1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.07))
    var y = 0.0
    while y < height {
        ctx.fill(CGRect(x: 0, y: y, width: width, height: 3))
        y += 8
    }
    drawReplayBadge(t, ctx: ctx)
}

// MARK: Scenes

/// 0 to 2 s. Full-speed swats at a cursor beside him, too fast to follow.
func replayHook(_ t: Double) -> Shot {
    var shot = Shot()
    let cursor = jiggle(ReplaySpot.right, t)
    let frame = ReplayCue.hookHits.lazy.compactMap { replaySwatFrame(t, hit: $0) }.first
    (shot.pose, shot.catX) = swattingCat(frame: frame, right: true, cursor: cursor)
    shot.cursor = cursor
    shot.camera = opening
    for hit in ReplayCue.hookHits {
        shot.camera.zoom += punch(t, hit, 0.12)
        shot.shake += shake(t, hit, 20)
    }
    return shot
}

/// 2 to 6 s. The old cat, in the old art, swats at a cursor its paw cannot reach. The replay pauses as the
/// paw comes down, while a line measures the gap, then plays on.
func replayOld(_ t: Double) -> Shot {
    var shot = Shot()
    let paused = t >= ReplayCue.oldHit && t < ReplayCue.oldResume
    let replayTime = paused ? ReplayCue.oldHit : t < ReplayCue.oldHit ? t : t - (ReplayCue.oldResume - ReplayCue.oldHit)
    let cursor = jiggle(ReplaySpot.old, paused ? ReplayCue.oldHit : t, speed: 1 / ReplayCue.oldSlow)
    if let frame = clipFrame(oldSwatClip.0, oldSwatClip.1, (replayTime - ReplayCue.oldStart) / ReplayCue.oldSlow + 1e-9)
    {
        shot.pose = Pose(animation: "swat-right", sprite: "cat-oldswat-right-\(frame)")
    } else {
        shot.pose = Pose(eyes: .named("hunting"))
    }
    shot.cursor = cursor
    shot.camera = Camera(x: (ReplaySpot.face.x + ReplaySpot.old.x) / 2 - 10, zoom: 2.2, feet: 1450, below: 30)
    shot.camera.zoom += punch(t, ReplayCue.replay, 0.1) + punch(t, ReplayCue.oldHit, 0.08)
    shot.flash = t >= ReplayCue.replay ? 0.3 * exp(-(t - ReplayCue.replay) * 12) : 0
    // The old paw's tip, 28 sprite pixels across with its claws, and the cursor's tip.
    let pawTip = onCat(30.6, 19)
    let gapAge = t - ReplayCue.oldHit - 0.1
    shot.draw(.front) { ctx in
        drawMeasure(
            from: CGPoint(x: pawTip.x, y: ReplaySpot.old.y + 10),
            to: CGPoint(x: ReplaySpot.old.x - 2, y: ReplaySpot.old.y + 10),
            age: gapAge, ctx: ctx)
    }
    shot.draw(.screen) { ctx in drawBroadcast(t, ctx: ctx) }
    return shot
}

/// The new swat up to the raised paw, `slow` times slower than full speed from `start`, where it pauses.
func newWindUp(_ t: Double, start: Double) -> Int? {
    guard t >= start else { return nil }
    return min(1, clipFrame(swatClip.0, swatClip.1, (t - start) / ReplayCue.newSlow) ?? 1)
}

/// 6 to 10 s. Angle one: the new cat sinks and rears up at an eighth of full speed, ghosts of each pose left
/// behind. A line traces the paw's path up, and a ring goes round the raised paw.
func replayAngleOne(_ t: Double) -> Shot {
    var shot = Shot()
    let cursor = jiggle(ReplaySpot.right, t, speed: 1 / ReplayCue.newSlow)
    let frame = newWindUp(t, start: ReplayCue.angleOneStart)
    (shot.pose, shot.catX) = swattingCat(frame: frame, right: true, cursor: cursor)
    shot.cursor = cursor
    shot.camera = Camera(
        x: ReplaySpot.face.x + 22, zoom: ramp(t, ReplayCue.rebuilt, ReplayCue.angleTwo, 2.9, 3.2), feet: 1500, below: 30
    )
    shot.camera.zoom += punch(t, ReplayCue.rebuilt, 0.1)
    shot.flash = 0.3 * exp(-(t - ReplayCue.rebuilt) * 12)
    let sitting = Pose(eyes: .named("hunting"))
    var ghosts: [(pose: Pose, x: Double, alpha: Double)] = []
    if let frame {
        ghosts.append((sitting, home, 0.22))
        if frame == 1 { ghosts.append((Pose(animation: "swat-right", frame: 0), home + replayLunge[0], 0.32)) }
    }
    shot.draw(.desktop) { ctx in drawGhosts(ghosts, t: t, ctx: ctx) }
    // From the paw at rest, up and out to where it is raised.
    let lunge = replayLunge[1]
    let raised = onCat(27.4, 6.4, lunge: lunge)
    let path = curve(onCat(17.7, 28.6), onCat(26, 20, lunge: lunge), raised)
    shot.draw(.front) { ctx in
        drawTelestrator(path, age: t - ReplayCue.pawPath, over: 0.7, ctx: ctx)
        drawTelestratorRing(round: raised, radius: 13, age: t - ReplayCue.pawCircle, ctx: ctx)
    }
    shot.draw(.screen) { ctx in drawBroadcast(t, ctx: ctx) }
    return shot
}

/// The camera close on the paw and the cursor, creeping in towards the drop.
func angleTwoCamera(_ t: Double) -> Camera {
    var camera = Camera(x: ReplaySpot.right.x - 4, zoom: 3.6)
    camera.middle = 676
    camera.zoom = ramp(t, ReplayCue.angleTwo, ReplayCue.contact, 3.6, 4.4, { $0 })
    return camera
}

/// 10 to 14 s. Angle two, close on the paw and the cursor. He rears up again, a dotted line shows where the
/// paw is going, then everything freezes in the hush before the drop.
func replayAngleTwo(_ t: Double) -> Shot {
    var shot = Shot()
    let frozen = t >= ReplayCue.checking
    let cursor =
        frozen
        ? jiggle(ReplaySpot.right, ReplayCue.checking, speed: 1 / ReplayCue.newSlow)
        : jiggle(ReplaySpot.right, t, speed: 1 / ReplayCue.newSlow)
    let frame = newWindUp(t, start: ReplayCue.angleTwoStart)
    (shot.pose, shot.catX) = swattingCat(frame: frame, right: true, cursor: cursor)
    shot.cursor = cursor
    shot.camera = angleTwoCamera(t)
    shot.camera.zoom += punch(t, ReplayCue.angleTwo, 0.1)
    shot.flash = 0.3 * exp(-(t - ReplayCue.angleTwo) * 12)
    shot.night = 0.4 * clamp01((t - ReplayCue.checking) / 0.3)
    shot.shake = ramp(t, ReplayCue.checking, ReplayCue.contact, 0, 6, easeIn)
    let lunge = replayLunge[1]
    let prediction = curve(
        onCat(27.4, 6.4, lunge: lunge), onCat(33, 12, lunge: lunge),
        CGPoint(x: ReplaySpot.right.x + 4, y: ReplaySpot.right.y + 6))
    shot.draw(.front) { ctx in
        drawTelestrator(prediction, age: t - ReplayCue.prediction, over: 0.8, dashed: true, ctx: ctx)
    }
    shot.draw(.screen) { ctx in drawBroadcast(t, ctx: ctx) }
    return shot
}

/// The burst where the paw meets the cursor.
let contactBurst = Confetti(at: CGPoint(x: ReplaySpot.right.x + 4, y: ReplaySpot.right.y + 8), age: 0, seed: 7)

/// 14 to 14.5 s. The drop: the paw meets the cursor and holds there a moment.
func replayContact(_ t: Double) -> Shot {
    var shot = Shot()
    let cursor = ReplaySpot.right
    let frame = replaySwatFrame(t, hit: ReplayCue.contact, hitStop: ReplayCue.hitStop)
    (shot.pose, shot.catX) = swattingCat(frame: frame, right: true, cursor: cursor)
    shot.cursor = cursor
    shot.cursorPress = clamp01(1 - (t - ReplayCue.contact) / 0.15)
    shot.camera = angleTwoCamera(ReplayCue.contact)
    let since = t - ReplayCue.contact
    shot.camera.zoom += punch(t, ReplayCue.contact, 0.25)
    shot.shake = shake(t, ReplayCue.contact, 26)
    shot.flash = 0.7 * exp(-since * 8)
    shot.night = 0.4 * (1 - clamp01(since / 0.15))
    shot.add(Confetti(at: contactBurst.at, age: since, seed: contactBurst.seed))
    return shot
}

/// 14.5 to 20 s. Back at full speed on the Dock: a swat each way as the cursor crosses over, then it drifts off,
/// and darts back in for the swat that frame 0 is the middle of.
func replayPayoff(_ t: Double) -> Shot {
    var shot = Shot()
    let cursor = jiggle(path(payoffCursor, t), t)
    shot.cursor = cursor
    let swats: [(hit: Double, right: Bool, hitStop: Double)] = [
        (ReplayCue.contact, true, ReplayCue.hitStop), (ReplayCue.payoffHits[0], false, 0),
        (ReplayCue.payoffHits[1], true, 0), (duration, true, 0),
    ]
    let swat = swats.lazy.compactMap { s in replaySwatFrame(t, hit: s.hit, hitStop: s.hitStop).map { ($0, s.right) } }
        .first
    (shot.pose, shot.catX) = swattingCat(frame: swat?.0, right: swat?.1 ?? true, cursor: cursor)
    shot.camera = opening
    shot.camera.zoom += punch(t, ReplayCue.payoff, 0.08)
    for hit in ReplayCue.payoffHits {
        shot.camera.zoom += punch(t, hit, 0.1)
        shot.shake += shake(t, hit, 16)
    }
    shot.add(Confetti(at: contactBurst.at, age: t - ReplayCue.contact, seed: contactBurst.seed))
    return shot
}

func replayScene(_ t: Double) -> Shot {
    switch t {
    case ..<ReplayCue.replay: replayHook(t)
    case ..<ReplayCue.rebuilt: replayOld(t)
    case ..<ReplayCue.angleTwo: replayAngleOne(t)
    case ..<ReplayCue.contact: replayAngleTwo(t)
    case ..<ReplayCue.payoff: replayContact(t)
    default: replayPayoff(t)
    }
}

// Few words, each held 2 seconds or more.
let replayCaptions: [(Double, String)] = [
    (0.0, "did he even\n*touch* it?"),
    (ReplayCue.replay, "before:\n*not even close*"),
    (ReplayCue.rebuilt, "so I rebuilt\nthe *swing*"),
    (ReplayCue.checking, "did he\n*touch* it?"),
    (ReplayCue.contact, "*CONTACT*"),
    (ReplayCue.question, "what else\nshould I *fix*?"),
]

let replayPixelCaptions = PixelCaptions(
    replayCaptions,
    hits: [
        (0, true), (ReplayCue.replay, true), (ReplayCue.oldHit, false), (ReplayCue.rebuilt, true),
        (ReplayCue.angleTwo, false), (ReplayCue.contact, true),
    ]
        + (ReplayCue.hookHits.dropFirst() + ReplayCue.payoffHits).map { ($0, false) },
    impacts: [ReplayCue.contact], style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// A swipe slowed down, as a replay plays it: lower, longer and smeared out.
    func slowSwipe(_ at: Double, gain: Double = 1) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at - 0.12, length: 0.6, gain: 0.6 * gain) { u in
            filter(noise.next(), cutoff: 2200 * exp(-u * 5) + 200) * min(1, u * 20) * exp(-u * 5)
        }
        track.add(at: at, length: 0.5, gain: 0.3 * gain, glide(from: 420, to: 70, over: 0.45) >>> { $0 * exp(-$1 * 6) })
    }

    /// The replay video's sound effects.
    func replay() {
        // The hook: a swipe and a hit for each full-speed swat.
        for (i, hit) in ReplayCue.hookHits.enumerated() {
            swipe(hit)
            thud(hit, gain: i == 0 ? 0.6 : 0.45)
        }
        // Into the replay: a click for the badge. The old paw comes down slowly on nothing, and the
        // measuring line ticks out.
        click(ReplayCue.replay)
        pop(ReplayCue.replay, 0.8)
        slowSwipe(ReplayCue.oldHit)
        tick(ReplayCue.oldHit + 0.1, gain: 0.3)
        tick(ReplayCue.oldHit + 0.4, gain: 0.3)
        // The new cat: a click on each cut, and a tick as each telestrator line draws.
        click(ReplayCue.rebuilt)
        pop(ReplayCue.rebuilt, 1.0)
        tick(ReplayCue.pawPath, gain: 0.25)
        tick(ReplayCue.pawCircle, gain: 0.25)
        click(ReplayCue.angleTwo)
        for i in 0..<4 { tick(ReplayCue.prediction + Double(i) * 0.2, gain: 0.18) }
        // The hush: ticks closing in on the drop.
        var at = ReplayCue.checking
        while at < ReplayCue.contact - 0.03 {
            let u = (at - ReplayCue.checking) / (ReplayCue.contact - ReplayCue.checking)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.25 - 0.17 * u
        }
        // Contact: the swipe, a big hit and a sparkle.
        swipe(ReplayCue.contact)
        thud(ReplayCue.contact)
        sparkle(ReplayCue.contact + 0.25)
        // Full speed again.
        for hit in ReplayCue.payoffHits {
            swipe(hit)
            thud(hit, gain: 0.45)
        }
        pop(ReplayCue.question, 1.1)
    }
}

#endif
