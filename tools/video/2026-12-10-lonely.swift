// The lonely video, made 2026-12-10. Ginger sleeps all day alone on a rainy Dock, to the theme slowed to 80 bpm in
// F minor on piano and strings. He wakes, mopes and cries. The Critters icon bounces, a calico bursts out of it on
// the drop, the colour and the chiptune theme come back, and they play. Then they both sleep all day, and the
// camera pushes in on him alone, back to the start.
//
// The sad part is filmed with film.swift's look: a cold, drained grade, rain on the screen, film grain and black
// bars. Its captions are Georgia subtitles, and the pixel captions take over on the drop.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger alone in the rain, until a calico pops out of the Dock.
struct LonelyVideo: Video {
    let name = "lonely"
    #if PICTURE
    func scene(_ t: Double) -> Shot { lonelyScene(t) }
    var captions: [(Double, String)] { lonelySubtitles.map { ($0.from, $0.text) } + lonelyPixelLines }
    var pixelCaptions: PixelCaptions? { lonelyPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.lonely() }
    func musicParts(_ parts: Set<Part>) -> Track { lonelySoundtrack(parts) }
    /// The sad part's 3-second bars, the swell, the hush, then the theme's last 3 bars.
    var barLines: [Double] { [0, 3, 6, 9, 12, LonelyCue.hush, LonelyCue.drop, 16, 18] }
    #endif
}

/// Every moment the picture and the sound share. The sad part runs at 80 bpm, a beat every 0.75 seconds, and the
/// drop brings back the theme's 120 bpm.
enum LonelyCue {
    static let sadBeat = 0.75
    /// The tear that is falling on frame 0 lands.
    static let splash = 0.375
    static let wake = 3.0
    static let wide = 3.75
    static let sigh = 4.5
    static let cloud = 6.0
    static let cursorIn = 6.4
    static let swat = 7.5
    static let cursorOut = 8.0
    static let lieDown = 9.0
    static let welling = 9.75
    static let tearFalls = 10.5
    static let tearLands = 10.9
    static let bounce = 12.0
    static let hush = Music.breakdown
    static let drop = Music.drop
    static let landing = 14.5
    /// The swats' hits, on the beats and then the half-beats: ginger first, then the calico.
    static let play = [15.0, 15.5, 16.0, 16.5, 17.0, 17.25, 17.5, 17.75]
    static let cursorPlay = 16.5
    static let curlUp = 18.0
    static let asleep = 18.5
    static let pushIn = 19.5
    /// The tear that is falling on frame 0 leaves his eye this long before the loop.
    static let tearStarts = 19.7
}

#if PICTURE

// MARK: - Places

/// Ginger's place on the Dock, and the calico's, behind him by the Critters icon.
let lonelyGingerX = 110.0
let lonelyCalicoX = 210.0
/// The middle of ginger's face as he lies curled up facing left.
let lonelyLyingFace = CGPoint(x: lonelyGingerX + 44, y: ground - 30)

/// Frame 0's camera, and the end's: close on ginger asleep.
let lonelyClose = Camera(x: lonelyLyingFace.x, zoom: 3.4, feet: 1450)
/// The long, empty Dock, with ginger small at one end.
let lonelyWide = Camera(x: 236, zoom: 1.15, feet: 1350, below: 140)
let lonelyMedium = Camera(x: lonelyGingerX + 64, zoom: 2.2, feet: 1450)
/// Ginger and the icon, then ginger and the calico.
let lonelyTwoShot = Camera(x: 200, zoom: 2.4, feet: 1300)
let lonelyPair = Camera(x: 240, zoom: 1.8, feet: 1400)

func lonelyBlend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    Camera(
        x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
        below: lerp(a.below, b.below, u))
}

// MARK: - The look

/// Cold, blue and drained of colour.
let lonelySadGrade = Grade(
    gain: (0.9, 0.98, 1.14), lift: (0.015, 0.03, 0.07), saturation: 0.22, contrast: 1.06, exposure: -0.35)
/// Warm and bright, for when she arrives.
let lonelyHappyGrade = Grade(
    gain: (1.07, 1.0, 0.92), lift: (0.02, 0.012, 0.0), saturation: 1.22, contrast: 1.08, exposure: 0.05)

