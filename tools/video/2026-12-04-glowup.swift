// The glowup video, made 2026-12-04: a deadpan, self-deprecating go at improving the sleeping cat. The old flat
// pose gets picked apart, deleted pixel by pixel, and rebuilt one shape a beat as the new curled-up pose. The
// music drops as if for a huge reveal, and the verdict is "marginally".
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-04-glowup.sh builds them, and draws the old pose and the
// build stages with stages/glowup.py. The thud comes from 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// A deadpan go at improving the sleeping cat: the old pose is picked apart, deleted and rebuilt one shape a
/// beat, and the verdict on the drop is "marginally".
struct GlowupVideo: Video {
    let name = "glowup"
    #if PICTURE
    func scene(_ t: Double) -> Shot { glowupScene(t) }
    var captions: [(Double, String)] { glowupCaptions }
    var pixelCaptions: PixelCaptions? { glowupPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.glowup() }
    #endif
}

/// When things happen in the glowup video.
enum GlowupCue {
    /// A red marker circle slams round the old pose on the first frame.
    static let circle = 0.0
    /// Marker arrows at the head, body and tail.
    static let arrows = [0.5, 1.0, 1.5]
    /// The cat sits up on these beats and slumps back into the old pose on the off-beats, its head shrinking.
    static let sits = [2.0, 3.0]
    static let shrinks = [2.5, 3.5]
    static let cursorIn = 4.0
    /// The cursor drags a selection box round the old pose, then it is deleted and falls apart.
    static let dragFrom = 4.5
    static let dragTo = 5.0
    static let delete = 5.5
    /// The new pose goes on one shape at a time: the body, haunch, paw, head, ears, then the tail.
    static let shapes = [6.0, 6.5, 7.0, 7.5, 8.0, 9.0]
    static let face = 10.0
    /// The finished pose, with its stripes, white chin and tail tip.
    static let coat = 11.0
    static let breathing = 12.0
    /// A breath in or out every 2 beats.
    static let breath = 1.0
    static let drumroll = Music.breakdown
    static let verdict = Music.drop
    /// Every other coat, one a beat, ending back on the ginger.
    static let coats = [15.5, 16.0, 16.5, 17.0, 17.5]
    static let sideBySide = 18.0
    /// The tape rewinds to the old pose, so the loop starts on it.
    static let rewind = 19.5
}

// MARK: - Picture

#if PICTURE

/// The old pose's sprite. Its ground shadow is drawn in, so it takes an animation name with no shadow.
let beforePose = Pose(animation: "drawn", sprite: "cat-before-sleep-0")
let glowupCoats: [Coat] = [.calico, .black, .brownTabby, .sphynx, .ginger]
/// The middle of each new shape, in sprite pixels, where its dust puffs out.
let buildSpots = [(19.0, 18.0), (24.0, 20.0), (16.0, 28.0), (10.0, 17.0), (11.0, 13.0), (4.0, 26.0)]
/// Side by side: the old pose on the left, the new one at home.
let beforeX = 45.0
let sideCamera = Camera(x: (beforeX + 12 + home + 32 * spritePixel) / 2, zoom: 1.7, feet: 1350, below: 30)

/// A point on a cat at `catX`, from sprite pixels.
func spot(_ x: Double, _ y: Double, catX: Double = home) -> CGPoint {
    CGPoint(x: catX + x * spritePixel, y: ground - 32 * spritePixel + y * spritePixel)
}

/// The new pose breathing: in or out every `GlowupCue.breath` seconds from `since`, out first.
func breathFrame(_ t: Double, since: Double) -> Int {
    (Int((t - since) / GlowupCue.breath) + 1) % 2
}

