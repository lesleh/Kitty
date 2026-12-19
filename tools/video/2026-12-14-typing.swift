// The typing video, made 2026-12-14. Ginger's best friend lives on another Mac. He sits by the Messages icon in the
// rain, sends "u up", gets bored, watches her typing dots come and go, double texts, is left on read and cries
// himself to sleep. On the drop she bursts out of the Messages icon and lands on him, which wakes him. They play,
// he dozes off, she says "brb" and dives back in, and he is waiting again on frame 0.
//
// It borrows the lonely video's sad music, film look, rain, tear and cloud.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger waiting for the calico to text back, until she comes over.
struct TypingVideo: Video {
    let name = "typing"
    #if PICTURE
    func scene(_ t: Double) -> Shot { typingScene(t) }
    var captions: [(Double, String)] { typingSubtitles.map { ($0.from, $0.text) } + typingPixelLines }
    var pixelCaptions: PixelCaptions? { typingPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.typing() }
    func musicParts(_ parts: Set<Part>) -> Track { lonelySoundtrack(parts) }
    #endif
}

/// Every moment the picture and the sound share. The sad part runs at 80 bpm, a beat every 0.75 seconds, and the
/// drop brings back the theme's 120 bpm.
enum TypingCue {
    static let sadBeat = 0.75
    /// The typing dots come and go: from frame 0, again, then once she has read "u up".
    static let typing = [(0.0, 0.75), (1.5, 1.875), (6.0, 6.75)]
    static let perk = 0.375
    /// Lightning, and the pull-back to the empty Dock.
    static let lightning = 0.75
    static let medium = 3.75
    /// Bored of waiting, he flops flat on the Dock, then sits back up.
    static let sploot = 2.25
    static let sitUp = 3.5
    /// He taps the icon and sends "u up", she reads it, he yawns, and he sends "I'm bored".
    static let tap = 4.125
    static let upUp = 4.5
    static let firstRead = 5.25
    static let yawn = 5.4
    static let ignored = 6.75
    static let tapAgain = 7.125
    static let again = 7.5
    /// An insert: an extreme close-up of the space under "I'm bored", where "Read" appears.
    static let insert = 9.5
    static let read = 9.75
    static let lieDown = 10.5
    static let welling = 10.75
    static let tearFalls = 11.25
    static let tearLands = 11.65
    /// He cries himself to sleep, and sleeps through the bounce.
    static let asleep = 12.0
    static let bounce = 12.0
    static let hush = Music.breakdown
    static let drop = Music.drop
    /// She lands on him, and he pops back up happy.
    static let landing = 14.5
    static let popUp = 14.75
    /// The swats' hits, on the beats and then the half-beats: ginger first, then the calico.
    static let play = [15.0, 15.5, 16.0, 16.5, 17.0, 17.25, 17.5, 17.75]
    static let curlUp = 18.0
    static let brb = 18.75
    static let leave = 19.25
    static let gone = 19.5
}

#if PICTURE

// MARK: - Places

/// Ginger sits just left of the Messages icon, and she sits over it once she is out.
let typingGingerX = 18.0
let typingCalicoX = 112.0
/// The Messages icon on the screenshot's Dock, in points.
let typingMessages = CGRect(x: 144, y: 771, width: 50, height: 50)
let typingMessagesCentre = CGPoint(x: typingMessages.midX, y: typingMessages.midY)
/// The typing bubble, over the icon and beside his face.
let typingBubbleCentre = CGPoint(x: 160, y: 716)
/// The middle of ginger's face as he lies curled up facing left.
let typingLyingFace = CGPoint(x: typingGingerX + 44, y: ground - 30)
let typingLyingTear = CGPoint(x: typingGingerX + 6 * spritePixel, y: ground - 32 * spritePixel + 25 * spritePixel)
/// Sprite pixels above the ground where she stands on him lying down.
let typingOnTop = 10.0

/// Frame 0's camera, and the end's: his face and the typing bubble.
let typingClose = Camera(x: 132, zoom: 2.3, feet: 1250, below: 140)
/// The push in during the first beat.
let typingCloser = Camera(x: 132, zoom: 2.45, feet: 1250, below: 140)
/// The long, empty Dock, with him small at one end.
let typingWide = Camera(x: 214, zoom: 1.15, feet: 1350, below: 140)
/// Low and close for the flop, with the icon at the edge of the frame.
let typingFlop = Camera(x: 120, zoom: 2.95, feet: 1250, below: 140)
let typingTwoShot = Camera(x: 120, zoom: 2.3, feet: 1180, below: 140)
let typingPair = Camera(x: 120, zoom: 1.9, feet: 1300, below: 140)

