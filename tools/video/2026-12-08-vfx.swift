// The vfx video, made 2026-12-08: a breakdown of how the blowup video's cat explodes. It opens on the burst and
// rewinds it, then replays it with one more effect each time and debug overlays showing how each effect works: the
// cut-out into squares, the inflate in steps, the rattle in whole pixels, the arcs, the landings worked out in
// advance, the flash, zoom and shake, and the rebuild. On the second drop every effect plays at once.
//
// It runs 40 seconds, the theme twice. Every effect is drawn by the blowup video's own functions in
// 2026-12-07-blowup.swift, so the breakdown shows the real code. The overlays are this file's.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// A breakdown of the blowup video's explosion: the burst replayed with one more effect each time, and debug
/// overlays showing how each works, then all of them at once on the second drop.
struct VfxVideo: Video {
    let name = "vfx"
    /// The theme twice.
    let length = 2 * duration
    #if PICTURE
    func scene(_ t: Double) -> Shot { vfxScene(t) }
    var captions: [(Double, String)] { vfxCaptions }
    var pixelCaptions: PixelCaptions? { vfxPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.vfx() }
    func musicParts(_ parts: Set<Part>) -> Track { vfxSoundtrack(parts) }
    /// A clip for each bar of both times through the theme, and the nap cut off on its own each time.
    var barLines: [Double] {
        Array(stride(from: 0, to: length, by: 2)) + [Music.breakdown, Music.breakdown + duration]
    }
    #endif
}

/// When things happen in the vfx video. Blowup time is the time in the blowup video an effect is taken from.
enum VfxCue {
    /// The opening burst plays from frame 0, a little after the boom so frame 0 is not all flash, then freezes
    /// mid-flight.
    static let openingAge = 0.1
    static let freeze = 0.5
    /// It rewinds, back to the boom, then deflates back to a whole cat.
    static let rewind = 1.0
    static let deflate = 3.5
    /// The cut-out: a grid snaps over him, the squares are counted a row at a time, then pulled apart.
    static let grid = 4.0
    static let count = 4.5
    static let counted = 6.5
    static let apart = 6.5
    static let together = 7.5
    /// The inflate, a step on every half-beat.
    static let inflate = 8.0
    static let steps = (1...8).map { inflate + 0.5 * Double($0) }
    /// The rattle, slowed, then at full speed through the hush.
    static let rattle = 12.0
    static let rattleFast = Music.breakdown
    /// The first drop: the burst with every square's arc.
    static let arcs = Music.drop
    static let slowArcs = 16.0
    static let landings = 18.0
    static let lumpy = 21.0
    /// The juice: 4 replays, a bar each, each one boom a beat into its bar, with more switched on each time.
    static let juice = 22.0
    static let juiceBooms = (0..<4).map { juice + 2 * Double($0) + 0.5 }
    /// The rebuild, slowed by this much.
    static let rebuild = 30.0
    static let rebuildFrom = 30.25
    static let rebuildSlowdown = 1.5
    /// The second drop is the blowup video shifted by this much: its inflate, burst and rebuild, in real time.
    static let shift = duration
    static let hush = Music.breakdown + duration
    static let boom = Music.drop + duration
    static let whole = BlowupCue.whole + duration
    /// Whole again, he looks at the camera, then swells up again into frame 0.
    static let reinflate = 39.5
    static let length = 2 * duration

    /// The blowup time of a replay's burst, from a time since its boom.
    static func blowupTime(age: Double) -> Double { BlowupCue.boom + age }

    /// When the squares of a row start home in the slowed rebuild.
    static func slowRowStart(_ row: Int) -> Double {
        rebuildFrom + (BlowupCue.rowStart(row) - BlowupCue.rebuild) * rebuildSlowdown
    }
}

// MARK: - Picture

#if PICTURE

/// The camera: the cat in the middle, pulled back so he fits under the captions at full size.
let vfxCamera = Camera(x: home + 16 * spritePixel, zoom: 2.05, feet: 1350, below: 30)
let vfxCentre = CGPoint(x: home + 16 * spritePixel, y: ground - 16 * spritePixel)