/// How sad the frame is, from 0 (her here, in colour) to 1 (alone in the rain).
func lonelySadness(_ t: Double) -> Double {
    if t < LonelyCue.drop { return 1 }
    if t < LonelyCue.pushIn { return 1 - clamp01((t - LonelyCue.drop) / 0.35) }
    return easeInOut(clamp01((t - LonelyCue.pushIn) / (duration - LonelyCue.pushIn)))
}

func lonelyLook(_ t: Double, focus: Double = 0) -> Look {
    let sad = lonelySadness(t)
    return Look(
        grade: Grade.mix(lonelyHappyGrade, lonelySadGrade, sad), backgroundBlur: focus, dockBlur: focus * 0.3,
        bloom: 0.3 - 0.2 * sad, grain: 0.05 + 0.08 * sad, vignette: 1 + 0.7 * sad)
}

// MARK: - Rain, bars and subtitles

/// Rain on the glass: fast streaks and slow beads, over the graded frame. Every streak's fall repeats a whole number
/// of times in 20 seconds, so the rain on the last frame runs straight into the first.
struct LonelyRain: Layer {
    let amount: Double
    /// The rain's own time: it stops still in the hush.
    let time: Double
    var depth: Depth { .screen }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard amount > 0 else { return }
        ctx.saveGState()
        ctx.setLineCap(.round)
        let span = 2400.0
        for i in 0..<120 {
            let length = 50 + 110 * hash(i * 3 + 1)
            let speed = span * Double(20 + i % 7) / duration
            let y = (hash(i * 3 + 2) * span + time * speed).truncatingRemainder(dividingBy: span) - 240
            let x = hash(i * 3) * 1300 - 110 + 0.2 * y
            ctx.setStrokeColor(CGColor(srgbRed: 0.86, green: 0.9, blue: 1, alpha: (0.1 + 0.16 * hash(i * 5)) * amount))
            ctx.setLineWidth(1.5 + 2 * hash(i * 7))
            ctx.move(to: CGPoint(x: x, y: y))
            ctx.addLine(to: CGPoint(x: x + 0.2 * length, y: y + length))
            ctx.strokePath()
        }
        // Beads sliding down the glass, each with a faint trail.
        let glass = 2100.0
        for i in 0..<16 {
            let r = 5 + 7 * hash(i * 11 + 3)
            let speed = glass * Double(1 + i % 3) / duration
            let y = (hash(i * 11 + 1) * glass + time * speed).truncatingRemainder(dividingBy: glass) - 90
            let x = 40 + 1000 * hash(i * 11 + 2)
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.07 * amount))
            ctx.fill(CGRect(x: x - r * 0.35, y: y - 140, width: r * 0.7, height: 140))
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.22 * amount))
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r * 1.2, width: r * 2, height: r * 2.4))
            ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.14, blue: 0.24, alpha: 0.25 * amount))
            ctx.fillEllipse(in: CGRect(x: x - r * 0.5, y: y, width: r, height: r * 0.9))
        }
        ctx.restoreGState()
    }
}

/// How hard it rains: all through the sad part, none once she arrives, then it creeps back for the loop.
func lonelyRainAmount(_ t: Double) -> Double {
    if t < LonelyCue.drop { return 1 }
    return clamp01((t - LonelyCue.pushIn) / (duration - LonelyCue.pushIn))
}

/// Black bars closing in for the close-up of his tears, gone on the drop.
struct LonelyBars: Layer {
    let size: Double
    var depth: Depth { .screen }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard size > 0 else { return }
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: size))
        ctx.fill(CGRect(x: 0, y: height - size, width: width, height: size))
    }
}

/// The sad part's captions: lowercase Georgia italic, fading in and out slowly. The first fades back in at the end,
/// so it is there in full on frame 0.
let lonelySubtitles: [(from: Double, until: Double, text: String)] = [
    (0, 5.6, "my desktop cat\nslept all day"),
    (6.0, 11.5, "alone"),
    (12.0, LonelyCue.drop, "until..."),
]