func typingBlend(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    Camera(
        x: lerp(a.x, b.x, u), zoom: lerp(a.zoom, b.zoom, u), feet: lerp(a.feet, b.feet, u),
        below: lerp(a.below, b.below, u))
}

// MARK: - The look

/// How sad the frame is, from 0 (her here, in colour) to 1 (alone in the rain).
func typingSadness(_ t: Double) -> Double {
    if t < TypingCue.drop { return 1 }
    if t < TypingCue.leave { return 1 - clamp01((t - TypingCue.drop) / 0.35) }
    return easeInOut(clamp01((t - TypingCue.leave) / (duration - TypingCue.leave)))
}

/// The longer he waits the colder and darker it gets, so the drop has the most contrast to spend.
let typingDeepSadGrade = Grade(
    gain: (0.86, 0.96, 1.18), lift: (0.01, 0.025, 0.07), saturation: 0.1, contrast: 1.12, exposure: -0.65)

func typingLook(_ t: Double, focus: Double) -> Look {
    let sad = typingSadness(t)
    let waited = t < TypingCue.drop ? easeIn(clamp01(t / TypingCue.hush)) : 0
    let alone = Grade.mix(lonelySadGrade, typingDeepSadGrade, waited)
    var look = Look(
        grade: Grade.mix(lonelyHappyGrade, alone, sad), backgroundBlur: focus, dockBlur: focus * 0.3,
        bloom: 0.3 - 0.2 * sad, grain: 0.05 + 0.08 * sad, vignette: 1 + 0.7 * sad + 0.5 * waited)
    // Focus racks off him onto the icon before the loop, and back onto him as the dots come up.
    look.subjectBlur = 4 * max(1 - clamp01(t / TypingCue.perk), clamp01((t - (duration - 0.3)) / 0.3))
    return look
}

/// The film's bars: on from frame 0, tighter for the tear, gone on the drop, back as she leaves.
func typingBars(_ t: Double) -> Double {
    let film = 150.0
    if t < TypingCue.lieDown { return film }
    if t < TypingCue.bounce { return film + 50 * easeOut(clamp01((t - TypingCue.lieDown) / 0.75)) }
    if t < TypingCue.drop { return film + 50 * (1 - easeOut(clamp01((t - TypingCue.bounce) / 0.5))) }
    if t < TypingCue.leave { return film * (1 - clamp01((t - TypingCue.drop) / 0.2)) }
    return film * easeInOut(clamp01((t - TypingCue.leave) / (duration - TypingCue.leave)))
}

/// The lightning: a fast flash on the pull-back that fades over half a second.
func typingLightning(_ t: Double) -> Double {
    let u = t - TypingCue.lightning
    guard u >= 0 else { return 0 }
    return 0.3 * min(1, u / 0.04) * exp(-u * 6)
}

// MARK: - Subtitles

/// The sad part's captions: Georgia, fading in and out slowly. The first fades back in at the end, so it is there in
/// full on frame 0.
let typingSubtitles: [(from: Double, until: Double, text: String)] = [
    (0, 3.75, "his best friend lives\non *another Mac*"),
    (7.5, 9.5, "so he *double texted*"),
    (10.5, 12.75, "left on *read*"),
]

struct TypingSubtitle: Layer {
    var depth: Depth { .screen }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        for (i, line) in typingSubtitles.enumerated() {
            var alpha = 0.0
            if t >= line.from && t < line.until {
                let fadeIn = line.from == 0 ? 1 : clamp01((t - line.from) / 0.4)
                alpha = min(fadeIn, clamp01((line.until - t) / 0.4))
            } else if i == 0 && t >= duration - 0.4 {
                alpha = (t - (duration - 0.4)) / 0.4
            }
            guard alpha > 0 else { continue }
            ctx.saveGState()
            ctx.setAlpha(alpha)
            ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 18, color: CGColor(gray: 0, alpha: 0.9))
            for (row, text) in line.text.split(separator: "\n").enumerated() {
                let ink = CGColor(srgbRed: 0.93, green: 0.95, blue: 1, alpha: 1)
                let typeset = georgiaLine(String(text), size: 80, colour: ink)
                let lineWidth = CTLineGetTypographicBounds(typeset, nil, nil, nil)
                drawLine(typeset, at: CGPoint(x: width / 2 - lineWidth / 2, y: 400 + Double(row) * 96), ctx: ctx)
            }
            ctx.restoreGState()
        }
    }
}

