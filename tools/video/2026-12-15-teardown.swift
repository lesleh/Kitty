// The teardown video, made 2026-12-15: how the videos are made, shown on the knock video, which plays 3 times with
// its own sound. The first pass shows the parts: the desktop screenshot, the Dock icons, and the app's own cat
// sprites, their frames and their eyes. The second shows the picture: the frames, a frame's layers, the camera and
// its zoom, the curves that move things, and the filters. The third shows the timing: the cues on the beat, the
// sound effects on them, the music as a list of notes, the drop and the transitions.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
import CoreImage
#endif

/// The knock video, taken apart over 3 plays.
struct TeardownVideo: Video {
    let name = "teardown"
    var length: Double { 3 * duration }
    #if PICTURE
    func scene(_ t: Double) -> Shot { teardownScene(t) }
    var captions: [(Double, String)] { teardownCaptions }
    var pixelCaptions: PixelCaptions? {
        let cue = TeardownCue.self
        let small = [cue.coats, cue.flips, cue.splits, cue.filters, cue.transitions].flatMap { $0.dropFirst() }
        let big = [cue.app, cue.slam, cue.zoomIn, cue.drop]
        return PixelCaptions(
            teardownCaptions, hits: small.map { ($0, false) } + big.map { ($0, true) },
            impacts: [cue.app, cue.slam, cue.drop])
    }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.teardown() }
    func musicParts(_ parts: Set<Part>) -> Track { teardownMusic(parts) }
    #endif
}

/// When each step starts, on the beat grid. The knock video's own cues carry on underneath, again from 20 s and 40 s.
enum TeardownCue {
    /// The first pass, the parts. The frame fades to the bare screenshot, then the Dock icons pop in.
    static let screenshot = 2.0
    static let icons = 4.0
    /// The cat's sitting sprite grows from its real size, then shows smoothed beside sharp.
    static let sprite = 6.0
    static let smoothing = 8.0
    /// The walk's frames in a row under the walk playing.
    static let walk = 10.0
    /// The eyes lift off the face and look about, then drop back in on the hush.
    static let eyes = 12.0
    static let eyesBack = Music.drop - 0.15
    /// Back to the whole frame on the drop.
    static let app = Music.drop
    /// The cat changes coat each beat.
    static let coats = [16.0, 16.5, 17.0, 17.5]
    /// The walking sprite flips each beat.
    static let flips = [18.0, 18.5, 19.0, 19.5]

    /// The second pass, the picture. The frame turns into a flipbook of the frames before it.
    static let frames = duration
    static let perSecond = duration + 2
    static let scratch = duration + 4
    /// The front card tilts, each layer lifts off the one below it a half-beat apart, and they slam back together on
    /// the knock video's double swat.
    static let splits = [26.0, 26.5, 27.0, 27.5]
    static let slam = duration + KnockCue.double
    /// A cut to the whole desktop with the camera's box on it. The box shrinks onto the cat, and on the drop the
    /// picture zooms into it.
    static let camera = 30.0
    static let zoom = 32.0
    static let zoomIn = duration + Music.drop
    /// A cut to the frame in a window, with the yarn's path plotted as he bats it about.
    static let curves = 35.0
    /// A new filter wipes across on each beat.
    static let filters = [38.0, 38.5, 39.0, 39.5]

    /// The third pass, the timing. The frame in a window over a strip of its cues, then a lane of their sounds.
    static let timing = 2 * duration
    static let cues = 42.0
    static let sounds = 44.0
    static let synth = 46.0
    /// The strip turns into the music's notes, and the drums stop for the build.
    static let notes = 48.0
    static let waves = 50.0
    static let build = 52.0
    static let drop = 2 * duration + Music.drop
    /// A cut, a flash, a whip and a dissolve, one a beat.
    static let transitions = [56.0, 56.5, 57.0, 57.5]
    static let end = 58.0
}