struct LonelySubtitle: Layer {
    var depth: Depth { .screen }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        for (i, line) in lonelySubtitles.enumerated() {
            var alpha = 0.0
            if t >= line.from && t < line.until {
                let fadeIn = line.from == 0 ? 1 : clamp01((t - line.from) / 0.5)
                // The last one is cut off by the drop, not faded.
                let fadeOut = line.until == LonelyCue.drop ? 1 : clamp01((line.until - t) / 0.5)
                alpha = min(fadeIn, fadeOut)
            } else if i == 0 && t >= duration - 0.4 {
                alpha = (t - (duration - 0.4)) / 0.4
            }
            guard alpha > 0 else { continue }
            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 18, color: CGColor(gray: 0, alpha: 0.9))
            for (row, text) in line.text.split(separator: "\n").enumerated() {
                let ink = CGColor(srgbRed: 0.93, green: 0.95, blue: 1, alpha: 1)
                let typeset = georgiaLine(String(text), size: 66, colour: ink, italic: true)
                let lineWidth = CTLineGetTypographicBounds(typeset, nil, nil, nil)
                drawLine(typeset, at: CGPoint(x: width / 2 - lineWidth / 2, y: 400 + Double(row) * 80), ctx: ctx)
            }
            ctx.restoreGState()
        }
    }
}

// MARK: - Faces, tears and the cloud

/// Sad eyes over a sitting cat, the right one mirrored, since the art's eyes are the same both sides.
struct LonelySadEyes: Layer {
    let catX: Double
    let lift: Double
    let teary: Bool
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let p = spritePixel
        let top = ground - 32 * p - lift * p + 10 * p
        let name = teary ? "cat-eyes-sad-teary" : "cat-eyes-sad"
        drawSprite(name, x: catX + 9 * p, y: top, ctx: ctx)
        drawSprite(name, x: catX + 18 * p, y: top, flipped: true, ctx: ctx)
    }
}

/// A tear: it wells up under his eye, falls and splashes. `age` runs from the welling, so it falls at `falls`.
struct LonelyTear: Layer {
    let from: CGPoint
    let age: Double
    let falls: Double
    let lands: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let p = spritePixel
        let light = CGColor(srgbRed: 0.77, green: 0.9, blue: 1, alpha: 1)
        let dark = CGColor(srgbRed: 0.47, green: 0.67, blue: 0.93, alpha: 1)
        let drop = lands - falls
        if age < falls {
            // Welling up: a bead that grows from one pixel to a drop.
            let grown = clamp01(age / falls)
            ctx.setFillColor(light)
            ctx.fill(CGRect(x: from.x, y: from.y, width: p, height: p * (grown > 0.5 ? 2 : 1)))
            return
        }
        let u = age - falls
        if u < drop {
            let y = from.y + (ground - from.y) * (u / drop) * (u / drop)
            ctx.setFillColor(light)
            ctx.fill(CGRect(x: from.x, y: y, width: p, height: p * 2))
            ctx.setFillColor(dark)
            ctx.fill(CGRect(x: from.x, y: y + p * 2, width: p, height: p))
            return
        }
        // The splash: 4 droplets out and down, then gone.
        let s = u - drop
        guard s < 0.3 else { return }
        ctx.setFillColor(light.copy(alpha: 1 - s / 0.3)!)
        for (dx, rise) in [(-2.5, 1.0), (-1.0, 1.6), (1.0, 1.6), (2.5, 1.0)] {
            let x = from.x + dx * p * s / 0.3 * 2
            let y = ground - p - rise * p * 3 * sin(.pi * s / 0.3)
            ctx.fill(CGRect(x: x.rounded(), y: y.rounded(), width: p, height: p))
        }
    }
}

/// The tear that falls on frame 0 starts before the loop and lands just after it.
func lonelyLoopTear(_ t: Double) -> Double? {
    if t >= LonelyCue.tearStarts { return t - LonelyCue.tearStarts }
    let age = t + duration - LonelyCue.tearStarts
    return age < 1.2 ? age : nil
}

/// Where a tear starts on ginger lying curled up: under the outer corner of his near eye.
let lonelyLyingTear = CGPoint(x: lonelyGingerX + 6 * spritePixel, y: ground - 32 * spritePixel + 25 * spritePixel)