// MARK: - Bubbles

let typingGrey = CGColor(srgbRed: 0.91, green: 0.91, blue: 0.93, alpha: 1)
let typingBlue = CGColor(srgbRed: 0.04, green: 0.52, blue: 1, alpha: 1)

/// A message bubble with its tail, `scale` from 0 (gone) to 1, growing from its tail.
func typingBubble(_ rect: CGRect, colour: CGColor, tailRight: Bool, scale: Double, ctx: CGContext) {
    guard scale > 0 else { return }
    let tail = CGPoint(x: tailRight ? rect.maxX : rect.minX, y: rect.maxY)
    ctx.saveGState()
    ctx.translateBy(x: tail.x, y: tail.y)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -tail.x, y: -tail.y)
    ctx.setFillColor(colour)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: rect.height / 2, cornerHeight: rect.height / 2, transform: nil))
    ctx.fillPath()
    let side = tailRight ? 1.0 : -1.0
    ctx.move(to: CGPoint(x: tail.x - side * 7, y: tail.y - 6))
    ctx.addQuadCurve(to: CGPoint(x: tail.x + side * 3, y: tail.y + 1), control: CGPoint(x: tail.x, y: tail.y - 1))
    ctx.addLine(to: CGPoint(x: tail.x - side * 9, y: tail.y - 1))
    ctx.fillPath()
    ctx.restoreGState()
}

/// Text centred in a bubble.
func typingText(_ text: String, in rect: CGRect, size: Double, colour: CGColor, ctx: CGContext) {
    let (line, lineWidth) = installLine(text, size: size, weight: .medium, colour: colour)
    drawLine(line, at: CGPoint(x: rect.midX - lineWidth / 2, y: rect.midY + size * 0.36), ctx: ctx)
}

/// How far into a typing spell `t` is, or nil between spells.
func typingDotsAge(_ t: Double) -> Double? {
    for (from, until) in TypingCue.typing where t >= from && t < until { return t - from }
    return nil
}

/// Her typing bubble over the Messages icon, with the 3 dots pulsing in turn.
struct TypingDots: Layer {
    let age: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let rect = CGRect(x: typingBubbleCentre.x - 19, y: typingBubbleCentre.y - 11, width: 38, height: 22)
        let scale = easeOutBack(clamp01(age / 0.18))
        typingBubble(rect, colour: typingGrey, tailRight: false, scale: scale, ctx: ctx)
        guard scale > 0.6 else { return }
        for i in 0..<3 {
            let pulse = 0.5 + 0.5 * sin((age - Double(i) * 0.15) * 2 * .pi / 0.75)
            let grey = 0.62 - 0.22 * pulse
            ctx.setFillColor(CGColor(gray: grey, alpha: 1))
            let x = rect.midX + Double(i - 1) * 9
            let r = 2.8 + 0.5 * pulse
            ctx.fillEllipse(in: CGRect(x: x - r, y: rect.midY - r - pulse, width: r * 2, height: r * 2))
        }
    }
}