/// A pixel-font tag with a cream box, popping in, `px` points a font pixel.
func drawTag(_ text: String, centre: CGPoint, px: Double = 1, age: Double, ctx: CGContext) {
    guard age >= 0 else { return }
    let pad = 3 * px
    let w = pixelTextWidth(text, px: px) + pad * 2
    let h = 9 * px + pad * 2
    let scale = age < 0.15 ? lerp(0.4, 1, easeOutBack(age / 0.15)) : 1
    ctx.saveGState()
    ctx.translateBy(x: centre.x, y: centre.y)
    ctx.scaleBy(x: scale, y: scale)
    let box = CGRect(x: -w / 2, y: -h / 2, width: w, height: h)
    ctx.setFillColor(pixelPlum)
    ctx.addPath(pixelBoxPath(box, step: px))
    ctx.fillPath()
    ctx.setFillColor(pixelCream)
    ctx.addPath(pixelBoxPath(box.insetBy(dx: px, dy: px), step: px))
    ctx.fillPath()
    drawPixelText(text, at: CGPoint(x: box.minX + pad, y: box.minY + pad), px: px, colour: pixelPlum, ctx: ctx)
    ctx.restoreGState()
}

let marker = CGColor(srgbRed: 0.9, green: 0.12, blue: 0.16, alpha: 0.9)

/// A red marker arrow drawn on from `from` to `to`, with its head landing last.
func drawMarkerArrow(from: CGPoint, to: CGPoint, age: Double, ctx: CGContext) {
    guard age >= 0 else { return }
    let u = easeOut(clamp01(age / 0.12))
    let end = CGPoint(x: lerp(from.x, to.x, u), y: lerp(from.y, to.y, u))
    let angle = atan2(to.y - from.y, to.x - from.x)
    ctx.saveGState()
    ctx.setStrokeColor(marker)
    ctx.setLineWidth(3)
    ctx.setLineCap(.round)
    ctx.move(to: from)
    ctx.addLine(to: end)
    if u >= 1 {
        for side in [-1.0, 1.0] {
            ctx.move(to: to)
            ctx.addLine(to: CGPoint(x: to.x - 9 * cos(angle + side * 0.55), y: to.y - 9 * sin(angle + side * 0.55)))
        }
    }
    ctx.strokePath()
    ctx.restoreGState()
}

/// A wobbly red marker circle round the old pose, slamming in oversized.
func drawMarkerCircle(age: Double, ctx: CGContext) {
    let grow = 1 + 0.12 * exp(-age * 14) * cos(age * 30)
    let centre = spot(17, 25)
    ctx.saveGState()
    ctx.setStrokeColor(marker)
    ctx.setLineWidth(3)
    ctx.setLineCap(.round)
    let path = CGMutablePath()
    // A little over one turn, as a marker drawn in a hurry.
    for i in 0...60 {
        let a = -2.2 + Double(i) / 60 * 2.15 * .pi
        let wobble = 1 + 0.04 * sin(a * 3)
        let p = CGPoint(
            x: centre.x + cos(a) * 74 * grow * wobble, y: centre.y + sin(a) * 34 * grow * wobble - Double(i) * 0.05)
        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
    }
    ctx.addPath(path)
    ctx.strokePath()
    ctx.restoreGState()
}