/// How much juice a burst gets: 0 none, 1 the flash, 2 and the zoom, 3 and the shake.
func withJuice(_ shot: inout Shot, _ t: Double, boom: Double, level: Int = 3) {
    let age = t - boom
    if level >= 1 && age >= 0 { shot.flash = 0.7 * exp(-age * 8) }
    if level >= 2 {
        shot.camera.zoom += age < 0 ? ramp(t, boom - 0.5, boom, 0, 0.12, easeIn) : punch(t, boom, 0.2)
    }
    if level >= 3 {
        shot.shake = age < 0 ? ramp(t, boom - 0.5, boom, 0, 6, easeIn) : shake(t, boom, 26)
    }
}

/// His pixels whole, at his normal size. `alpha` fades them, for the ghost behind the inflate.
func drawWhole(alpha: Double = 1, apart: Double = 0, lit: (Int) -> Double = { _ in 0 }, ctx: CGContext) {
    let p = spritePixel
    for pixel in blowupPixels {
        var spot = blowupSpot(pixel)
        let size = p * (1 - 0.25 * apart)
        spot = CGPoint(
            x: vfxCentre.x + (spot.x + p / 2 - vfxCentre.x) * (1 + 0.3 * apart) - size / 2,
            y: vfxCentre.y + (spot.y + p / 2 - vfxCentre.y) * (1 + 0.3 * apart) - size / 2)
        ctx.setFillColor(pixel.colour.copy(alpha: alpha)!)
        ctx.fill(CGRect(x: spot.x, y: spot.y, width: size + 0.3, height: size + 0.3))
        let glow = lit(pixel.y)
        if glow > 0 {
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.8 * glow))
            ctx.fill(CGRect(x: spot.x, y: spot.y, width: size + 0.3, height: size + 0.3))
        }
    }
}

/// His pixels blown up and lifted as they are at a blowup time, shaken sideways by `jitter` sprite pixels, with
/// his shadow shrinking as he floats. `liftAt` takes the lift from another blowup time.
func drawInflated(_ bt: Double, liftAt: Double? = nil, jitter: Double = 0, ctx: CGContext) {
    let scale = blowupScale(bt)
    let lift = blowupLift(liftAt ?? bt)
    let shadow = 24 * spritePixel * scale.x * (1 - lift / 40)
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
    ctx.fill(CGRect(x: vfxCentre.x - shadow / 2, y: ground - spritePixel, width: shadow, height: spritePixel))
    for pixel in blowupPixels {
        let spot = blowupSpot(pixel, scale: scale, lift: lift)
        ctx.setFillColor(pixel.colour)
        ctx.fill(
            CGRect(
                x: spot.x + jitter * spritePixel, y: spot.y, width: spritePixel * scale.x + 0.3,
                height: spritePixel * scale.y + 0.3))
    }
}

/// The burst at a time since the boom, whole again once the rebuild is done.
func drawBurst(age: Double, ctx: CGContext) {
    drawScattered(VfxCue.blowupTime(age: age), ctx: ctx)
}

/// The sprite grid over his normal 32-pixel frame.
func drawGrid(alpha: Double, ctx: CGContext) {
    guard alpha > 0 else { return }
    let p = spritePixel
    let frame = CGRect(x: home, y: ground - 32 * p, width: 32 * p, height: 32 * p)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.35 * alpha))
    for i in 0...32 {
        let at = Double(i) * p
        ctx.fill(CGRect(x: frame.minX + at - 0.25, y: frame.minY, width: 0.5, height: frame.height))
        ctx.fill(CGRect(x: frame.minX, y: frame.minY + at - 0.25, width: frame.width, height: 0.5))
    }
}

/// A box outline, dashed when `dashed`.
func drawOutline(_ rect: CGRect, colour: CGColor, dashed: Bool = false, lineWidth: Double = 1, ctx: CGContext) {
    ctx.saveGState()
    ctx.setStrokeColor(colour)
    ctx.setLineWidth(lineWidth)
    if dashed { ctx.setLineDash(phase: 0, lengths: [3, 3]) }
    ctx.stroke(rect)
    ctx.restoreGState()
}