/// The little rain cloud over his head, with drops falling on him.
struct LonelyCloud: Layer {
    let centreX: Double
    /// The top of his head.
    let headTop: Double
    let age: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let p = spritePixel
        let grown = easeOutBack(clamp01(age / 0.6))
        let bob = (sin(age * 2.4) * 1).rounded() * p
        let top = headTop - 15 * p + bob
        ctx.setFillColor(CGColor(srgbRed: 0.62, green: 0.74, blue: 0.95, alpha: 1))
        for i in 0..<5 where age > 0.6 {
            let period = 0.55
            let u = ((age + Double(i) * 0.31) / period).truncatingRemainder(dividingBy: 1)
            let x = centreX + (Double([-5, -2, 1, 4, -3][i]) * p)
            let y = top + 8 * p + u * (headTop - top - 8 * p)
            ctx.fill(CGRect(x: x, y: (y / p).rounded() * p, width: p, height: p * 2))
        }
        drawSprite("lonely-cloud", x: centreX - 8 * p, y: top, scale: grown, ctx: ctx)
    }
}

// MARK: - The Dock and the icon

/// The icon bouncing for attention, as macOS bounces an app that wants you: 3 hops a beat apart.
func lonelyIconLift(_ t: Double) -> Double {
    let u = t - LonelyCue.bounce
    guard u >= 0 && u < 1.0 else { return 0 }
    return 16 * abs(sin(.pi * u * 3))
}

/// The icon squashes as she bursts out, then springs back.
func lonelyIconSquash(_ t: Double) -> Double {
    if t >= LonelyCue.hush + 0.75 && t < LonelyCue.drop { return 0.12 * easeIn((t - LonelyCue.hush - 0.75) / 0.25) }
    guard t >= LonelyCue.drop else { return 0 }
    let age = t - LonelyCue.drop
    return -0.22 * exp(-age * 9) * cos(age * 28)
}

/// The Dock with the Critters icon in it, which the install video's Dock code draws.
func lonelyDesktop(_ t: Double) -> (CGContext) -> Void {
    { ctx in
        drawInstallDock(ctx: ctx)
        drawCrittersIcon(
            centre: CGPoint(x: InstallDock.iconCentre.x, y: InstallDock.iconCentre.y - lonelyIconLift(t)),
            size: InstallDock.iconSize, squash: lonelyIconSquash(t), ctx: ctx)
        ctx.setFillColor(CGColor(gray: 0.08, alpha: 0.9))
        ctx.fillEllipse(
            in: CGRect(x: InstallDock.iconCentre.x - 1.6, y: InstallDock.dotY - 1.6, width: 3.2, height: 3.2))
    }
}

// MARK: - The scene

/// The swat clip slowed down, for a swat with no heart in it.
let lonelySlowSwat = (swatClip.0, swatClip.1.map { $0 * 1.6 })

func lonelyScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .ginger
    shot.catX = lonelyGingerX
    shot.draw(.desktop, lonelyDesktop(t))
    if t < LonelyCue.drop {
        lonelySad(t, into: &shot)
    } else {
        lonelyTogether(t, into: &shot)
    }
    let rainTime = t < LonelyCue.hush ? t : t < LonelyCue.drop ? LonelyCue.hush : t
    shot.add(LonelyRain(amount: lonelyRainAmount(t), time: rainTime))
    shot.add(LonelySubtitle())
    if let age = lonelyLoopTear(t) {
        shot.add(LonelyTear(from: lonelyLyingTear, age: age, falls: 0.3, lands: 0.3 + LonelyCue.splash))
    }
    return shot
}