/// The opaque pixels of a sprite, by sprite-pixel position, for taking it apart. The ground shadow is left out.
func opaquePixels(_ name: String) -> [(x: Int, y: Int, colour: CGColor)] {
    let image = sprite(name)
    let (w, h) = (image.width, image.height)
    var data = [UInt8](repeating: 0, count: w * h * 4)
    data.withUnsafeMutableBytes { bytes in
        let bitmap = CGContext(
            data: bytes.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        bitmap.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    var pixels: [(x: Int, y: Int, colour: CGColor)] = []
    for y in 0..<h {
        for x in 0..<w where data[(y * w + x) * 4 + 3] == 255 {
            let i = (y * w + x) * 4
            let colour = CGColor(
                srgbRed: Double(data[i]) / 255, green: Double(data[i + 1]) / 255, blue: Double(data[i + 2]) / 255,
                alpha: 1)
            pixels.append((x, y, colour))
        }
    }
    return pixels
}

let beforePixels = opaquePixels("cat-before-sleep-0")

/// The old pose falling apart, pixel by pixel from the top down, into a heap that fades away.
func drawCrumble(age: Double, ctx: CGContext) {
    let p = spritePixel
    for (i, pixel) in beforePixels.enumerated() {
        let delay = 0.25 * Double(pixel.y - 16) / 15 + 0.12 * hash(i)
        let u = max(0, age - delay)
        let x = home + Double(pixel.x) * p + (hash(i + 900) - 0.5) * 60 * u
        let fall = 0.5 * 1400 * u * u
        let y = min(ground - 32 * p + Double(pixel.y) * p + fall, ground - p)
        let fade = clamp01((0.5 - (age - 0.3 - 0.2 * hash(i + 77))) / 0.2)
        guard fade > 0 else { continue }
        ctx.setFillColor(pixel.colour.copy(alpha: fade)!)
        ctx.fill(CGRect(x: x, y: y, width: p, height: p))
    }
}

/// The selection box the cursor drags, with marching ants.
func drawSelection(from a: CGPoint, to b: CGPoint, t: Double, ctx: CGContext) {
    let box = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
    ctx.saveGState()
    ctx.setFillColor(CGColor(srgbRed: 0.3, green: 0.55, blue: 1, alpha: 0.15))
    ctx.fill(box)
    ctx.setLineWidth(1.2)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
    ctx.stroke(box)
    ctx.setStrokeColor(CGColor(gray: 0, alpha: 1))
    ctx.setLineDash(phase: t * 24, lengths: [4, 4])
    ctx.stroke(box)
    ctx.restoreGState()
}

/// A few sad bits of confetti that barely leave the cat.
func drawLimpConfetti(age: Double, ctx: CGContext) {
    guard age < 1.2 else { return }
    let from = spot(12, 15)
    for i in 0..<6 {
        let vx = (hash(i + 40) - 0.5) * 70
        let vy = -60 - 40 * hash(i + 50)
        let x = from.x + vx * age
        let y = min(from.y + vy * age + 300 * age * age, ground - spritePixel)
        ctx.setFillColor(confettiColours[i % confettiColours.count].copy(alpha: clamp01((1.2 - age) / 0.3))!)
        ctx.fill(CGRect(x: x, y: y, width: spritePixel, height: spritePixel))
    }
}

/// Rewind lines rolling up the frame, in video pixels.
func drawRewind(age: Double, ctx: CGContext) {
    for i in 0..<5 {
        let y = (Double(videoHeight) * (1 - (age * 3 + Double(i) * 0.2).truncatingRemainder(dividingBy: 1)))
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.25 + 0.2 * hash(i)))
        ctx.fill(CGRect(x: 0, y: y, width: Double(videoWidth), height: 10 + 20 * hash(i + 9)))
    }
}

/// 0 to 2 s. The old pose, circled, with an arrow at each part on the beat.
func roast(_ t: Double) -> Shot {
    var shot = Shot()
    shot.pose = beforePose
    shot.camera = opening
    shot.camera.zoom += punch(t, GlowupCue.circle, 0.12)
    shot.shake = shake(t, GlowupCue.circle, 22)
    // The head, the body and the tail, each from above.
    let arrows = [(spot(6, 6), spot(9, 15)), (spot(22, 7), spot(22, 17)), (spot(33, 12), spot(30, 22))]
    for at in GlowupCue.arrows { shot.camera.zoom += punch(t, at, 0.04) }
    shot.draw(.front) { ctx in
        drawMarkerCircle(age: t - GlowupCue.circle, ctx: ctx)
        for ((from, to), at) in zip(arrows, GlowupCue.arrows) {
            drawMarkerArrow(from: from, to: to, age: t - at, ctx: ctx)
        }
    }
    return shot
}