/// Where the eyes look in turn, as they lift off the face.
let teardownGazes = [(-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (0, 0)]

/// The captions: plain descriptions, one step at a time.
let teardownCaptions: [(Double, String)] = [
    (0, "how my cat videos\nare *made*"),
    (TeardownCue.screenshot, "the desktop is a\nreal *screenshot*"),
    (TeardownCue.icons, "the Dock icons come\nfrom my *Mac's* apps"),
    (TeardownCue.sprite, "the cat is a tiny\n*32 x 32* image"),
    (TeardownCue.smoothing, "blown up with\n*no* smoothing"),
    (TeardownCue.walk, "a walk is just\n*4 frames* on repeat"),
    (TeardownCue.eyes, "the eyes are a\n*separate* layer"),
    (TeardownCue.app, "the same images\nthe *app* uses"),
    (TeardownCue.coats[0], "other cats are the\nsame art *recoloured*"),
    (TeardownCue.flips[0], "facing left is the\nsprite *flipped*"),
    (TeardownCue.frames, "a video is\n*1800 frames*"),
    (TeardownCue.perSecond, "*30* of them\nevery second"),
    (TeardownCue.scratch, "each one is drawn\nfrom *scratch*"),
    (TeardownCue.splits[0], "each frame is\n*4 layers*"),
    (TeardownCue.slam, "stacked, they make\n*one picture*"),
    (TeardownCue.camera, "the camera is a\n*box* on the desktop"),
    (TeardownCue.zoom, "zooming makes\nthe box *smaller*"),
    (TeardownCue.zoomIn, ""),
    (TeardownCue.curves, "every move follows\na *curve*"),
    (TeardownCue.filters[0], "then *filters*\ngo on top"),
    (TeardownCue.timing, "everything is timed\nto the *music*"),
    (TeardownCue.cues, "every hit is a\n*cue* on the beat"),
    (TeardownCue.sounds, "each cue gets a\n*sound effect*"),
    (TeardownCue.synth, "made from *noise*,\nnot recordings"),
    (TeardownCue.notes, "the music is a\n*list of notes*"),
    (TeardownCue.waves, "played on simple\n*square waves*"),
    (TeardownCue.build, "the drums stop\nbefore the *drop*"),
    (TeardownCue.drop, "every payoff lands\non the *drop*"),
    (TeardownCue.transitions[0], "and *transitions*\nswitch shots"),
    (TeardownCue.end, "then *ffmpeg* joins\nframes and sound"),
]

// MARK: - Picture

#if PICTURE

let teardownBackground = CGColor(srgbRed: 0.09, green: 0.09, blue: 0.11, alpha: 1)
let teardownFull = CGRect(x: 0, y: 0, width: width, height: height)
/// The square of the knock video's frame with the Dock, the cat, the cursor and the floor.
let teardownSquare = CGRect(x: 0, y: 480, width: width, height: width)

/// Where the knock video is at `t`: it plays 3 times.
func teardownKnockTime(_ t: Double) -> Double { t.truncatingRemainder(dividingBy: duration) }

/// The knock video's shot at `t`.
func teardownShot(_ t: Double) -> Shot { knockScene(teardownKnockTime(t)) }

/// A frame-sized image to draw into, with y going down, `scale` times the video's size.
func teardownCanvas(scale: Double = 1) -> CGContext {
    let w = Int(width * scale)
    let h = Int(height * scale)
    let ctx = CGContext(
        data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: Double(h))
    ctx.scaleBy(x: scale, y: -scale)
    return ctx
}

/// A shot of the knock video at `t` drawn into an image of its own, without its captions: the whole frame or some
/// of its parts, through a filter if it has a look.
func teardownRender(_ shot: Shot, _ t: Double, parts: Set<WorldPart>? = nil, scale: Double = 1) -> CGImage {
    let t = teardownKnockTime(t)
    let ctx = teardownCanvas(scale: scale)
    if let parts {
        drawWorld(shot, t: t, desktop: desktop, screen: screen, parts: parts, ctx: ctx)
    } else if let look = shot.look {
        film(shot, look: look, t: t, desktop: desktop, screen: screen, ctx: ctx)
    } else {
        drawFrame(shot, t: t, desktop: desktop, screen: screen, ctx: ctx)
    }
    return ctx.makeImage()!
}

/// The knock video's frame at `t`.
func teardownFrame(_ t: Double, parts: Set<WorldPart>? = nil, scale: Double = 1) -> CGImage {
    teardownRender(teardownShot(t), t, parts: parts, scale: scale)
}

/// The knock video's frame at `t` through another camera.
func teardownShoot(_ t: Double, _ camera: (Shot) -> Camera) -> CGImage {
    var shot = teardownShot(t)
    shot.camera = camera(shot)
    return teardownRender(shot, t)
}

/// Draws an image filling the frame, moved by a jolt.
func teardownFill(_ image: CGImage, jolt: Double = 0, t: Double, ctx: CGContext) {
    drawImage(image, in: teardownFull.offsetBy(dx: jolt * sin(t * 83), dy: jolt * cos(t * 71)), ctx: ctx)
}

// MARK: - Cards

/// Where a card goes: the part of the frame it shows, its middle, its size, its turn and how flat it is squashed,
/// in video pixels.
struct TeardownCard {
    var crop = teardownFull
    var centre = CGPoint(x: width / 2, y: height / 2)
    var scale = 1.0
    var turn = 0.0
    var squash = 1.0

    func blend(_ other: TeardownCard, _ u: Double) -> TeardownCard {
        TeardownCard(
            crop: lerp(crop, other.crop, u), centre: lerp(centre, other.centre, u), scale: lerp(scale, other.scale, u),
            turn: lerp(turn, other.turn, u), squash: lerp(squash, other.squash, u))
    }
}

/// Draws an image as a card, with an outline so an empty layer still reads as a sheet.
func teardownDrawCard(_ image: CGImage, _ card: TeardownCard, outline: Double, alpha: Double = 1, ctx: CGContext) {
    // A smaller image keeps its crop in proportion.
    let k = Double(image.width) / width
    let crop = CGRect(
        x: card.crop.minX * k, y: card.crop.minY * k, width: card.crop.width * k, height: card.crop.height * k)
    guard let piece = image.cropping(to: crop) else { return }
    let rect = CGRect(
        x: -card.crop.width / 2, y: -card.crop.height / 2, width: card.crop.width, height: card.crop.height)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.translateBy(x: card.centre.x, y: card.centre.y)
    ctx.scaleBy(x: 1, y: card.squash)
    ctx.rotate(by: card.turn)
    ctx.scaleBy(x: card.scale, y: card.scale)
    if outline > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.05 * outline))
        ctx.fill(rect)
    }
    ctx.interpolationQuality = .high
    drawImage(piece, in: rect, ctx: ctx)
    if outline > 0 {
        ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.7 * outline))
        ctx.setLineWidth(4 / card.scale)
        ctx.stroke(rect)
    }
    ctx.restoreGState()
}

// MARK: - Frames

/// The flipbook's front card, which the layers' stack also starts from.
let teardownFront = TeardownCard(crop: teardownSquare, centre: CGPoint(x: 480, y: 990), scale: 0.62)
/// How many frames show behind the front one, how many frames apart they are, and how far each sits from the next.
let teardownBehind = 4
let teardownFramesApart = 2.0
let teardownFlipOffset = CGPoint(x: 28, y: -36)

/// 20 to 26 s: the frame shrinks to the front of a flipbook of the frames before it, with a frame counter.
func teardownFlipbook(_ t: Double, ctx: CGContext) {
    let u = easeOut(clamp01((t - TeardownCue.frames) / 0.2))
    for k in stride(from: teardownBehind, through: 1, by: -1) {
        let at = t - Double(k) * teardownFramesApart / fps
        var card = teardownFront
        card.centre.x += Double(k) * teardownFlipOffset.x * u
        card.centre.y += Double(k) * teardownFlipOffset.y * u
        teardownDrawCard(
            teardownFrame(at, scale: 0.5), TeardownCard().blend(card, u), outline: u,
            alpha: u * (1 - 0.17 * Double(k)), ctx: ctx)
    }
    teardownDrawCard(teardownFrame(t), TeardownCard().blend(teardownFront, u), outline: u, ctx: ctx)
    // The frame counter, under the front card.
    let text = "frame \(Int(t * fps) + 1) of \(Int(TeardownVideo().length * fps))"
    let px = 7.0
    let origin = CGPoint(x: teardownFront.centre.x - pixelTextWidth(text, px: px) / 2, y: 1360)
    ctx.saveGState()
    ctx.setAlpha(u)
    drawPixelText(text, at: origin, px: px, colour: CGColor(gray: 1, alpha: 0.9), ctx: ctx)
    ctx.restoreGState()
}