/// 0 to 14 s: alone. Asleep, awake and moping, a swat at nothing, crying, then the icon bounces.
func lonelySad(_ t: Double, into shot: inout Shot) {
    let p = spritePixel
    let frameTop = ground - 32 * p
    let breath = Int(t / 1.5) % 2
    var focus = 0.0
    if t < LonelyCue.wake {
        shot.camera = lonelyBlend(lonelyClose, Camera(x: lonelyLyingFace.x, zoom: 3.8, feet: 1450), t / LonelyCue.wake)
        shot.pose = Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
        focus = 8
    } else if t < LonelyCue.wide {
        shot.camera = Camera(x: lonelyLyingFace.x, zoom: 3.8, feet: 1450)
        shot.pose = Pose(animation: "sleep", sprite: "cat-ginger-mope-0")
        focus = 8
    } else if t < LonelyCue.lieDown {
        // Sitting up, with sad eyes and a frown. The wide shot, then closer as the cloud comes.
        if t < LonelyCue.cloud {
            let u = (t - LonelyCue.wide) / (LonelyCue.cloud - LonelyCue.wide)
            shot.camera = lonelyBlend(lonelyWide, Camera(x: 220, zoom: 1.4, feet: 1350, below: 100), easeOut(u))
        } else {
            let u = (t - LonelyCue.cloud) / (LonelyCue.lieDown - LonelyCue.cloud)
            shot.camera = lonelyBlend(lonelyMedium, Camera(x: lonelyGingerX + 64, zoom: 2.5, feet: 1450), u)
            focus = 4
        }
        let swatAge = t - (LonelyCue.swat - swatHitsAfter * 1.6)
        if let frame = clipFrame(lonelySlowSwat.0, lonelySlowSwat.1, swatAge) {
            shot.pose = Pose(animation: "swat-right", frame: frame)
        } else {
            shot.pose = Pose(mouth: "frown")
            shot.add(LonelySadEyes(catX: lonelyGingerX, lift: 0, teary: t > LonelyCue.cursorOut))
        }
        if t >= LonelyCue.cloud {
            shot.add(LonelyCloud(centreX: lonelyGingerX + 64, headTop: frameTop + 4 * p, age: t - LonelyCue.cloud))
        }
        // The cursor drifts in, gets one weak swat, and drifts off.
        if t >= LonelyCue.cursorIn {
            let near = CGPoint(x: lonelyGingerX + 118, y: ground - 70)
            shot.cursor = path(
                [
                    Key(LonelyCue.cursorIn, 470, 560), Key(LonelyCue.cursorIn + 0.9, near.x, near.y, easeOut),
                    Key(LonelyCue.cursorOut, near.x + 6, near.y - 4),
                    Key(LonelyCue.lieDown, 500, 600, easeIn),
                ], t)
        }
    } else if t < LonelyCue.bounce {
        // Lying down, close on his face, as a tear wells up and falls. The bars close in.
        let u = (t - LonelyCue.lieDown) / (LonelyCue.bounce - LonelyCue.lieDown)
        shot.camera = Camera(
            x: lonelyLyingFace.x, zoom: lerp(4.0, 4.6, u), middle: lonelyLyingFace.y - 16)
        shot.pose = Pose(animation: "sleep", sprite: "cat-ginger-mope-\(breath)")
        shot.add(
            LonelyCloud(centreX: lonelyGingerX + 44, headTop: frameTop + 15 * p, age: t - LonelyCue.cloud))
        if t >= LonelyCue.welling {
            shot.add(
                LonelyTear(
                    from: lonelyLyingTear, age: t - LonelyCue.welling, falls: LonelyCue.tearFalls - LonelyCue.welling,
                    lands: LonelyCue.tearLands - LonelyCue.welling))
        }
        focus = 12
    } else {
        // The icon bounces, and he looks up at it. Then the hush: everything holds as the icon gathers itself.
        let push = clamp01((t - LonelyCue.hush) / (LonelyCue.drop - LonelyCue.hush))
        shot.camera = lonelyBlend(lonelyTwoShot, Camera(x: 215, zoom: 2.8, feet: 1300), easeIn(push))
        let looking = t >= LonelyCue.bounce + 0.25
        shot.pose = Pose(animation: "sleep", sprite: looking ? "cat-ginger-mope-look-0" : "cat-ginger-mope-0")
        shot.add(
            LonelyCloud(centreX: lonelyGingerX + 44, headTop: frameTop + 15 * p, age: t - LonelyCue.cloud))
        focus = 3
    }
    let bars = t < LonelyCue.lieDown ? 0 : 190 * easeOut(clamp01((t - LonelyCue.lieDown) / 0.75))
    shot.add(LonelyBars(size: bars))
    shot.look = lonelyLook(t, focus: focus)
}