/// 2 to 4 s. It sits up on the beat and slumps on the off-beat, its head shrinking each time.
func shrinking(_ t: Double) -> Shot {
    var shot = Shot()
    let slumped = GlowupCue.shrinks.last(where: { $0 <= t }) ?? -1
    let sat = GlowupCue.sits.last(where: { $0 <= t }) ?? -1
    if slumped > sat {
        shot.pose = beforePose
        shot.camera.zoom += punch(t, slumped, 0.06)
    } else {
        shot.pose = Pose(eyes: .named("closed"), lift: hop(t - sat, height: 3))
        shot.camera.zoom += punch(t, sat, 0.06)
    }
    return shot
}

/// 4 to 6 s. The cursor drags a box round the old pose, which is deleted and falls apart.
func deleting(_ t: Double) -> Shot {
    var shot = Shot()
    let corner = CGPoint(x: home + 4, y: 680)
    let far = CGPoint(x: home + 126, y: 760)
    shot.cursor = path(
        [
            Key(GlowupCue.cursorIn, 420, 560), Key(GlowupCue.dragFrom, corner.x, corner.y, easeOut),
            Key(GlowupCue.dragTo, far.x, far.y), Key(GlowupCue.delete, far.x, far.y),
            Key(6.0, 430, 600, easeIn),
        ], t)
    clicks([GlowupCue.dragFrom, GlowupCue.dragTo], at: shot.cursor!, t, into: &shot)
    shot.camera.zoom = ramp(t, GlowupCue.cursorIn, GlowupCue.delete, 2.4, 2.2)
    if t < GlowupCue.delete {
        shot.pose = beforePose
        if t >= GlowupCue.dragFrom {
            let end = t < GlowupCue.dragTo ? shot.cursor! : far
            shot.draw(.front) { ctx in drawSelection(from: corner, to: end, t: t, ctx: ctx) }
        }
    } else {
        shot.catHidden = true
        shot.shake = shake(t, GlowupCue.delete, 18)
        shot.flash = 0.3 * exp(-(t - GlowupCue.delete) * 12)
        shot.draw(.front) { ctx in drawCrumble(age: t - GlowupCue.delete, ctx: ctx) }
    }
    return shot
}

/// 6 to 12 s. The new pose goes on one shape a beat, then its face, then its coat.
func rebuilding(_ t: Double) -> Shot {
    var shot = Shot()
    let stage = GlowupCue.shapes.lastIndex(where: { $0 <= t }) ?? 0
    let landed = GlowupCue.shapes[stage]
    shot.pose = Pose(animation: "drawn", sprite: "cat-build-\(stage)")
    shot.camera.zoom = 2.4 + punch(t, landed, 0.07) + ramp(t, GlowupCue.shapes[0], GlowupCue.breathing, 0, 0.25)
    if t < GlowupCue.face {
        shot.add(Dust(at: spot(buildSpots[stage].0, 31.5), age: t - landed, seed: stage))
    } else {
        shot.pose.sprite = "cat-build-6"
        shot.flash = 0.25 * exp(-(t - GlowupCue.face) * 12)
        shot.camera.zoom += punch(t, GlowupCue.face, 0.1)
    }
    if t >= GlowupCue.coat {
        shot.pose = Pose(animation: "sleep")
        shot.flash = 0.25 * exp(-(t - GlowupCue.coat) * 12)
        shot.camera.zoom += punch(t, GlowupCue.coat, 0.1)
    }
    return shot
}

/// 12 to 14 s. It breathes, the Zs come, then the lights go down for the drumroll.
func firstBreath(_ t: Double) -> Shot {
    var shot = Shot()
    let frame = breathFrame(t, since: GlowupCue.breathing)
    shot.pose = Pose(animation: "sleep", frame: frame, effects: ["sleep"], effectsRise: frame)
    shot.effectScale = easeOutBack(clamp01((t - GlowupCue.breathing) / 0.2))
    if t < GlowupCue.drumroll {
        shot.camera.zoom = ramp(t, GlowupCue.breathing, GlowupCue.drumroll, 2.65, 2.75)
    } else {
        shot.night = 0.55
        shot.camera.zoom = ramp(t, GlowupCue.drumroll, GlowupCue.verdict, 2.75, 3.2, easeIn)
        shot.shake = ramp(t, GlowupCue.drumroll, GlowupCue.verdict, 0, 8, easeIn)
    }
    return shot
}