// MARK: - Layers

/// The layers, bottom card first, and where the stack sits.
let teardownParts: [WorldPart] = [.desktop, .back, .cats, .front]
let teardownStackBase = CGPoint(x: width / 2, y: 1320)
let teardownGap = 185.0

/// 26 to 28 s: the front card tilts, each layer lifts off the one below it, and they slam back into the whole frame.
func teardownStack(_ t: Double, ctx: CGContext) {
    let images = teardownParts.map { teardownFrame(t, parts: [$0]) }
    let tilt = easeOut(clamp01((t - TeardownCue.splits[0]) / 0.2))
    let slam = easeIn(clamp01((t - (TeardownCue.slam - 0.15)) / 0.15))
    let turn = -0.62 + 0.15 * easeInOut(clamp01((t - TeardownCue.splits[0]) / 2))
    // It tilts up from the flipbook's front card, and slams down into the whole frame.
    let flat = slam > 0 ? TeardownCard() : teardownFront
    for (i, image) in images.enumerated() {
        let lift = i == 0 ? 0 : easeOutBack(clamp01((t - TeardownCue.splits[i]) / 0.25)) * (1 - slam)
        let centre = CGPoint(x: teardownStackBase.x, y: teardownStackBase.y - Double(i) * teardownGap * lift)
        let tilted = TeardownCard(crop: teardownSquare, centre: centre, scale: 0.55, turn: turn, squash: 0.58)
        teardownDrawCard(image, flat.blend(tilted, tilt * (1 - slam)), outline: 1 - slam, ctx: ctx)
    }
}

// MARK: - Camera

/// The whole desktop, wider than any shot in the knock video.
func teardownWideShot(_ t: Double) -> Shot {
    var shot = teardownShot(t)
    shot.camera = Camera(x: screen.width / 2, zoom: 1, below: 200, middle: 690)
    shot.shake = 0
    return shot
}

/// A close-up on the cat's face, which follows him.
func teardownCloseCamera(_ shot: Shot) -> Camera {
    Camera(x: shot.catX + 64, zoom: 2.6, below: 200, middle: 715)
}

/// What a shot's camera sees at `t`, as a box on the wide shot, in video pixels.
func teardownCameraBox(_ seen: Shot, _ t: Double, on wide: Shot) -> CGRect {
    let t = teardownKnockTime(t)
    let view = cameraView(seen, t: t, screen: screen)
    let half = CGSize(width: width / 2 / view.scale, height: height / 2 / view.scale)
    let topLeft = onScreen(
        CGPoint(x: view.centre.x - half.width, y: view.centre.y - half.height), shot: wide, t: t, screen: screen)
    let bottomRight = onScreen(
        CGPoint(x: view.centre.x + half.width, y: view.centre.y + half.height), shot: wide, t: t, screen: screen)
    return CGRect(x: topLeft.x, y: topLeft.y, width: bottomRight.x - topLeft.x, height: bottomRight.y - topLeft.y)
}

/// The camera's box at `t`: the knock video's own camera, then shrinking onto the cat's face.
func teardownBox(_ t: Double, on wide: Shot) -> CGRect {
    let shot = teardownShot(t)
    var close = shot
    close.camera = teardownCloseCamera(shot)
    let u = easeInOut(clamp01((t - TeardownCue.zoom) / 1))
    return lerp(teardownCameraBox(shot, t, on: wide), teardownCameraBox(close, t, on: wide), u)
}

/// 30 to 34 s: the whole desktop, dimmed outside the camera's box, which shrinks onto the cat. On the drop it
/// zooms into the box, which becomes the frame.
func teardownCamera(_ t: Double, ctx: CGContext) {
    let wide = teardownWideShot(t)
    let zoomFrom = TeardownCue.zoomIn - 0.15
    let box = teardownBox(min(t, zoomFrom), on: wide)
    let z = easeIn(clamp01((t - zoomFrom) / 0.15))
    let s = width / box.width
    let k = 1 - z + s * z
    ctx.saveGState()
    ctx.translateBy(x: -box.minX * s * z, y: -box.minY * s * z)
    ctx.scaleBy(x: k, y: k)
    drawImage(teardownRender(wide, t), in: teardownFull, ctx: ctx)
    let outside = CGMutablePath()
    outside.addRect(teardownFull.insetBy(dx: -width, dy: -height))
    outside.addRect(box)
    ctx.addPath(outside)
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.6 * (1 - z)))
    ctx.fillPath(using: .evenOdd)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1 - z))
    ctx.setLineWidth(6)
    ctx.stroke(box)
    ctx.restoreGState()
}

// MARK: - The window

/// The frame in a window over a box that holds the strip, the graph or the notes.
let teardownWindowScale = 0.54
let teardownWindowCentre = CGPoint(x: 450, y: 815)
let teardownWindowRect = CGRect(
    x: teardownWindowCentre.x - teardownSquare.width * teardownWindowScale / 2,
    y: teardownWindowCentre.y - teardownSquare.height * teardownWindowScale / 2,
    width: teardownSquare.width * teardownWindowScale, height: teardownSquare.height * teardownWindowScale)