/// His normal frame, dashed, and his frame blown up to a blowup time's size.
func drawFrames(_ bt: Double, alpha: Double, ctx: CGContext) {
    guard alpha > 0 else { return }
    let p = spritePixel
    let scale = blowupScale(bt)
    let lift = blowupLift(bt)
    drawOutline(
        CGRect(x: home, y: ground - 32 * p, width: 32 * p, height: 32 * p),
        colour: pixelCream.copy(alpha: 0.85 * alpha)!, dashed: true, ctx: ctx)
    let w = 32 * p * scale.x
    let h = 32 * p * scale.y
    drawOutline(
        CGRect(x: vfxCentre.x - w / 2, y: ground - lift - h, width: w, height: h), colour: accent.copy(alpha: alpha)!,
        ctx: ctx)
}

/// A ruler of sprite-pixel ticks along the Dock, and a line from his middle down to it, so each jump of the
/// rattle reads as a whole square.
func drawRuler(jitter: Double, alpha: Double, ctx: CGContext) {
    guard alpha > 0 else { return }
    let p = spritePixel
    ctx.setFillColor(pixelCream.copy(alpha: 0.85 * alpha)!)
    for i in -12...12 {
        let tall = i % 4 == 0 ? 2.0 : 1.0
        ctx.fill(CGRect(x: vfxCentre.x + Double(i) * p - 0.5, y: ground + 3, width: 1, height: tall * p))
    }
    ctx.setFillColor(accent.copy(alpha: alpha)!)
    let x = vfxCentre.x + jitter * p
    ctx.fill(CGRect(x: x - 0.75, y: ground - 20 * p, width: 1.5, height: 20 * p + 3 + 2 * p))
}

/// Each square's flight as a trail of dots, up to `age` seconds since the boom. Every square gets a faint trail,
/// and 1 in 8 a bold one, so the arcs read through the crowd.
func drawArcs(age: Double, alpha: Double, ctx: CGContext) {
    guard alpha > 0, age > 0 else { return }
    for bold in [false, true] {
        for (i, landing) in blowupLandings.enumerated() where (i % 8 == 0) == bold {
            ctx.setFillColor(bold ? pixelCream.copy(alpha: 0.95 * alpha)! : CGColor(gray: 1, alpha: 0.12 * alpha))
            let dot = bold ? 2.0 : 1.2
            let end = min(age, landing.landsAfter)
            var s = 0.0
            while s <= end {
                let x = landing.start.x + landing.velocity.x * s
                let y = landing.start.y + landing.velocity.y * s + 650 * s * s
                let half = (spritePixel - dot) / 2
                ctx.fill(CGRect(x: x + half, y: y + half, width: dot, height: dot))
                s += bold ? 0.02 : 0.04
            }
        }
    }
}

/// Where each square will land, marked before it gets there. Squares landing on another one blink when `blink`.
func drawLandingMarks(since: Double, alpha: Double, blink: Bool, ctx: CGContext) {
    guard alpha > 0, since >= 0 else { return }
    let p = spritePixel
    for landing in blowupLandings {
        // They pop in left to right over a beat.
        let order = (landing.at.x - (home - 60)) / (32 * p + 120)
        let age = since - 0.5 * clamp01(order)
        guard age >= 0 else { continue }
        let grow = age < 0.12 ? lerp(1.8, 1, easeOut(age / 0.12)) : 1
        let onTop = landing.at.y < ground - 1.5 * p
        let colour = onTop && blink ? accent : pixelCream
        let size = p * grow
        drawOutline(
            CGRect(x: landing.at.x + (p - size) / 2, y: landing.at.y + (p - size) / 2, width: size, height: size),
            colour: colour.copy(alpha: 0.85 * alpha)!, lineWidth: 1.5, ctx: ctx)
        if onTop && blink {
            ctx.setFillColor(accent.copy(alpha: 0.5 * alpha)!)
            ctx.fill(CGRect(x: landing.at.x, y: landing.at.y, width: p, height: p))
        }
    }
}