/// 14 to 20 s: she bursts out of the icon, they play, and they curl up and sleep. Then the camera pushes in on him
/// alone as the colour drains, into frame 0.
func lonelyTogether(_ t: Double, into shot: inout Shot) {
    let since = t - LonelyCue.drop
    shot.flash = 0.8 * exp(-since * 10)
    shot.shake = shake(t, LonelyCue.drop, 22)
    if t < LonelyCue.curlUp {
        shot.camera = lonelyPair
    } else if t < LonelyCue.pushIn {
        let u = (t - LonelyCue.curlUp) / (LonelyCue.pushIn - LonelyCue.curlUp)
        shot.camera = lonelyBlend(lonelyPair, Camera(x: 215, zoom: 2.0, feet: 1350), u)
    } else {
        let u = easeInOut((t - LonelyCue.pushIn) / (duration - LonelyCue.pushIn))
        shot.camera = lonelyBlend(Camera(x: 215, zoom: 2.0, feet: 1350), lonelyClose, u)
    }

    // The burst: confetti and dust out of the icon, and the cloud blown away.
    shot.add(Confetti(at: CGPoint(x: InstallDock.iconCentre.x, y: ground - 40), age: since, seed: 3))
    shot.add(Dust(at: CGPoint(x: InstallDock.iconCentre.x, y: ground), age: since, seed: 4))
    shot.add(Dust(at: CGPoint(x: lonelyGingerX + 44, y: ground - 120), age: since, seed: 6))
    shot.add(Dust(at: CGPoint(x: lonelyCalicoX + 64, y: ground), age: t - LonelyCue.landing, seed: 8))

    // Her: out of the icon in an arc, a landing, swats on her half-beats, then asleep behind him.
    var her = Pose()
    var herX = lonelyCalicoX
    if t < LonelyCue.landing {
        let u = since / (LonelyCue.landing - LonelyCue.drop)
        herX = lerp(InstallDock.iconCentre.x - 64, lonelyCalicoX, u)
        her = Pose(animation: "leap", lift: (-9 * (1 - u) + 20 * sin(.pi * u)).rounded())
    } else if t < LonelyCue.curlUp {
        her = Pose(eyes: .named("happy"), mouth: t < LonelyCue.landing + 0.4 ? "open" : nil)
        her.lift = hop(t - LonelyCue.landing, height: 3)
        for (i, hit) in LonelyCue.play.enumerated() where i % 2 == 1 {
            if let frame = clipFrame(swatClip.0, swatClip.1, t - (hit - swatHitsAfter)) {
                her = Pose(animation: "swat-left", frame: frame)
            }
        }
    } else {
        her = lonelySleep(t)
    }
    shot.add(RowCat(coat: .calico, x: herX, pose: her))

    // Him: startled, then thrilled, then swats on his beats, then asleep.
    if t < LonelyCue.drop + 0.25 {
        shot.pose = Pose(eyes: .named("hunting"), mouth: "open")
    } else if t < LonelyCue.curlUp {
        shot.pose = Pose(
            eyes: .named("happy"), mouth: t < LonelyCue.landing + 0.6 ? "open" : nil,
            effects: t < LonelyCue.play[2] ? ["heart"] : [], lift: hop(t - LonelyCue.landing))
        for (i, hit) in LonelyCue.play.enumerated() where i % 2 == 0 {
            if let frame = clipFrame(swatClip.0, swatClip.1, t - (hit - swatHitsAfter)) {
                shot.pose = Pose(animation: "swat-right", frame: frame)
            }
        }
    } else {
        shot.pose = lonelySleep(t)
    }

    // The cursor joins in, ducking each swat.
    if t >= LonelyCue.cursorPlay && t < LonelyCue.curlUp + 0.6 {
        let middle = CGPoint(x: (lonelyGingerX + lonelyCalicoX) / 2 + 64, y: ground - 95)
        var point = path(
            [
                Key(LonelyCue.cursorPlay, 470, 560), Key(LonelyCue.cursorPlay + 0.4, middle.x, middle.y, easeOut),
                Key(LonelyCue.curlUp, middle.x, middle.y), Key(LonelyCue.curlUp + 0.6, 480, 540, easeIn),
            ], t)
        for (i, hit) in LonelyCue.play.enumerated() where hit >= 17 && t >= hit {
            let dodge = 14 * exp(-(t - hit) * 10)
            point.x += i % 2 == 0 ? dodge : -dodge
            point.y -= dodge
        }
        shot.cursor = point
    }
    shot.look = lonelyLook(t)
}

/// Curled up asleep: a happy squint and a heart first, then breathing with the sleep "z"s.
func lonelySleep(_ t: Double) -> Pose {
    if t < LonelyCue.asleep { return Pose(eyes: .named("happy"), effects: ["heart"]) }
    let breath = Int(t / 1.5) % 2
    return Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
}

// MARK: - Captions