/// Draws the frame's square in the window, with rounded corners and a border.
func teardownWindow(_ image: CGImage, ctx: CGContext) {
    guard let piece = image.cropping(to: teardownSquare) else { return }
    let outline = CGPath(roundedRect: teardownWindowRect, cornerWidth: 24, cornerHeight: 24, transform: nil)
    ctx.saveGState()
    ctx.addPath(outline)
    ctx.clip()
    ctx.interpolationQuality = .high
    drawImage(piece, in: teardownWindowRect, ctx: ctx)
    ctx.restoreGState()
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.85))
    ctx.setLineWidth(5)
    ctx.addPath(outline)
    ctx.strokePath()
}

/// Where a point in the knock video's frame lands in the window.
func teardownInWindow(_ p: CGPoint) -> CGPoint {
    CGPoint(
        x: teardownWindowRect.minX + (p.x - teardownSquare.minX) * teardownWindowScale,
        y: teardownWindowRect.minY + (p.y - teardownSquare.minY) * teardownWindowScale)
}

/// The box under the window, and where its playhead sits.
let teardownPanel = CGRect(x: 120, y: 1122, width: 660, height: 128)
let teardownPlayX = 300.0

/// Starts drawing inside the box: clipped to it, on a dark fill. Call `restoreGState` after.
func teardownOpenPanel(ctx: CGContext) {
    ctx.saveGState()
    ctx.addPath(CGPath(roundedRect: teardownPanel, cornerWidth: 14, cornerHeight: 14, transform: nil))
    ctx.clip()
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.55))
    ctx.fill(teardownPanel)
}

func teardownPlayhead(ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 1, alpha: 1))
    ctx.fill(CGRect(x: teardownPlayX - 2, y: teardownPanel.minY, width: 4, height: teardownPanel.height))
}

/// A line every beat, brighter every bar, scrolling at `perSecond`.
func teardownBeatGrid(_ t: Double, perSecond: Double, ctx: CGContext) {
    for beat in Int((t - 3) * 2)...Int((t + 6) * 2) {
        let bar = beat % 4 == 0
        let x = teardownPlayX + (Double(beat) / 2 - t) * perSecond
        ctx.setFillColor(CGColor(gray: 1, alpha: bar ? 0.3 : 0.1))
        ctx.fill(
            CGRect(x: x - (bar ? 1.5 : 1), y: teardownPanel.minY, width: bar ? 3 : 2, height: teardownPanel.height))
    }
}

// MARK: - Curves

/// 35 to 38 s: a dot for each of the yarn's last frames over the window, and a graph of how high it is, one dot a
/// frame, past and still to come.
func teardownCurves(_ t: Double, ctx: CGContext) {
    let shot = teardownShot(t)
    let kt = teardownKnockTime(t)
    let trail = 18
    for k in stride(from: trail - 1, through: 0, by: -1) {
        guard let yarn = knockYarn(kt - Double(k) / fps) else { continue }
        let q = teardownInWindow(onScreen(yarn.centre, shot: shot, t: kt, screen: screen))
        let fade = 1 - Double(k) / Double(trail)
        let r = 3 + 5 * fade
        ctx.setFillColor(accent.copy(alpha: fade)!)
        ctx.fillEllipse(in: CGRect(x: q.x - r, y: q.y - r, width: 2 * r, height: 2 * r))
    }
    teardownOpenPanel(ctx: ctx)
    let perSecond = 150.0
    // How high the yarn is above where it rests, up to 50 points, bottom to top of the box.
    func y(_ at: Double) -> Double? {
        guard let yarn = knockYarn(at) else { return nil }
        let u = clamp01((knockYarnRest - yarn.centre.y) / 50)
        return teardownPanel.maxY - 14 - u * (teardownPanel.height - 28)
    }
    let now = (kt * fps).rounded(.down) / fps
    for n in -Int(2 * fps)...Int(3 * fps) {
        let at = now + Double(n) / fps
        guard let py = y(at) else { continue }
        let past = at <= kt
        let r = past ? 3.0 : 2.0
        ctx.setFillColor(past ? accent : CGColor(gray: 1, alpha: 0.35))
        let px = teardownPlayX + (at - kt) * perSecond
        ctx.fillEllipse(in: CGRect(x: px - r, y: py - r, width: 2 * r, height: 2 * r))
    }
    teardownPlayhead(ctx: ctx)
    if let py = y(kt) {
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: teardownPlayX - 8, y: py - 8, width: 16, height: 16))
    }
    ctx.restoreGState()
}

// MARK: - Filters

/// The filters that wipe on, one a beat: a warm sunset, black and white film, a cold blue, and a shallow focus with
/// a glow.
let teardownLooks: [Look] = [
    Look(
        grade: Grade(
            gain: (1.22, 0.98, 0.72), lift: (0.05, 0.02, 0), saturation: 1.15, contrast: 1.08, exposure: -0.05),
        bloom: 0.6, grain: 0.06, vignette: 1.3),
    Look(
        grade: Grade(gain: (1, 1, 1), lift: (0.02, 0.02, 0.02), saturation: 0, contrast: 1.35, exposure: -0.1),
        bloom: 0.2, grain: 0.22, vignette: 2),
    Look(
        grade: Grade(gain: (0.86, 0.97, 1.2), lift: (0.01, 0.03, 0.07), saturation: 0.55, contrast: 1.1),
        grain: 0.08, vignette: 1.4),
    Look(grade: .day, backgroundBlur: 16, dockBlur: 6, bloom: 0.9, grain: 0.04),
]

/// The knock video's frame at `t` through filter `i`, or with no filter for -1.
func teardownFiltered(_ t: Double, _ i: Int) -> CGImage {
    var shot = teardownShot(t)
    shot.look = i < 0 ? nil : teardownLooks[i]
    return teardownRender(shot, t)
}