/// His 2 texts, stacked over the icon, then "Read" under the last.
struct TypingTexts: Layer {
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let white = CGColor(gray: 1, alpha: 1)
        let upUp = CGRect(x: 146, y: 688, width: 38, height: 20)
        let again = CGRect(x: 122, y: 712, width: 62, height: 20)
        typingBubble(
            upUp, colour: typingBlue, tailRight: true, scale: easeOutBack(clamp01((t - TypingCue.upUp) / 0.18)),
            ctx: ctx)
        if t >= TypingCue.upUp + 0.1 { typingText("u up", in: upUp, size: 11, colour: white, ctx: ctx) }
        typingBubble(
            again, colour: typingBlue, tailRight: true, scale: easeOutBack(clamp01((t - TypingCue.again) / 0.18)),
            ctx: ctx)
        if t >= TypingCue.again + 0.1 { typingText("I'm bored", in: again, size: 11, colour: white, ctx: ctx) }
        // The receipt sits under his latest text.
        let receipt: (Double, CGRect)? =
            t >= TypingCue.read
            ? (TypingCue.read, again)
            : t >= TypingCue.firstRead && t < TypingCue.again ? (TypingCue.firstRead, upUp) : nil
        if let (from, under) = receipt {
            let grey = CGColor(gray: 0.85, alpha: clamp01((t - from) / 0.2))
            let (line, lineWidth) = installLine("Read", size: 8, weight: .semibold, colour: grey)
            drawLine(line, at: CGPoint(x: under.maxX - lineWidth, y: under.maxY + 9), ctx: ctx)
        }
    }
}

/// Her "brb" over her head before she dives back in.
struct TypingBrb: Layer {
    let age: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let rect = CGRect(x: typingCalicoX + 70, y: ground - 132, width: 36, height: 20)
        let scale = easeOutBack(clamp01(age / 0.18))
        typingBubble(rect, colour: typingGrey, tailRight: false, scale: scale, ctx: ctx)
        if age > 0.1 { typingText("brb", in: rect, size: 11, colour: CGColor(gray: 0.1, alpha: 1), ctx: ctx) }
    }
}

/// A pixel "!" over his head when she lands on him and wakes him, in the style of the sleep "z"s.
struct TypingSurprise: Layer {
    let age: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let p = spritePixel * (1 + 0.4 * exp(-age * 14))
        // Beside his face, clear of her standing on him.
        let left = typingGingerX - 2 * spritePixel - 3.5 * p + 3.5 * spritePixel
        let top = ground - 30 * spritePixel - 6 * p
        ctx.setFillColor(CGColor(srgbRed: 0.16, green: 0.14, blue: 0.2, alpha: 1))
        ctx.fill(CGRect(x: left, y: top, width: 7 * p, height: 12 * p))
        ctx.setFillColor(CGColor(srgbRed: 0.98, green: 0.95, blue: 0.85, alpha: 1))
        ctx.fill(CGRect(x: left + 2.5 * p, y: top + 2 * p, width: 2 * p, height: 5 * p))
        ctx.fill(CGRect(x: left + 2.5 * p, y: top + 8 * p, width: 2 * p, height: 2 * p))
    }
}

// MARK: - The Messages icon

/// The icon from the screenshot, so it can bounce and squash.
let typingMessagesIcon = desktop.cropping(
    to: CGRect(
        x: typingMessages.minX * pixelsPerPoint, y: typingMessages.minY * pixelsPerPoint,
        width: typingMessages.width * pixelsPerPoint, height: typingMessages.height * pixelsPerPoint))

/// 3 hops a third of a beat apart, as macOS bounces an app that wants you.
func typingIconLift(_ t: Double) -> Double {
    let u = t - TypingCue.bounce
    guard u >= 0 && u < 1.0 else { return 0 }
    return 16 * abs(sin(.pi * u * 3))
}

/// The icon squashes as she gets ready, springs as she bursts out, and gulps as she dives back in.
func typingIconSquash(_ t: Double) -> Double {
    var squash = 0.0
    if t >= TypingCue.hush + 0.75 && t < TypingCue.drop { squash = 0.12 * easeIn((t - TypingCue.hush - 0.75) / 0.25) }
    if t >= TypingCue.drop {
        let age = t - TypingCue.drop
        squash -= 0.22 * exp(-age * 9) * cos(age * 28)
    }
    if t >= TypingCue.gone {
        let age = t - TypingCue.gone
        squash += 0.18 * exp(-age * 9) * cos(age * 28)
    }
    return squash
}

/// The Dock, with the Messages icon redrawn over a patch of plain Dock so it can move.
func typingDesktop(_ t: Double) -> (CGContext) -> Void {
    { ctx in
        guard let strip = installStrip, let icon = typingMessagesIcon else { return }
        let y = InstallDock.top - 1
        let h = InstallDock.bottom - InstallDock.top + 2
        ctx.saveGState()
        ctx.interpolationQuality = .high
        drawImage(
            strip, in: CGRect(x: typingMessages.minX - 4, y: y, width: typingMessages.width + 8, height: h), ctx: ctx)
        ctx.restoreGState()
        typingDrawIcon(icon, t, ctx: ctx)
        ctx.setFillColor(CGColor(gray: 0.08, alpha: 0.9))
        ctx.fillEllipse(in: CGRect(x: typingMessagesCentre.x - 1.6, y: InstallDock.dotY - 1.6, width: 3.2, height: 3.2))
    }
}