/// 14 to 18 s. The verdict on the drop, with a limp bit of confetti, then every coat on the beat.
func verdict(_ t: Double) -> Shot {
    var shot = Shot()
    let since = t - GlowupCue.verdict
    let frame = breathFrame(t, since: GlowupCue.breathing)
    shot.pose = Pose(animation: "sleep", frame: frame, effects: ["sleep"], effectsRise: frame)
    shot.flash = 0.7 * exp(-since * 8)
    shot.night = 0.55 * (1 - clamp01(since / 0.15))
    shot.shake = shake(t, GlowupCue.verdict, 26)
    shot.camera = opening
    shot.camera.zoom += punch(t, GlowupCue.verdict, 0.2)
    if let swap = GlowupCue.coats.lastIndex(where: { $0 <= t }) {
        shot.coat = glowupCoats[swap]
        shot.flash += 0.2 * exp(-(t - GlowupCue.coats[swap]) * 14)
        shot.camera.zoom += punch(t, GlowupCue.coats[swap], 0.06)
    }
    shot.draw(.front) { ctx in drawLimpConfetti(age: since - 0.15, ctx: ctx) }
    return shot
}

/// 18 to 20 s. Before and after side by side, then a rewind back to the old pose for the loop.
func sideBySide(_ t: Double) -> Shot {
    var shot = Shot()
    if t < GlowupCue.rewind {
        shot.pose = Pose(animation: "sleep", frame: breathFrame(t, since: GlowupCue.breathing))
        shot.add(RowCat(coat: .ginger, x: beforeX, pose: beforePose))
        shot.camera = sideCamera
        shot.camera.zoom += punch(t, GlowupCue.sideBySide, 0.08)
        let labelY = 662.0
        shot.draw(.front) { ctx in
            let at = GlowupCue.sideBySide
            drawTag("before", centre: CGPoint(x: beforeX + 72, y: labelY), px: 1.6, age: t - at, ctx: ctx)
            drawTag("after", centre: CGPoint(x: home + 64, y: labelY), px: 1.6, age: t - at - 0.25, ctx: ctx)
        }
    } else {
        let since = t - GlowupCue.rewind
        let u = clamp01(since / (duration - GlowupCue.rewind))
        shot.pose = beforePose
        shot.camera = Camera(
            x: lerp(sideCamera.x, opening.x, easeInOut(u)), zoom: lerp(sideCamera.zoom, opening.zoom, easeInOut(u)),
            feet: opening.feet, below: opening.below)
        shot.night = 0.25 * (0.5 + 0.5 * sin(since * 70))
        shot.draw(.screen) { ctx in drawRewind(age: since, ctx: ctx) }
    }
    return shot
}

func glowupScene(_ t: Double) -> Shot {
    switch t {
    case ..<GlowupCue.sits[0]: roast(t)
    case ..<GlowupCue.cursorIn: shrinking(t)
    case ..<GlowupCue.shapes[0]: deleting(t)
    case ..<GlowupCue.breathing: rebuilding(t)
    case ..<GlowupCue.verdict: firstBreath(t)
    case ..<GlowupCue.sideBySide: verdict(t)
    default: sideBySide(t)
    }
}

// Few words, each held 2 seconds or more: anything faster is too quick to read.
let glowupCaptions: [(Double, String)] = [
    (0.0, "let's try improving\nmy *pixel cat*"),
    (GlowupCue.sits[0], "I *shrank* its head"),
    (GlowupCue.cursorIn, "*start again*"),
    (GlowupCue.shapes[0], "make it a *ring*"),
    (GlowupCue.face, "head *back*"),
    (GlowupCue.drumroll, "better?"),
    (GlowupCue.verdict, "*marginally*"),
    (GlowupCue.sideBySide, "better or *worse*?"),
]