/// A line across the row of squares going home in the rebuild, at a time since the boom.
func drawScanLine(age: Double, alpha: Double, ctx: CGContext) {
    let since = age - (BlowupCue.rebuild - BlowupCue.boom)
    let rows = BlowupCue.rows
    let row = rows.upperBound - Int((since / BlowupCue.rebuildRow).rounded(.down))
    guard alpha > 0, since >= 0, row >= rows.lowerBound else { return }
    let y = ground - Double(32 - row) * spritePixel
    ctx.setFillColor(accent.copy(alpha: 0.9 * alpha)!)
    ctx.fill(CGRect(x: home - 8 * spritePixel, y: y - 0.75, width: 48 * spritePixel, height: 1.5))
}

/// The rewind's look over the whole frame: dark scan lines and a rewind sign, or a pause sign, in video pixels.
func drawRewind(_ t: Double, paused: Bool, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.12))
    var y = 0.0
    while y < height {
        ctx.fill(CGRect(x: 0, y: y, width: width, height: 3))
        y += 7
    }
    guard Int(t / 0.25) % 2 == 0 else { return }
    if paused {
        for i in 0..<2 {
            let bar = CGRect(x: 80 + Double(i) * 36, y: 170, width: 20, height: 60)
            ctx.setFillColor(CGColor(gray: 0, alpha: 0.4))
            ctx.fill(bar.offsetBy(dx: 6, dy: 6))
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.95))
            ctx.fill(bar)
        }
        return
    }
    for i in 0..<2 {
        let left = 80.0 + Double(i) * 44
        let sign = CGMutablePath()
        sign.addLines(between: [
            CGPoint(x: left + 44, y: 170), CGPoint(x: left, y: 200), CGPoint(x: left + 44, y: 230),
        ])
        sign.closeSubpath()
        ctx.saveGState()
        ctx.translateBy(x: 6, y: 6)
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.4))
        ctx.addPath(sign)
        ctx.fillPath()
        ctx.restoreGState()
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.95))
        ctx.addPath(sign)
        ctx.fillPath()
    }
}

func vfxShot() -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.camera = vfxCamera
    return shot
}

/// 0 to 1 s. The burst from frame 0, at full strength, frozen mid-flight on the second beat.
func vfxOpening(_ t: Double) -> Shot {
    var shot = vfxShot()
    let age = min(t, VfxCue.freeze) + VfxCue.openingAge
    withJuice(&shot, t + VfxCue.openingAge, boom: 0)
    shot.night = 0.3 * (1 - clamp01(age / 0.15))
    shot.draw(.front) { ctx in drawBurst(age: age, ctx: ctx) }
    if t >= VfxCue.freeze { shot.draw(.screen) { ctx in drawRewind(t, paused: true, ctx: ctx) } }
    return shot
}

/// 1 to 4 s. The burst rewinds back into him, and he deflates a step at a time.
func vfxRewinding(_ t: Double) -> Shot {
    var shot = vfxShot()
    let start = VfxCue.freeze + VfxCue.openingAge
    if t < VfxCue.deflate {
        let age = start * (1 - easeInOut(clamp01((t - VfxCue.rewind) / (VfxCue.deflate - VfxCue.rewind))))
        shot.draw(.front) { ctx in drawBurst(age: age, ctx: ctx) }
    } else {
        let bt = BlowupCue.boom - (t - VfxCue.deflate) - 0.001
        shot.draw(.front) { ctx in drawInflated(bt, ctx: ctx) }
    }
    shot.draw(.screen) { ctx in drawRewind(t, paused: false, ctx: ctx) }
    return shot
}