/// The Messages icon, lifted by its bounce and squashed, in desktop points.
func typingDrawIcon(_ icon: CGImage, _ t: Double, ctx: CGContext) {
    let size = typingMessages.width
    let squash = typingIconSquash(t)
    ctx.saveGState()
    ctx.interpolationQuality = .high
    ctx.translateBy(x: typingMessagesCentre.x, y: typingMessages.maxY - typingIconLift(t))
    ctx.scaleBy(x: 1 + squash, y: 1 - squash)
    drawImage(icon, in: CGRect(x: -size / 2, y: -size, width: size, height: size), ctx: ctx)
    ctx.restoreGState()
}

/// A layer drawn after the grade, in desktop points, so it keeps its colour while the world goes grey.
struct TypingLit: Layer {
    let inner: any Layer
    var depth: Depth { .screen }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        ctx.saveGState()
        applyCamera(cameraView(shot, t: t, screen: screen), ctx: ctx)
        inner.draw(in: shot, t: t, ctx: ctx)
        ctx.restoreGState()
    }
}

/// The Messages icon as the scene's practical light: the one thing in colour, glowing green onto the Dock.
struct TypingGlow: Layer {
    let amount: Double
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard amount > 0, let icon = typingMessagesIcon else { return }
        ctx.saveGState()
        ctx.setAlpha(amount)
        let green = CGColor(srgbRed: 0.3, green: 0.95, blue: 0.45, alpha: 0.3)
        let gradient = CGGradient(
            colorsSpace: filmSpace, colors: [green, green.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
        let centre = CGPoint(x: typingMessagesCentre.x, y: typingMessagesCentre.y - typingIconLift(t))
        ctx.drawRadialGradient(
            gradient, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 58, options: [])
        typingDrawIcon(icon, t, ctx: ctx)
        ctx.restoreGState()
    }
}

// MARK: - The scene

func typingScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.coat = .ginger
    shot.catX = typingGingerX
    shot.draw(.desktop, typingDesktop(t))
    var focus = 0.0
    if t < TypingCue.drop {
        focus = typingAlone(t, into: &shot)
    } else {
        typingTogether(t, into: &shot)
    }
    // The icon and the messages stay in colour while he waits: the only warm thing in a grey world.
    shot.add(TypingLit(inner: TypingGlow(amount: typingSadness(t))))
    if let age = typingDotsAge(t) { shot.add(TypingLit(inner: TypingDots(age: age))) }
    if t >= TypingCue.upUp && t < TypingCue.bounce { shot.add(TypingLit(inner: TypingTexts())) }
    let rain = t < TypingCue.drop ? 1 : clamp01((t - TypingCue.leave) / (duration - TypingCue.leave))
    let rainTime = t < TypingCue.hush ? t : t < TypingCue.drop ? TypingCue.hush : t
    shot.add(LonelyRain(amount: rain, time: rainTime))
    shot.add(LonelyBars(size: typingBars(t)))
    shot.add(TypingSubtitle())
    shot.flash = max(shot.flash, typingLightning(t))
    shot.look = typingLook(t, focus: focus)
    return shot
}

/// His eyes on the typing bubble.
let typingWatching = eyes(lookingAt: typingBubbleCentre, catX: typingGingerX)