/// 38 to 40 s: each beat, a new filter wipes across the frame from the left behind a white edge.
func teardownFilters(_ t: Double, ctx: CGContext) {
    let i = TeardownCue.filters.lastIndex { $0 <= t }!
    let wipe = easeInOut(clamp01((t - TeardownCue.filters[i]) / 0.25))
    let edge = wipe * width
    teardownFill(teardownFiltered(t, i - 1), t: t, ctx: ctx)
    guard wipe > 0 else { return }
    ctx.saveGState()
    ctx.clip(to: CGRect(x: 0, y: 0, width: edge, height: height))
    teardownFill(teardownFiltered(t, i), t: t, ctx: ctx)
    ctx.restoreGState()
    if wipe < 1 {
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.fill(CGRect(x: edge - 4, y: 0, width: 8, height: height))
    }
}

// MARK: - Cues and sounds

/// Every moment in the knock video that the picture and the sound share, how big its tick is, and whether it is a
/// swat.
let teardownKnockCues: [(at: Double, size: Double, swat: Bool)] = {
    var cues: [(Double, Double, Bool)] = []
    for knock in knocks {
        cues.append((knock.at < 0 ? knock.at + duration : knock.at, 1, true))
        cues.append((knock.at + knock.flight, 0.6, false))
        cues.append((knock.fetch.grab, 0.4, false))
        cues.append((knock.fetch.arrive, 0.5, false))
    }
    cues.append((KnockCue.warn, 0.5, false))
    cues.append((KnockCue.drop, 1, true))
    cues.append((KnockCue.drop + KnockCue.pounce, 0.6, false))
    cues += KnockCue.juggles.map { ($0, 0.5, true) }
    cues.append((KnockCue.away, 0.8, true))
    return cues
}()

/// The cues of all 3 plays, in the teardown's time.
let teardownCues: [(at: Double, size: Double, swat: Bool)] = (0..<3).flatMap { play in
    teardownKnockCues.map { ($0.at + Double(play) * duration, $0.size, $0.swat) }
}

/// 40 to 48 s: the beat grid and every cue scrolling past a playhead, each tick flashing as it plays. From 44 s a
/// lane under the ticks draws each cue's sound as a burst that dies away.
func teardownStrip(_ t: Double, ctx: CGContext) {
    let perSecond = 90.0
    func x(_ at: Double) -> Double { teardownPlayX + (at - t) * perSecond }
    let split = easeInOut(clamp01((t - TeardownCue.sounds) / 0.25))
    let tickY = lerp(teardownPanel.midY, teardownPanel.minY + 34, split)
    let waveY = teardownPanel.maxY - 32
    teardownOpenPanel(ctx: ctx)
    teardownBeatGrid(t, perSecond: perSecond, ctx: ctx)
    for cue in teardownCues where abs(cue.at - t) < 6 {
        let since = t - cue.at
        let flash = since >= 0 ? exp(-since * 8) : 0
        let h = (24 + (36 - 14 * split) * cue.size) * (1 + 0.4 * flash)
        let w = 10 + 6 * flash
        let colour =
            cue.swat
            ? accent.copy(alpha: 0.75 + 0.25 * flash)! : CGColor(gray: 0.85 + 0.15 * flash, alpha: 0.6 + 0.4 * flash)
        ctx.setFillColor(colour)
        let tick = CGRect(x: x(cue.at) - w / 2, y: tickY - h / 2, width: w, height: h)
        ctx.addPath(CGPath(roundedRect: tick, cornerWidth: w / 2, cornerHeight: w / 2, transform: nil))
        ctx.fillPath()
        guard split > 0 else { continue }
        // The cue's sound: a burst of noise that dies away, a bar every 4 pixels.
        for (n, dx) in stride(from: 0.0, to: 40, by: 4).enumerated() {
            let a = cue.size * exp(-dx / 12) * (0.45 + 0.55 * hash(Int(cue.at * 1000) + n))
            let bar = 26 * a * split
            ctx.setFillColor(
                CGColor(srgbRed: 0.45, green: 0.8, blue: 1, alpha: x(cue.at) + dx < teardownPlayX ? 1 : 0.4))
            ctx.fill(CGRect(x: x(cue.at) + dx - 1.5, y: waveY - bar, width: 3, height: 2 * bar))
        }
    }
    teardownPlayhead(ctx: ctx)
    ctx.restoreGState()
}

// MARK: - Notes

/// 48 to 54 s: the theme as a piano roll scrolling past the playhead: the drums along the top, the tune in the
/// middle and the bass along the bottom, each note lighting up as it plays. The drums, bass and tune stop for the
/// build, as they do in the music.
func teardownNotes(_ t: Double, ctx: CGContext) {
    let perSecond = 120.0
    let m = t - 2 * duration
    func x(_ at: Double) -> Double { teardownPlayX + (at - m) * perSecond }
    let tunes = Score.melody.flatMap { $0.compactMap { $0 } }
    let (low, high) = (Double(tunes.min()!), Double(tunes.max()!))
    let tuneTop = teardownPanel.minY + 30
    let tuneBottom = teardownPanel.maxY - 34
    let quiet = Music.breakdown..<Music.drop
    teardownOpenPanel(ctx: ctx)
    teardownBeatGrid(m, perSecond: perSecond, ctx: ctx)
    func note(_ at: Double, length: Double, y: Double, h: Double, colour: CGColor) {
        let playing = m >= at && m < at + length
        let rect = CGRect(x: x(at), y: y - h / 2, width: length * perSecond - 3, height: h)
        ctx.setFillColor(playing ? CGColor(gray: 1, alpha: 1) : colour)
        ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 3, cornerHeight: 3, transform: nil))
        ctx.fillPath()
    }
    for bar in max(0, Int((m - 3) / 2))...min(9, Int((m + 6) / 2)) {
        let chord = Score.form[bar]
        for step in 0..<8 {
            let at = Double(bar) * 2 + Double(step) * 0.25
            guard !quiet.contains(at) else { continue }
            if step % 2 == 0 {
                note(at, length: 0.12, y: teardownPanel.minY + 14, h: 10, colour: CGColor(gray: 0.85, alpha: 0.7))
            }
            let bassY = teardownPanel.maxY - 20 - Double(step % 2) * 8
            note(at, length: 0.24, y: bassY, h: 7, colour: CGColor(srgbRed: 0.45, green: 0.8, blue: 1, alpha: 0.85))
            if let tune = Score.melody[chord][step] {
                let y = tuneBottom - (Double(tune) - low) / (high - low) * (tuneBottom - tuneTop)
                note(at, length: 0.24, y: y, h: 8, colour: accent)
            }
        }
    }
    teardownPlayhead(ctx: ctx)
    ctx.restoreGState()
}