/// The time since a count of his rows started, as how lit row `row` is.
func countGlow(_ t: Double, row: Int) -> Double {
    let rows = BlowupCue.rows
    let at = VfxCue.count + Double(row - rows.lowerBound) / Double(rows.count) * (VfxCue.counted - VfxCue.count)
    let since = t - at
    return since >= 0 && since < 0.3 ? 1 - since / 0.3 : 0
}

/// 4 to 8 s. The grid snaps over him, his squares are counted a row at a time, then pulled apart and back.
func vfxCutOut(_ t: Double) -> Shot {
    var shot = vfxShot()
    shot.camera.zoom =
        ramp(t, VfxCue.grid, VfxCue.grid + 0.3, 2.05, 2.4, easeOut)
        - ramp(t, VfxCue.inflate - 0.3, VfxCue.inflate, 0, 0.35) + punch(t, VfxCue.grid, 0.08)
        + punch(t, VfxCue.apart, 0.08)
    let apart: Double =
        switch t {
        case ..<VfxCue.apart: 0
        case ..<VfxCue.together: easeOutBack(clamp01((t - VfxCue.apart) / 0.2))
        default: 1 - easeInOut(clamp01((t - VfxCue.together) / 0.25))
        }
    let grid = (t - VfxCue.grid) < 0.08 ? 1.6 : 1
    shot.draw(.front) { ctx in
        drawWhole(apart: apart, lit: { countGlow(t, row: $0) }, ctx: ctx)
        drawGrid(alpha: grid * (1 - apart), ctx: ctx)
    }
    return shot
}

/// The blowup time for an inflate step from 0 to 8.
func stepTime(_ step: Int) -> Double {
    BlowupCue.inflate + (Double(step) + 0.01) / 16
}

/// 8 to 12 s. He steps up through the 8 sizes, a step a half-beat, over a ghost of his normal size.
func vfxInflating(_ t: Double) -> Shot {
    var shot = vfxShot()
    let step = VfxCue.steps.filter { $0 <= t }.count
    if let last = VfxCue.steps.last(where: { $0 <= t }) { shot.camera.zoom += punch(t, last, 0.03) }
    let bt = stepTime(step)
    shot.draw(.front) { ctx in
        drawWhole(alpha: 0.3, ctx: ctx)
        drawInflated(bt, ctx: ctx)
        drawFrames(bt, alpha: 1, ctx: ctx)
    }
    return shot
}

/// His rattle in whole sprite pixels: slow enough to count the jumps, then a blur through the hush.
func rattleJitter(_ t: Double) -> Double {
    let u = clamp01((t - VfxCue.rattle) / (Music.drop - VfxCue.rattle))
    let speed = t < VfxCue.rattleFast ? 14.0 : 90
    return (sin(t * speed) * (0.6 + 1.2 * u)).rounded()
}

/// 12 to 14 s. Full size, he rattles over a ruler and floats off the Dock, then the hush winds it up.
func vfxRattling(_ t: Double) -> Shot {
    var shot = vfxShot()
    let jitter = rattleJitter(t)
    let liftAt = ramp(t, VfxCue.rattle, Music.drop, BlowupCue.float, BlowupCue.boom - 0.001, { $0 })
    shot.camera.zoom += ramp(t, VfxCue.rattleFast, Music.drop, 0, 0.12, easeIn)
    shot.shake = t >= VfxCue.rattleFast ? ramp(t, VfxCue.rattleFast, Music.drop, 0, 6, easeIn) : 0
    shot.night = 0.3 * clamp01((t - VfxCue.rattleFast) / 0.2)
    shot.draw(.front) { ctx in
        drawInflated(BlowupCue.boom, liftAt: liftAt, jitter: jitter, ctx: ctx)
        drawRuler(jitter: jitter, alpha: 1, ctx: ctx)
    }
    return shot
}