/// From the drop the captions turn to pixels.
let lonelyPixelLines: [(Double, String)] = [
    (LonelyCue.drop, "*she* showed up"),
    (LonelyCue.curlUp, "now they *both*\nsleep all day"),
    // Nothing, so the last caption squashes out before the loop's subtitle.
    (duration - 0.25, ""),
]

let lonelyPixelCaptions = PixelCaptions(
    lonelyPixelLines, hits: [(LonelyCue.drop, true)] + LonelyCue.play.map { ($0, false) },
    impacts: [LonelyCue.drop])

#endif

#if SOUND

// MARK: - Music

/// The theme's tune for each sad bar, moved into F minor: A to Ab, D to Db, E to Eb. 8 notes or rests a bar.
let lonelyMelody: [[Int?]] = [
    [72, nil, 68, nil, 72, 73, 72, nil], [67, nil, 63, nil, 67, 68, 67, nil],
    [68, nil, 65, nil, 68, 72, 73, nil], [72, nil, 70, nil, 68, nil, 65, nil],
]
/// Fm, Cm, Db and Bbm, the theme's F, C, Dm and Bb turned minor.
let lonelyChords = [[65, 68, 72], [60, 63, 67], [61, 65, 68], [58, 61, 65]]
let lonelyRoots = [53, 48, 49, 46]

/// The sad part in the theme's 5 parts: the tune on piano, cellos on the roots, a string pad, and the piano's left
/// hand. Bars are 4 beats at 80 bpm, 3 seconds. Then an F major swell, the hush with a heartbeat, and the chiptune
/// theme's last 3 bars on the drop, with strings under them.
func lonelySoundtrack(_ parts: Set<Part>) -> Track {
    let o = Orchestra.self
    let track = Track(seconds: duration + 3)
    let step = LonelyCue.sadBeat / 2
    let swell = 12.0
    let hush = LonelyCue.hush
    let drop = LonelyCue.drop

    for bar in 0..<4 {
        let start = Double(bar) * 3
        let chord = lonelyChords[bar]
        let root = lonelyRoots[bar]
        if parts.contains(.bass) {
            o.cellos.play(root, at: start, length: 3, gain: 0.75, release: 0.8, attack: 0.4, from: 0.15, into: track)
        }
        if parts.contains(.chords) {
            // The pad comes in after the first bar, so the start is bare.
            let pad = [0.0, 0.22, 0.28, 0.36][bar]
            for note in chord where pad > 0 {
                o.violins.play(
                    note, at: start, length: 3, gain: pad, release: 0.8, attack: 0.7, from: 0.2, into: track)
            }
            // The piano's left hand: the chord broken up, a note a beat, low.
            for beat in 0..<4 where bar > 0 {
                let note = chord[[0, 1, 2, 1][beat]] - 12
                o.piano.play(
                    note, at: start + Double(beat) * LonelyCue.sadBeat, length: 0.7, gain: 0.55, release: 0.6,
                    into: track)
            }
        }
        if parts.contains(.melody) {
            let tune = lonelyMelody[bar]
            for i in 0..<8 {
                guard let note = tune[i] else { continue }
                let next = (i + 1..<8).first { tune[$0] != nil } ?? 8
                let at = start + Double(i) * step
                let length = Double(next - i) * step
                o.piano.play(note, at: at, length: length, gain: 1.4, release: 0.7, into: track)
                // In the last bar the violins take the tune up an octave: the drama.
                if bar == 3 {
                    o.violins.play(
                        note + 12, at: at, length: length - 0.02, gain: 0.55, release: 0.25, attack: 0.08, from: 0.15,
                        into: track)
                }
            }
        }
    }

    // The swell: F major, the first major chord, as the icon bounces.
    if parts.contains(.bass) {
        o.cellos.play(
            53, at: swell, length: hush - swell, gain: 0.8, release: 0.1, attack: 0.2, from: 0.15, into: track)
    }
    if parts.contains(.chords) {
        for note in [65, 69, 72] {
            o.violinTrem.play(
                note + 12, at: swell, length: hush - swell, gain: 0.6, release: 0.08, attack: 0.1,
                swell: { u in 0.3 + 0.9 * u }, into: track)
        }
    }
    if parts.contains(.melody) {
        o.piano.play(69, at: swell, length: 1, gain: 1.3, release: 0.3, into: track)
        // The hush: one high note, left ringing into the drop.
        o.piano.play(81, at: hush, length: 1, gain: 0.9, release: 0.05, into: track)
    }
    if parts.contains(.drums) {
        o.timpani.play(0, at: 0, length: 2.5, gain: 0.45, into: track)
        // A heartbeat in the hush.
        for beat in [hush, hush + 0.5] {
            o.bassDrum.play(0, at: beat, length: 0.4, gain: 0.7, into: track)
            o.bassDrum.play(0, at: beat + 0.17, length: 0.4, gain: 0.45, into: track)
        }
        o.timpaniLoud.play(0, at: drop, length: 2.5, gain: 1.0, into: track)
    }
    if parts.contains(.transitions) {
        o.crash.playReversed(endingAt: drop, length: 1.0, gain: 0.4, into: track)
    }
    // Strings under the chiptune: the theme's Bb, Gm and C7.
    if parts.contains(.chords) {
        for (bar, start) in [(7, drop), (8, 16.0), (9, 18.0)] {
            for note in Score.chords[Score.form[bar]] {
                o.violins.play(
                    note + 12, at: start, length: 2, gain: 0.14, release: 0.4, attack: 0.05, from: 0.2, into: track)
            }
        }
    }

    let mixed = reverb(track, wet: 0.4, length: duration)
    // Recorded instruments come out quieter than the chiptune's waves: this puts the sad part about 3 dB under it.
    for i in mixed.samples.indices { mixed.samples[i] *= 2 }
    // The chiptune theme from the drop, dry. Its build into the loop's crash is left out: the loop goes back to the
    // rain.
    let chiptune = music(parts)
    let calm = music(parts.subtracting([.transitions]))
    let first = Int(drop * sampleRate)
    let quiet = Int(LonelyCue.pushIn * sampleRate)
    for i in first..<mixed.samples.count {
        mixed.samples[i] += i < quiet ? chiptune.samples[i] : calm.samples[i]
    }
    return mixed
}