/// 0 to 14 s: waiting. The dots come and go, he texts twice, is left on read, cries, then the icon bounces. Returns
/// how blurred the background is.
func typingAlone(_ t: Double, into shot: inout Shot) -> Double {
    let p = spritePixel
    let frameTop = ground - 32 * p
    let breath = Int(t / 1.5) % 2
    func sad(_ teary: Bool) { shot.add(LonelySadEyes(catX: typingGingerX, lift: 0, teary: teary)) }
    if t < TypingCue.medium {
        // Close on him and the dots, then lightning and the pull-back to a still wide shot, then a cut in close
        // for the flop.
        if t < TypingCue.lightning {
            shot.camera = typingBlend(typingClose, typingCloser, t / TypingCue.lightning)
        } else if t < TypingCue.lightning + TypingCue.sadBeat {
            let u = easeInOut((t - TypingCue.lightning) / TypingCue.sadBeat)
            shot.camera = typingBlend(typingCloser, typingWide, u)
        } else if t < TypingCue.sploot {
            shot.camera = typingWide
        } else {
            let u = easeInOut((t - TypingCue.sploot) / (TypingCue.medium - TypingCue.sploot))
            shot.camera = typingBlend(typingFlop, Camera(x: 120, zoom: 3.15, feet: 1250, below: 140), u)
        }
        if t >= TypingCue.sploot && t < TypingCue.sitUp {
            shot.pose = Pose(animation: "stretch", sprite: "cat-ginger-sploot")
        } else if t < TypingCue.perk {
            shot.pose = Pose(eyes: typingWatching)
        } else if typingDotsAge(t) != nil {
            shot.pose = Pose(eyes: .named("hunting"), lift: t < 1.75 && t >= 1.5 ? 2 : 0)
        } else {
            shot.pose = Pose(mouth: "frown")
            sad(false)
        }
        return t < TypingCue.lightning ? 4 : 0
    }
    if t >= TypingCue.insert && t < TypingCue.lieDown {
        // The insert: "Read" filling the screen, with a slow push in.
        let u = easeInOut((t - TypingCue.insert) / (TypingCue.lieDown - TypingCue.insert))
        shot.camera = Camera(x: 166, zoom: lerp(6.2, 6.7, u), middle: 726)
        shot.pose = Pose(eyes: typingWatching)
        return 14
    }
    if t < TypingCue.lieDown {
        // Tapping the icon, "u up", read, a yawn, her dots and gone, "I'm bored", and read again.
        let u = clamp01((t - TypingCue.medium) / 0.6)
        let push = (t - TypingCue.medium) / (TypingCue.lieDown - TypingCue.medium)
        shot.camera = typingBlend(
            Camera(x: 120, zoom: 3.15, feet: 1250, below: 140),
            Camera(x: 140, zoom: lerp(2.2, 2.45, push), feet: 1250, below: 140), easeInOut(u))
        let swatAge = t - ((t < TypingCue.ignored ? TypingCue.tap : TypingCue.tapAgain) - swatHitsAfter * 1.6)
        if let frame = clipFrame(lonelySlowSwat.0, lonelySlowSwat.1, swatAge) {
            shot.pose = Pose(animation: "swat-right", frame: frame)
        } else if t >= TypingCue.yawn && t < TypingCue.typing[2].0 {
            shot.pose = Pose(eyes: .named("closed"), mouth: "yawn")
        } else if typingDotsAge(t) != nil {
            shot.pose = Pose(eyes: .named("hunting"))
        } else if t >= TypingCue.read || (t >= TypingCue.ignored && t < TypingCue.again) {
            shot.pose = Pose(mouth: "frown")
            sad(t >= TypingCue.read)
        } else {
            shot.pose = Pose(eyes: typingWatching)
        }
        if t >= TypingCue.read {
            shot.add(LonelyCloud(centreX: typingGingerX + 64, headTop: frameTop + 4 * p, age: t - TypingCue.read))
        }
        return 2
    }
    if t < TypingCue.bounce {
        // Lying down, close on his face, as a tear wells up and falls.
        let u = (t - TypingCue.lieDown) / (TypingCue.bounce - TypingCue.lieDown)
        shot.camera = Camera(x: typingLyingFace.x, zoom: lerp(4.0, 4.6, u), middle: typingLyingFace.y - 16)
        shot.pose =
            t >= TypingCue.tearLands + 0.35
            ? Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
            : Pose(animation: "sleep", sprite: "cat-ginger-mope-\(breath)")
        shot.add(LonelyCloud(centreX: typingGingerX + 44, headTop: frameTop + 15 * p, age: t - TypingCue.read))
        if t >= TypingCue.welling {
            shot.add(
                LonelyTear(
                    from: typingLyingTear, age: t - TypingCue.welling, falls: TypingCue.tearFalls - TypingCue.welling,
                    lands: TypingCue.tearLands - TypingCue.welling))
        }
        return 12
    }
    // The icon bounces and he sleeps through it. Then the hush: everything holds as the icon gathers itself.
    let push = clamp01((t - TypingCue.hush) / (TypingCue.drop - TypingCue.hush))
    shot.camera = typingBlend(typingTwoShot, Camera(x: 130, zoom: 2.7, feet: 1180, below: 140), easeIn(push))
    shot.pose = Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
    shot.add(LonelyCloud(centreX: typingGingerX + 44, headTop: frameTop + 15 * p, age: t - TypingCue.read))
    return 3
}