/// 14 to 22 s. The burst with every square's arc, at full speed, then at a quarter speed, then slower still with
/// each landing marked before the square gets there.
func vfxArcs(_ t: Double) -> Shot {
    var shot = vfxShot()
    let age: Double =
        switch t {
        case ..<VfxCue.slowArcs: t - VfxCue.arcs
        case ..<VfxCue.landings: (t - VfxCue.slowArcs) / 4
        default: (t - VfxCue.landings) * 0.3
        }
    if t < VfxCue.slowArcs {
        withJuice(&shot, t, boom: VfxCue.arcs)
        shot.night = 0.3 * (1 - clamp01((t - VfxCue.arcs) / 0.15))
    }
    let marks = t >= VfxCue.landings ? t - VfxCue.landings : -1
    let blink = t >= VfxCue.lumpy && Int((t - VfxCue.lumpy) / 0.25) % 2 == 0
    shot.draw(.front) { ctx in
        drawLandingMarks(since: marks, alpha: 1, blink: blink, ctx: ctx)
        drawArcs(age: age, alpha: 1, ctx: ctx)
        drawBurst(age: age, ctx: ctx)
    }
    return shot
}

/// 22 to 30 s. 4 replays of the swell and burst, a bar each: limp, then the flash, the zoom and the shake added
/// one at a time.
func vfxJuice(_ t: Double) -> Shot {
    var shot = vfxShot()
    let level = min(3, Int((t - VfxCue.juice) / 2))
    let boom = VfxCue.juiceBooms[level]
    withJuice(&shot, t, boom: boom, level: level)
    let age = t - boom
    if age < 0 {
        let bt = BlowupCue.boom + max(-0.5, age)
        let u = clamp01((bt - BlowupCue.inflate) / (BlowupCue.boom - BlowupCue.inflate))
        let jitter = (sin(t * 90) * (0.4 + 1.4 * u)).rounded()
        shot.draw(.front) { ctx in drawInflated(bt, jitter: level >= 3 ? jitter : 0, ctx: ctx) }
    } else {
        shot.draw(.front) { ctx in drawBurst(age: age, ctx: ctx) }
    }
    return shot
}

/// 30 to 33 s. The rebuild, slowed, with a line sweeping up the rows as they go home.
func vfxRebuilding(_ t: Double) -> Shot {
    var shot = vfxShot()
    let rebuildAge = BlowupCue.rebuild - BlowupCue.boom
    let age = max(rebuildAge - 0.01, rebuildAge + (t - VfxCue.rebuildFrom) / VfxCue.rebuildSlowdown)
    shot.draw(.front) { ctx in
        drawBurst(age: age, ctx: ctx)
        drawScanLine(age: age, alpha: 1, ctx: ctx)
    }
    return shot
}

/// 33 to 40 s. The blowup video's own inflate, burst and rebuild, shifted 20 seconds, with every overlay at once.
/// Whole again, he looks at the camera, then swells up into frame 0.
func vfxEverything(_ t: Double) -> Shot {
    var shot = vfxShot()
    let bt = t - VfxCue.shift
    let age = t - VfxCue.boom
    // The overlays fade in through the hush, and out through the rebuild.
    let overlays = ramp(t, VfxCue.hush, VfxCue.hush + 0.3, 0, 1) * (1 - ramp(t, VfxCue.boom + 3, VfxCue.boom + 4, 0, 1))
    if t < VfxCue.whole {
        withJuice(&shot, t, boom: VfxCue.boom)
        shot.night =
            0.3 * clamp01((t - BlowupCue.inflate - VfxCue.shift) / 0.2)
            * (1 - clamp01((t - VfxCue.boom) / 0.15))
    }
    if t < BlowupCue.inflate + VfxCue.shift {
        shot.draw(.front) { ctx in
            drawWhole(ctx: ctx)
            drawGrid(alpha: overlays, ctx: ctx)
        }
    } else if t < VfxCue.boom {
        let u = clamp01((bt - BlowupCue.inflate) / (BlowupCue.boom - BlowupCue.inflate))
        let jitter = (sin(t * 90) * (0.4 + 1.4 * u)).rounded()
        shot.draw(.front) { ctx in
            drawLandingMarks(since: 1, alpha: overlays, blink: false, ctx: ctx)
            drawInflated(bt, jitter: jitter, ctx: ctx)
            drawFrames(bt, alpha: overlays, ctx: ctx)
            drawRuler(jitter: jitter, alpha: overlays, ctx: ctx)
        }
    } else if t < VfxCue.whole {
        shot.draw(.front) { ctx in
            drawLandingMarks(since: 1, alpha: overlays, blink: false, ctx: ctx)
            drawArcs(age: age, alpha: overlays, ctx: ctx)
            drawBurst(age: age, ctx: ctx)
            drawScanLine(age: age, alpha: overlays, ctx: ctx)
            drawGrid(alpha: 0.6 * overlays, ctx: ctx)
        }
    } else if t < VfxCue.reinflate {
        shot.catHidden = false
        shot.pose.eyes = .gaze(0, 0)
    } else {
        // The blowup video's inflate again, timed to burst on frame 0.
        let bt = BlowupCue.inflate + (t - VfxCue.reinflate)
        let u = clamp01((bt - BlowupCue.inflate) / (BlowupCue.boom - BlowupCue.inflate))
        let jitter = (sin(t * 90) * (0.4 + 1.4 * u)).rounded()
        withJuice(&shot, t, boom: VfxCue.length)
        shot.night = 0.3 * clamp01((t - VfxCue.reinflate) / 0.2)
        shot.draw(.front) { ctx in drawInflated(bt, jitter: jitter, ctx: ctx) }
    }
    return shot
}