// MARK: - Parts

/// The whole desktop screenshot on its own, with its own Dock.
func teardownBareDesktop(_ t: Double) -> CGImage { teardownRender(teardownWideShot(t), t, parts: [.desktop]) }

/// 2 to 4 s: the frame fades to the bare desktop screenshot.
func teardownScreenshot(_ t: Double, ctx: CGContext) {
    teardownFill(teardownBareDesktop(t), t: t, ctx: ctx)
    ctx.saveGState()
    ctx.setAlpha(1 - easeInOut(clamp01((t - TeardownCue.screenshot) / 0.3)))
    teardownFill(teardownFrame(t), t: t, ctx: ctx)
    ctx.restoreGState()
}

/// 4 to 6 s: the Dock's icons pop in one by one over the dimmed screenshot, as the build takes them from the Mac.
func teardownIcons(_ t: Double, ctx: CGContext) {
    teardownFill(teardownBareDesktop(t), t: t, ctx: ctx)
    ctx.setFillColor(teardownBackground.copy(alpha: 0.8)!)
    ctx.fill(teardownFull)
    let size = 140.0
    for (i, name) in (MacDock.apps + ["trash"]).enumerated() {
        let pop = clamp01((t - TeardownCue.icons - 0.1 * Double(i)) / 0.2)
        guard pop > 0 else { continue }
        let row = i / 4
        let x = row == 3 ? width / 2 - 90 : 210 + 160 * Double(i % 4)
        let centre = CGPoint(x: x, y: 600 + 160 * Double(row))
        let s = size * easeOutBack(pop)
        ctx.saveGState()
        ctx.interpolationQuality = .high
        drawImage(
            sprite("dock-\(name)"), in: CGRect(x: centre.x - s / 2, y: centre.y - s / 2, width: s, height: s), ctx: ctx)
        ctx.restoreGState()
    }
}

/// Where the big sprites sit, and how many video pixels each of their pixels takes.
let teardownSpriteCentre = CGPoint(x: 450, y: 840)
let teardownBlock = 20.0

/// Draws one of the app's sprites with each of its pixels `block` video pixels wide, centred on `centre`, flipped
/// by `flip` from 1 to -1, and smoothed or sharp.
func teardownBigSprite(
    _ name: String, at centre: CGPoint, block: Double, flip: Double = 1, smooth: Bool = false, ctx: CGContext
) {
    let image = sprite(name)
    let w = Double(image.width) * block
    let h = Double(image.height) * block
    ctx.saveGState()
    ctx.translateBy(x: centre.x, y: centre.y)
    ctx.scaleBy(x: flip, y: 1)
    ctx.interpolationQuality = smooth ? .high : .none
    drawImage(image, in: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), ctx: ctx)
    ctx.restoreGState()
}

/// The ginger cat sitting, big, with its eyes `lift` video pixels above where they sit on its face.
func teardownSittingCat(
    block: Double, lift: Double = 0, gaze: (Int, Int) = (0, 0), smooth: Bool = false, ctx: CGContext
) {
    let centre = teardownSpriteCentre
    teardownBigSprite("cat-ginger-sit-0", at: centre, block: block, smooth: smooth, ctx: ctx)
    let eyes = sprite(
        Coat.ginger.face("eyes-open-\(["left", "middle", "right"][gaze.0 + 1])-\(["up", "middle", "down"][gaze.1 + 1])")
    )
    let corner = CGPoint(x: centre.x - 16 * block, y: centre.y - 16 * block)
    ctx.saveGState()
    ctx.interpolationQuality = smooth ? .high : .none
    for eyeX in [9.0, 18.0] {
        let rect = CGRect(
            x: corner.x + eyeX * block, y: corner.y + 10 * block - lift, width: Double(eyes.width) * block,
            height: Double(eyes.height) * block)
        drawImage(eyes, in: rect, ctx: ctx)
    }
    ctx.restoreGState()
}

/// A faint line between each of the big sprite's pixels.
func teardownPixelGrid(block: Double, alpha: Double, ctx: CGContext) {
    guard alpha > 0 else { return }
    let side = 32 * block
    let left = teardownSpriteCentre.x - side / 2
    let top = teardownSpriteCentre.y - side / 2
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.12 * alpha))
    for k in 0...32 {
        ctx.fill(CGRect(x: left + Double(k) * block - 1, y: top, width: 2, height: side))
        ctx.fill(CGRect(x: left, y: top + Double(k) * block - 1, width: side, height: 2))
    }
}

/// A label in pixel text, centred on `x`.
func teardownLabel(_ text: String, x: Double, y: Double, px: Double = 6, alpha: Double = 1, ctx: CGContext) {
    drawPixelText(
        text, at: CGPoint(x: x - pixelTextWidth(text, px: px) / 2, y: y), px: px,
        colour: CGColor(gray: 1, alpha: 0.9 * alpha), ctx: ctx)
}

/// 6 to 8 s: the sitting sprite at its real size, then growing until each of its pixels is a block, with a grid.
func teardownSprite(_ t: Double, ctx: CGContext) {
    let grow = easeInOut(clamp01((t - TeardownCue.sprite - 0.4) / 0.6))
    let block = lerp(1, teardownBlock, grow)
    teardownSittingCat(block: block, ctx: ctx)
    teardownPixelGrid(block: block, alpha: clamp01((t - TeardownCue.sprite - 1.1) / 0.3), ctx: ctx)
    teardownLabel("actual size", x: teardownSpriteCentre.x, y: teardownSpriteCentre.y + 40, alpha: 1 - grow, ctx: ctx)
}