/// 14 to 20 s: she bursts out of Messages onto him, they play, he dozes, and she leaves. Then he is alone again.
func typingTogether(_ t: Double, into shot: inout Shot) {
    let since = t - TypingCue.drop
    shot.flash = 0.8 * exp(-since * 10)
    shot.shake = shake(t, TypingCue.drop, 22) + shake(t, TypingCue.landing, 14)
    if t < TypingCue.leave {
        shot.camera = typingPair
        shot.camera.zoom *= 1 + punch(t, TypingCue.landing, 0.08)
    } else {
        let u = easeInOut((t - TypingCue.leave) / (duration - TypingCue.leave))
        shot.camera = typingBlend(typingPair, typingClose, u)
    }

    shot.add(Confetti(at: CGPoint(x: typingMessagesCentre.x, y: ground - 40), age: since, seed: 3))
    shot.add(Dust(at: CGPoint(x: typingMessagesCentre.x, y: ground), age: since, seed: 4))
    shot.add(Dust(at: CGPoint(x: typingGingerX + 64, y: ground), age: t - TypingCue.landing, seed: 8))
    shot.add(Dust(at: CGPoint(x: typingMessagesCentre.x, y: ground), age: t - TypingCue.gone, seed: 9))

    // Her: out of the icon in an arc onto him, off to her spot, swats on her half-beats, "brb", and back in.
    var her: Pose? = Pose()
    var herX = typingCalicoX
    let outOfIcon = typingMessagesCentre.x - 64
    if t < TypingCue.landing {
        // A speed ramp: she hangs in the air over him as he sleeps, then snaps down onto him on the beat.
        let story = remap(t, [(TypingCue.drop, TypingCue.drop), (14.3, 14.12), (TypingCue.landing, TypingCue.landing)])
        let u = (story - TypingCue.drop) / (TypingCue.landing - TypingCue.drop)
        herX = lerp(outOfIcon, typingGingerX, u)
        her = Pose(
            animation: "leap", flipped: true, lift: (-9 * (1 - u) + typingOnTop * u + 24 * sin(.pi * u)).rounded())
    } else if t < TypingCue.popUp {
        herX = typingGingerX
        her = Pose(eyes: .named("happy"), mouth: "open", lift: typingOnTop)
    } else if t < TypingCue.play[0] {
        let u = (t - TypingCue.popUp) / (TypingCue.play[0] - TypingCue.popUp)
        herX = lerp(typingGingerX, typingCalicoX, u)
        her = Pose(animation: "leap", lift: (typingOnTop * (1 - u) + 10 * sin(.pi * u)).rounded())
    } else if t < TypingCue.curlUp {
        her = Pose(eyes: .named("happy"))
        her?.lift = hop(t - TypingCue.play[0], height: 3)
        for (i, hit) in TypingCue.play.enumerated() where i % 2 == 1 {
            if let frame = clipFrame(swatClip.0, swatClip.1, t - (hit - swatHitsAfter)) {
                her = Pose(animation: "swat-left", frame: frame)
            }
        }
    } else if t < TypingCue.brb {
        her = Pose(eyes: .named("happy"), effects: ["heart"])
    } else if t < TypingCue.leave {
        her = Pose(eyes: eyes(lookingAt: typingMessagesCentre, catX: typingCalicoX))
        shot.add(TypingBrb(age: t - TypingCue.brb))
    } else if t < TypingCue.gone {
        let u = (t - TypingCue.leave) / (TypingCue.gone - TypingCue.leave)
        // Head first, straight down into the icon.
        herX = lerp(typingCalicoX, outOfIcon, u)
        her = Pose(animation: "leap", lift: (22 * (1 - u * u) - 4 * u).rounded(), sprite: "cat-calico-dive")
    } else {
        her = nil
    }
    if let her { shot.add(RowCat(coat: .calico, x: herX, pose: her)) }

    // Him: asleep until she lands on him, woken with a "!", thrilled, swats on his beats, asleep, then alone.
    if t < TypingCue.landing {
        let breath = Int(t / 1.5) % 2
        shot.pose = Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
    } else if t < TypingCue.popUp {
        shot.pose = Pose(animation: "sleep", sprite: "cat-ginger-mope-look-0")
        shot.add(TypingSurprise(age: t - TypingCue.landing))
    } else if t < TypingCue.curlUp {
        shot.pose = Pose(
            eyes: .named("happy"), mouth: t < TypingCue.popUp + 0.6 ? "open" : nil,
            effects: t < TypingCue.play[2] ? ["heart"] : [], lift: hop(t - TypingCue.popUp))
        for (i, hit) in TypingCue.play.enumerated() where i % 2 == 0 {
            if let frame = clipFrame(swatClip.0, swatClip.1, t - (hit - swatHitsAfter)) {
                shot.pose = Pose(animation: "swat-right", frame: frame)
            }
        }
    } else if t < TypingCue.gone {
        shot.pose = lonelySleep(t)
    } else {
        shot.pose = Pose(eyes: typingWatching, mouth: "frown")
    }
}