func vfxScene(_ t: Double) -> Shot {
    switch t {
    case ..<VfxCue.rewind: vfxOpening(t)
    case ..<VfxCue.grid: vfxRewinding(t)
    case ..<VfxCue.inflate: vfxCutOut(t)
    case ..<VfxCue.rattle: vfxInflating(t)
    case ..<VfxCue.arcs: vfxRattling(t)
    case ..<VfxCue.juice: vfxArcs(t)
    case ..<VfxCue.rebuild: vfxJuice(t)
    case ..<VfxCue.hush: vfxRebuilding(t)
    default: vfxEverything(t)
    }
}

let vfxCaptions: [(Double, String)] = [
    (0.0, "how my cat\n*blew up*"),
    (VfxCue.grid, "he's *\(blowupPixels.count) squares*"),
    (VfxCue.inflate, "inflate in *8 steps*"),
    (VfxCue.rattle, "shake in *whole pixels*"),
    (VfxCue.arcs, "*every* square\ngets an arc"),
    (VfxCue.landings, "they know where\nthey *land*"),
    (VfxCue.juice, "it looked *rubbish*"),
    (VfxCue.juice + 2, "add *flash*"),
    (VfxCue.juice + 4, "add *zoom*"),
    (VfxCue.juice + 6, "add *shake*"),
    (VfxCue.rebuild, "back home\n*a row at a time*"),
    (VfxCue.hush, ""),
    (VfxCue.boom, "*all of it*"),
    (VfxCue.boom + 3, "no cats were\n*harmed*"),
]