/// 8 to 10 s: the left half of the big sprite smoothed, as a photo would be, and the right half sharp.
func teardownSmoothing(_ t: Double, ctx: CGContext) {
    let split = easeInOut(clamp01((t - TeardownCue.smoothing) / 0.3))
    let edge = lerp(teardownSpriteCentre.x - 16 * teardownBlock, teardownSpriteCentre.x, split)
    teardownSittingCat(block: teardownBlock, ctx: ctx)
    ctx.saveGState()
    ctx.clip(to: CGRect(x: 0, y: 0, width: edge, height: height))
    ctx.setFillColor(teardownBackground)
    ctx.fill(teardownFull)
    teardownSittingCat(block: teardownBlock, smooth: true, ctx: ctx)
    ctx.restoreGState()
    ctx.setFillColor(CGColor(gray: 1, alpha: split))
    ctx.fill(
        CGRect(
            x: edge - 3, y: teardownSpriteCentre.y - 16 * teardownBlock, width: 6, height: 32 * teardownBlock))
    let y = teardownSpriteCentre.y + 16 * teardownBlock + 30
    teardownLabel("smoothed", x: teardownSpriteCentre.x - 160, y: y, alpha: split, ctx: ctx)
    teardownLabel("sharp", x: teardownSpriteCentre.x + 160, y: y, alpha: split, ctx: ctx)
}

/// 10 to 12 s: the walk playing, big, over its 4 frames in a row, the one showing outlined.
func teardownWalk(_ t: Double, ctx: CGContext) {
    let frame = Int(t / 0.12) % 4
    teardownBigSprite("cat-ginger-walk-\(frame)", at: CGPoint(x: 450, y: 690), block: 14, ctx: ctx)
    let block = 4.0
    for k in 0..<4 {
        let appear = easeOutBack(clamp01((t - TeardownCue.walk - 0.1 * Double(k)) / 0.2))
        let centre = CGPoint(x: 450 + (Double(k) - 1.5) * 168, y: 1080)
        teardownBigSprite("cat-ginger-walk-\(k)", at: centre, block: block * appear, ctx: ctx)
        let box = CGRect(x: centre.x - 76, y: centre.y - 76, width: 152, height: 152)
        let path = CGPath(roundedRect: box, cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.addPath(path)
        ctx.setStrokeColor(k == frame ? accent : CGColor(gray: 1, alpha: 0.25 * appear))
        ctx.setLineWidth(k == frame ? 6 : 3)
        ctx.strokePath()
    }
}

/// 12 to 14 s: the eyes lift off the face in a box and look all round, then drop back in on the drop.
func teardownEyes(_ t: Double, ctx: CGContext) {
    let up = easeOutBack(clamp01((t - TeardownCue.eyes) / 0.3))
    let down = easeIn(clamp01((t - TeardownCue.eyesBack) / 0.15))
    let lift = 150 * up * (1 - down)
    let step = Int((t - TeardownCue.eyes - 0.3) / 0.17)
    let gaze = step < 0 ? (0, 0) : teardownGazes[min(step, teardownGazes.count - 1)]
    teardownSittingCat(block: teardownBlock, lift: lift, gaze: gaze, ctx: ctx)
    let corner = CGPoint(x: teardownSpriteCentre.x - 16 * teardownBlock, y: teardownSpriteCentre.y - 16 * teardownBlock)
    let box = CGRect(
        x: corner.x + 8 * teardownBlock, y: corner.y + 9 * teardownBlock - lift, width: 16 * teardownBlock,
        height: 8 * teardownBlock)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.8 * up * (1 - down)))
    ctx.setLineWidth(4)
    ctx.setLineDash(phase: 0, lengths: [16, 10])
    ctx.stroke(box)
    ctx.setLineDash(phase: 0, lengths: [])
}

/// 16 to 18 s: the knock video with the cat in another coat each beat.
func teardownCoats(_ t: Double, ctx: CGContext) {
    let coats: [Coat] = [.calico, .black, .brownTabby, .ginger]
    var shot = teardownShot(t)
    shot.coat = coats[TeardownCue.coats.lastIndex { $0 <= t }!]
    teardownFill(teardownRender(shot, t), t: t, ctx: ctx)
}

/// 18 to 20 s: the walk, big, turning round each beat by flipping the same sprite.
func teardownFlips(_ t: Double, ctx: CGContext) {
    let i = TeardownCue.flips.lastIndex { $0 <= t }!
    let facing = i % 2 == 0 ? 1.0 : -1.0
    let turn = i == 0 ? 1 : easeInOut(clamp01((t - TeardownCue.flips[i]) / 0.15))
    teardownBigSprite(
        "cat-ginger-walk-\(Int(t / 0.12) % 4)", at: teardownSpriteCentre, block: 16, flip: facing * (2 * turn - 1),
        ctx: ctx)
}

// MARK: - Transitions

/// 56 to 58 s: the shot switches between the knock video's own camera and a close-up each beat: a cut in, a flash
/// out, a whip in and a dissolve out.
func teardownTransitions(_ t: Double, ctx: CGContext) {
    let flash = TeardownCue.transitions[1]
    let whip = TeardownCue.transitions[2]
    let dissolve = TeardownCue.transitions[3]
    if t < flash {
        teardownFill(teardownShoot(t, teardownCloseCamera), t: t, ctx: ctx)
    } else if t < whip - 0.15 {
        teardownFill(teardownFrame(t), t: t, ctx: ctx)
        ctx.setFillColor(CGColor(gray: 1, alpha: exp(-(t - flash) * 9)))
        ctx.fill(teardownFull)
    } else if t < whip {
        // A fast push in from wide to close, blurred sideways as it goes.
        let u = easeIn((t - (whip - 0.15)) / 0.15)
        let image = teardownShoot(t) { shot in
            let close = teardownCloseCamera(shot)
            return Camera(
                x: lerp(shot.camera.x, close.x, u), zoom: lerp(shot.camera.zoom, close.zoom, u), below: 200,
                middle: lerp(shot.camera.middle ?? 703, close.middle ?? 715, u))
        }
        let source = CIImage(cgImage: image)
        let blurred = source.clampedToExtent().applyingFilter(
            "CIMotionBlur", parameters: [kCIInputRadiusKey: 80 * u, kCIInputAngleKey: 0]
        ).cropped(to: source.extent)
        teardownFill(filmContext.createCGImage(blurred, from: source.extent)!, t: t, ctx: ctx)
    } else {
        teardownFill(teardownShoot(t, teardownCloseCamera), t: t, ctx: ctx)
        guard t >= dissolve else { return }
        ctx.saveGState()
        ctx.setAlpha(easeInOut(clamp01((t - dissolve) / 0.4)))
        teardownFill(teardownFrame(t), t: t, ctx: ctx)
        ctx.restoreGState()
    }
}