// MARK: - Sound effects

extension Effects {
    /// A drop of water: a short sine that jumps up in pitch.
    func drip(_ at: Double, gain: Double = 0.3) {
        track.add(at: at, length: 0.12, gain: gain, glide(from: 900, to: 2100, over: 0.03) >>> { $0 * exp(-$1 * 35) })
    }

    /// Rain on the window: filtered noise, steady, with drips here and there.
    func rain(from: Double, until: Double, fadeIn: Double = 0, gain: Double = 0.07) {
        var noise = Noise(state: seed)
        var low = LowPass()
        var high = LowPass()
        let length = until - from
        track.add(at: from, length: length, gain: gain) { u in
            let n = noise.next()
            let band = low(n, cutoff: 3500) - high(n, cutoff: 500)
            let shape = fadeIn > 0 ? min(1, u / fadeIn) : min(1, u * 200)
            return band * shape * min(1, (length - u) * 200)
        }
    }

    /// A far-off rumble of thunder as the cloud forms.
    func rumble(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 1.4, gain: 1.6) { u in
            filter(noise.next(), cutoff: 120) * sin(.pi * u / 1.4) * (0.7 + 0.3 * sin(u * 23))
        }
    }

    func lonely() {
        let cue = LonelyCue.self
        rain(from: 0, until: cue.hush)
        rain(from: cue.pushIn, until: duration, fadeIn: duration - cue.pushIn)
        drip(cue.splash, gain: 0.35)
        for (i, at) in [1.9, 4.1, 5.3, 8.6, 11.6].enumerated() { drip(at, gain: 0.08 + 0.02 * Double(i % 2)) }
        sigh(cue.sigh)
        rumble(cue.cloud)
        swipe(cue.swat, gain: 0.35)
        drip(cue.tearLands, gain: 0.35)
        // The icon's 3 hops.
        for hop in 0..<3 { tick(cue.bounce + Double(hop) / 3 + 0.33, gain: 0.22) }
        // The burst, her landing, the swats, and a purr as they settle.
        pop(cue.drop, 0.8)
        sparkle(cue.drop + 0.05)
        whoosh(cue.drop, length: 0.5, gain: 0.35)
        track.add(
            at: cue.landing, length: 0.3, gain: 0.9, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        for hit in cue.play { swipe(hit, gain: 0.8) }
        purr(cue.asleep)
        purr(cue.asleep + 0.9)
    }
}

#endif