let vfxPixelCaptions = PixelCaptions(
    vfxCaptions,
    hits: [(VfxCue.arcs, true), (VfxCue.boom, true), (VfxCue.grid, false), (VfxCue.apart, false)]
        + VfxCue.juiceBooms.enumerated().map { ($1, $0 >= 2) },
    impacts: [VfxCue.boom])

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The swell before a burst: a whine rising to the boom, wobbling faster as it goes.
    func vfxWhine(to boom: Double, length: Double = 0.5) {
        var phase = 0.0
        track.add(at: boom - length, length: length, gain: 0.1) { u in
            let k = u / length
            phase += (220 + 900 * k * k) * (1 + 0.04 * sin(2 * .pi * (6 + 20 * k) * u)) / sampleRate
            return square(phase, duty: 0.25) * min(1, u * 20) * k
        }
    }

    /// A burst, with as much juice as the picture: 0 a limp crunch, up to 3 the thud, crunch and patter.
    func vfxBoom(_ at: Double, level: Int = 3) {
        if level >= 2 { thud(at, gain: level >= 3 ? 1.2 : 0.8) }
        var crunch = Noise(state: seed)
        var crunchFilter = LowPass()
        track.add(at: at, length: 0.7, gain: level == 0 ? 0.3 : 0.8) { u in
            crunchFilter(crunch.next(), cutoff: 5000 * exp(-u * 6) + 200) * exp(-u * 6)
        }
        guard level >= 3 else { return }
        for i in 0..<16 { tick(at + 0.3 + 0.04 * Double(i) + 0.02 * sin(Double(i) * 7), gain: 0.07) }
    }

    /// The vfx video's sound effects.
    func vfx() {
        // The opening burst, already a little past the boom.
        vfxBoom(-VfxCue.openingAge)
        // The freeze: a tape stop. Then the rewind, a tick on each beat over a whoosh, and a blip down for each
        // step back.
        track.add(
            at: VfxCue.freeze, length: 0.3, gain: 0.3, glide(from: 300, to: 50, over: 0.3) >>> { $0 * (1 - $1 / 0.3) })
        whoosh(VfxCue.rewind, length: VfxCue.deflate - VfxCue.rewind, gain: 0.3)
        for i in 0..<5 { tick(VfxCue.rewind + 0.5 * Double(i), gain: 0.3) }
        for i in 0..<4 { blip(VfxCue.deflate + 0.125 * Double(i), 84 - 2 * i, gain: 0.06) }
        // The cut-out: the grid snaps on, a tick for every 2 rows counted, then a pop apart and a click back.
        pop(VfxCue.grid, 0.8)
        for i in 0..<16 { tick(VfxCue.count + 0.125 * Double(i), gain: 0.1) }
        pop(VfxCue.apart, 1.2)
        click(VfxCue.together)
        // The inflate: a blip climbing the scale for each step.
        for (i, at) in VfxCue.steps.enumerated() { blip(at, 72 + 2 * i, gain: 0.1) }
        // The rattle, slowed: a tick on each quarter-beat, then the whine through the hush, and the first drop.
        for i in 0..<4 { tick(VfxCue.rattle + 0.25 * Double(i), gain: 0.12) }
        vfxWhine(to: VfxCue.arcs, length: 1)
        vfxBoom(VfxCue.arcs)
        // The slow replay: a long low boom. Then the landing marks pop in, and the squares on top blink.
        track.add(
            at: VfxCue.slowArcs, length: 1.2, gain: 0.8, glide(from: 90, to: 30, over: 1.1) >>> { $0 * exp(-$1 * 3) })
        for i in 0..<8 { tick(VfxCue.landings + 0.0625 * Double(i), gain: 0.12) }
        for i in 0..<4 { blip(VfxCue.lumpy + 0.25 * Double(i), i % 2 == 0 ? 84 : 79, gain: 0.07) }
        // The juice: each replay swells and bursts with as much as the picture has.
        for (level, boom) in VfxCue.juiceBooms.enumerated() {
            vfxWhine(to: boom)
            vfxBoom(boom, level: level)
        }
        // The slowed rebuild: a click for each row going home.
        for row in BlowupCue.rows { click(VfxCue.slowRowStart(row) + 0.35 * VfxCue.rebuildSlowdown) }
        sparkle(VfxCue.slowRowStart(BlowupCue.rows.lowerBound) + 0.35 * VfxCue.rebuildSlowdown)
        // Everything: the blowup video's swell, burst and rebuild, shifted to the second drop.
        vfxWhine(to: VfxCue.boom)
        vfxBoom(VfxCue.boom)
        for row in BlowupCue.rows { click(BlowupCue.rowStart(row) + 0.35 + VfxCue.shift) }
        sparkle(VfxCue.whole)
        // He swells up again into frame 0.
        vfxWhine(to: VfxCue.length)
    }
}

/// The theme twice, for the 40 seconds.
func vfxSoundtrack(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: VfxVideo().length)
    let theme = music(parts)
    track.mix(theme, from: 0, length: duration, at: 0)
    track.mix(theme, from: 0, length: duration, at: duration)
    return track
}

#endif