let glowupPixelCaptions = PixelCaptions(
    glowupCaptions,
    hits: [(GlowupCue.circle, true), (GlowupCue.delete, true), (GlowupCue.verdict, true)]
        + (GlowupCue.arrows + GlowupCue.sits + GlowupCue.shrinks + GlowupCue.shapes + GlowupCue.coats).map {
            ($0, false)
        },
    impacts: [GlowupCue.verdict], style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The glowup video's sound effects.
    func glowup() {
        thud(GlowupCue.circle)
        swipe(GlowupCue.circle)
        for (i, at) in GlowupCue.arrows.enumerated() {
            swipe(at)
            pop(at, 1 + 0.12 * Double(i))
        }
        // Sitting up pops up; slumping zips down.
        for at in GlowupCue.sits { pop(at, 0.8) }
        for at in GlowupCue.shrinks {
            let zip = glide(from: 1800, to: 400, over: 0.12) >>> { $0 * exp(-$1 * 16) }
            track.add(at: at, length: 0.14, gain: 0.3, zip)
        }
        whoosh(GlowupCue.cursorIn, length: 0.35, gain: 0.25)
        click(GlowupCue.dragFrom)
        click(GlowupCue.dragTo)
        // The delete: a crunch, then the pixels pattering down.
        thud(GlowupCue.delete)
        var crunch = Noise(state: seed)
        var crunchFilter = LowPass()
        track.add(at: GlowupCue.delete, length: 0.25, gain: 0.6) { u in
            crunchFilter(crunch.next(), cutoff: 4000 * exp(-u * 10) + 300) * exp(-u * 14)
        }
        for i in 0..<10 { tick(GlowupCue.delete + 0.1 + Double(i) * 0.035, gain: 0.08) }
        // A note a shape, climbing the F major chord, and a whoosh as the tail wraps round.
        for (at, note) in zip(GlowupCue.shapes, [72, 74, 76, 77, 79, 84]) { blip(at, note, gain: 0.14) }
        whoosh(GlowupCue.shapes[5] - 0.2, length: 0.35, gain: 0.3)
        sparkle(GlowupCue.face)
        pop(GlowupCue.coat, 1.2)
        sparkle(GlowupCue.coat + 0.05)
        // Slow breaths.
        for at in [GlowupCue.breathing, GlowupCue.breathing + 1] { whoosh(at, length: 0.8, gain: 0.12) }
        // The drumroll: hits closer together and louder towards the drop.
        var at = GlowupCue.drumroll
        while at < GlowupCue.verdict - 0.03 {
            let u = (at - GlowupCue.drumroll) / (GlowupCue.verdict - GlowupCue.drumroll)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
        // The verdict: the drop comes in full, and a sad party horn droops over it.
        whoosh(GlowupCue.verdict - 0.1, length: 0.3, gain: 0.4)
        thud(GlowupCue.verdict)
        pop(GlowupCue.verdict + 0.15, 0.6)
        for (i, (from, to)) in [(392.0, 370.0), (349.0, 262.0)].enumerated() {
            let start = GlowupCue.verdict + 0.25 + Double(i) * 0.3
            let length = i == 0 ? 0.25 : 0.7
            var phase = 0.0
            track.add(at: start, length: length, gain: 0.14) { u in
                let wobble = 1 + 0.02 * sin(2 * .pi * 6 * u)
                phase += lerp(from, to, clamp01(u / length)) * wobble / sampleRate
                return square(phase, duty: 0.3) * min(1, u * 40) * min(1, (length - u) * 8)
            }
        }
        for (i, at) in GlowupCue.coats.enumerated() { pop(at, 1 + 0.1 * Double(i)) }
        sparkle(GlowupCue.sideBySide)
        // The rewind: a fast warble falling away.
        var phase = 0.0
        track.add(at: GlowupCue.rewind, length: duration - GlowupCue.rewind, gain: 0.12) { u in
            phase += (1600 - 2400 * u + 200 * sin(2 * .pi * 18 * u)) / sampleRate
            return square(phase) * min(1, u * 30)
        }
    }
}

#endif