// MARK: - The scene

func teardownScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in teardownDraw(t, ctx: ctx) }
    return shot
}

/// Draws the whole teardown frame at `t`, over the world, in video pixels.
func teardownDraw(_ t: Double, ctx: CGContext) {
    let cue = TeardownCue.self
    ctx.setFillColor(teardownBackground)
    ctx.fill(teardownFull)
    switch t {
    case ..<cue.screenshot:
        teardownFill(teardownFrame(t), t: t, ctx: ctx)
    case ..<cue.icons:
        teardownScreenshot(t, ctx: ctx)
    case ..<cue.sprite:
        teardownIcons(t, ctx: ctx)
    case ..<cue.smoothing:
        teardownSprite(t, ctx: ctx)
    case ..<cue.walk:
        teardownSmoothing(t, ctx: ctx)
    case ..<cue.eyes:
        teardownWalk(t, ctx: ctx)
    case ..<cue.app:
        teardownEyes(t, ctx: ctx)
    case ..<cue.coats[0]:
        teardownFill(teardownFrame(t), jolt: shake(t, cue.app, 20), t: t, ctx: ctx)
    case ..<cue.flips[0]:
        teardownCoats(t, ctx: ctx)
    case ..<cue.frames:
        teardownFlips(t, ctx: ctx)
    case ..<cue.splits[0]:
        teardownFlipbook(t, ctx: ctx)
    case ..<cue.slam:
        teardownStack(t, ctx: ctx)
    case ..<cue.camera:
        teardownFill(teardownFrame(t), jolt: shake(t, cue.slam, 20), t: t, ctx: ctx)
    case ..<cue.zoomIn:
        teardownCamera(t, ctx: ctx)
    case ..<cue.curves:
        teardownFill(teardownShoot(t, teardownCloseCamera), t: t, ctx: ctx)
    case ..<cue.filters[0]:
        teardownWindow(teardownFrame(t), ctx: ctx)
        teardownCurves(t, ctx: ctx)
    case ..<cue.timing:
        teardownFilters(t, ctx: ctx)
    case ..<cue.notes:
        teardownWindow(teardownFrame(t), ctx: ctx)
        teardownStrip(t, ctx: ctx)
    case ..<cue.drop:
        teardownWindow(teardownFrame(t), ctx: ctx)
        teardownNotes(t, ctx: ctx)
    case ..<cue.transitions[0]:
        teardownFill(teardownFrame(t), jolt: shake(t, cue.drop, 20), t: t, ctx: ctx)
    case ..<cue.end:
        teardownTransitions(t, ctx: ctx)
    default:
        teardownFill(teardownFrame(t), t: t, ctx: ctx)
    }
}

#endif

// MARK: - Sound

#if SOUND

/// The theme 3 times.
func teardownMusic(_ parts: Set<Part>) -> Track {
    let track = Track(seconds: TeardownVideo().length)
    let theme = music(parts)
    for play in 0..<3 { track.mix(theme, from: 0, length: duration, at: Double(play) * duration) }
    return track
}

extension Effects {
    /// The knock video's sound 3 times, with a whoosh or a tick on each step's moves and cuts.
    func teardown() {
        let cue = TeardownCue.self
        knock()
        for play in 1..<3 {
            let again = Effects(seconds: duration + 1)
            again.knock()
            track.mix(again.track, from: 0, length: duration, at: Double(play) * duration)
        }
        whoosh(cue.screenshot, length: 0.3, gain: 0.2)
        for i in 0..<13 { tick(cue.icons + 0.1 * Double(i), gain: 0.15) }
        whoosh(cue.sprite + 0.4, length: 0.6, gain: 0.2)
        whoosh(cue.smoothing, length: 0.3, gain: 0.2)
        tick(cue.walk, gain: 0.25)
        whoosh(cue.eyes, length: 0.3, gain: 0.25)
        for step in 0..<teardownGazes.count { tick(cue.eyes + 0.3 + 0.17 * Double(step), gain: 0.08) }
        whoosh(cue.eyesBack, length: 0.15, gain: 0.35)
        for at in cue.coats.dropFirst() { tick(at, gain: 0.25) }
        for at in cue.flips.dropFirst() { whoosh(at, length: 0.15, gain: 0.2) }
        whoosh(cue.frames, length: 0.2, gain: 0.3)
        whoosh(cue.splits[0], length: 0.2, gain: 0.3)
        for at in cue.splits.dropFirst() { tick(at, gain: 0.3) }
        whoosh(cue.slam - 0.15, length: 0.15, gain: 0.35)
        tick(cue.camera, gain: 0.3)
        whoosh(cue.zoom, length: 1, gain: 0.15)
        whoosh(cue.zoomIn - 0.15, length: 0.15, gain: 0.35)
        tick(cue.curves, gain: 0.25)
        for at in cue.filters.dropFirst() { whoosh(at, length: 0.25, gain: 0.2) }
        for at in [cue.timing, cue.sounds, cue.notes] { tick(at, gain: 0.25) }
        tick(cue.transitions[0], gain: 0.3)
        whoosh(cue.transitions[2] - 0.15, length: 0.15, gain: 0.3)
        whoosh(cue.transitions[3], length: 0.4, gain: 0.15)
    }
}

#endif