// MARK: - Captions

/// From the drop the captions turn to pixels.
let typingPixelLines: [(Double, String)] = [
    (TypingCue.drop, "she *came over*"),
    // Nothing, so "brb" reads alone and the loop's subtitle comes back.
    (TypingCue.brb, ""),
]

let typingPixelCaptions = PixelCaptions(
    typingPixelLines, hits: [(TypingCue.drop, true)] + TypingCue.play.map { ($0, false) },
    impacts: [TypingCue.drop], style: .box)

#endif

#if SOUND

extension Effects {
    func typing() {
        let cue = TypingCue.self
        rain(from: 0, until: cue.hush)
        rain(from: cue.leave, until: duration, fadeIn: duration - cue.leave)
        // The dots popping up, and his ears pricking.
        for (from, _) in cue.typing { pop(from, 0.35) }
        tick(cue.perk, gain: 0.15)
        rumble(cue.lightning)
        drip(1.125, gain: 0.12)
        drip(1.875, gain: 0.1)
        for at in [3.0, 5.3] { drip(at, gain: 0.08) }
        // The flop, and a falling blip each time her dots give up.
        track.add(
            at: cue.sploot, length: 0.25, gain: 0.55, glide(from: 160, to: 55, over: 0.2) >>> { $0 * exp(-$1 * 14) })
        for (_, until) in cue.typing {
            track.add(
                at: until, length: 0.14, gain: 0.12, glide(from: 760, to: 380, over: 0.12) >>> { $0 * exp(-$1 * 18) })
        }
        swipe(cue.tap, gain: 0.3)
        swipe(cue.tapAgain, gain: 0.3)
        whoosh(cue.upUp, length: 0.3, gain: 0.18)
        tick(cue.firstRead, gain: 0.2)
        whoosh(cue.again, length: 0.3, gain: 0.18)
        tick(cue.read, gain: 0.3)
        // A low sting under the insert's "Read".
        track.add(
            at: cue.read, length: 0.9, gain: 0.45, glide(from: 98, to: 73, over: 0.6) >>> { $0 * exp(-$1 * 3.5) })
        sigh(cue.lieDown)
        drip(cue.tearLands, gain: 0.35)
        // The icon's 3 hops.
        for hop in 0..<3 { tick(cue.bounce + Double(hop) / 3 + 0.33, gain: 0.22) }
        // The burst, her landing on him, the swats, the purr, "brb", and the gulp as she dives back in.
        pop(cue.drop, 0.8)
        pop(cue.landing, 0.35)
        sparkle(cue.drop + 0.05)
        whoosh(cue.drop, length: 0.5, gain: 0.35)
        track.add(
            at: cue.landing, length: 0.3, gain: 1.0, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        for hit in cue.play { swipe(hit, gain: 0.8) }
        purr(18.5)
        pop(cue.brb, 0.35)
        pop(cue.gone, 0.5)
    }
}

#endif
