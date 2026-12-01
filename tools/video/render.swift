// Renders a 20-second vertical video of Kitty, for TikTok and other short-video apps.
// The cat is drawn from the app's own sprites, sitting on the Dock of a real desktop screenshot.
// Run it through tools/video/make-video.sh, which builds this file and encodes the output with ffmpeg.
//
//   render frames <repo> <screenshot>            raw RGBA frames, 1080x1920 at 30 fps, to standard output
//   render audio <repo> <screenshot> <out-dir>   music.wav, sfx.wav and one file per instrument, 48 kHz stereo

import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO

// MARK: - Settings

let videoWidth = 1080
let videoHeight = 1920
let fps = 30.0
let duration = 20.0
let sampleRate = 48_000.0

// The desktop is laid out in screen points. The screenshot is a Retina capture: 2 pixels to a point.
// The Dock positions below are measured from the screenshot this was made with.
let pixelsPerPoint = 2.0
/// Points per sprite pixel, as in the app.
let spritePixel = 4.0
/// The top edge of the Dock. The cat sits on it.
let ground = 755.0
/// Left edge of the cat's frame when it sits at home, above the Trash.
let home = 180.0
/// The middle of the cat's face when it sits at home.
let faceOffset = CGPoint(x: 64, y: -76)

let accent = CGColor(srgbRed: 0.96, green: 0.42, blue: 0.0, alpha: 1)
let ink = CGColor(srgbRed: 0.07, green: 0.07, blue: 0.08, alpha: 1)

// MARK: - Arguments and images

let arguments = CommandLine.arguments
guard arguments.count >= 4, ["frames", "audio"].contains(arguments[1]) else {
    FileHandle.standardError.write("usage: render frames|audio <repo> <screenshot> [out-dir]\n".data(using: .utf8)!)
    exit(2)
}
let mode = arguments[1]
let repo = URL(fileURLWithPath: arguments[2])

func loadImage(_ url: URL) -> CGImage {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
        let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { fatalError("Cannot read the image at \(url.path)") }
    return image
}

var spriteCache: [String: CGImage] = [:]

/// A sprite from the app's asset catalog, by its asset name.
func sprite(_ name: String) -> CGImage {
    if let image = spriteCache[name] { return image }
    let folder = repo.appendingPathComponent("Kitty/Assets.xcassets/Cat/\(name).imageset")
    guard
        let file = try? FileManager.default.contentsOfDirectory(atPath: folder.path).first(where: {
            $0.hasSuffix(".png")
        })
    else { fatalError("The asset catalog has no image called \(name)") }
    let image = loadImage(folder.appendingPathComponent(file))
    spriteCache[name] = image
    return image
}

// MARK: - Maths

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint { CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t)) }
func easeInOut(_ t: Double) -> Double { t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2 }
func easeOut(_ t: Double) -> Double { 1 - pow(1 - t, 3) }
func easeIn(_ t: Double) -> Double { t * t * t }
func easeOutBack(_ t: Double) -> Double { 1 + 2.70158 * pow(t - 1, 3) + 1.70158 * pow(t - 1, 2) }

/// A value that moves from `a` to `b` between two times.
func ramp(_ t: Double, _ t0: Double, _ t1: Double, _ a: Double, _ b: Double, _ ease: (Double) -> Double = easeInOut)
    -> Double
{
    lerp(a, b, ease(clamp01((t - t0) / (t1 - t0))))
}

struct Key {
    let t: Double
    let p: CGPoint
    var ease: (Double) -> Double = easeInOut
    init(_ t: Double, _ x: Double, _ y: Double, _ ease: @escaping (Double) -> Double = easeInOut) {
        self.t = t
        self.p = CGPoint(x: x, y: y)
        self.ease = ease
    }
}

/// A point that moves through keyframes. Each key's easing shapes the move into it.
func path(_ keys: [Key], _ t: Double) -> CGPoint {
    if t <= keys[0].t { return keys[0].p }
    for (a, b) in zip(keys, keys.dropFirst()) where t <= b.t {
        return lerp(a.p, b.p, b.ease((t - a.t) / (b.t - a.t)))
    }
    return keys[keys.count - 1].p
}

/// The frame a clip shows `t` seconds after it starts, or nil before it starts or after it ends.
func clipFrame(_ frames: [Int], _ times: [Double], _ t: Double) -> Int? {
    guard t >= 0 else { return nil }
    var end = 0.0
    for (frame, time) in zip(frames, times) {
        end += time
        if t < end { return frame }
    }
    return nil
}

func clipFrame(_ frames: [Int], every time: Double, _ t: Double) -> Int? {
    clipFrame(frames, Array(repeating: time, count: frames.count), t)
}

/// The app's pat hop: a quick rise, then a bouncy settle. In sprite pixels, whole ones like the app.
func hop(_ since: Double, height: Double = 4) -> Double {
    guard since >= 0 else { return 0 }
    if since < 0.12 { return (height * easeOut(since / 0.12)).rounded() }
    let u = since - 0.12
    guard u < 0.45 else { return 0 }
    return max(0, height * exp(-u * 8) * cos(u * 20)).rounded()
}

/// A short zoom-in on a beat, fading out.
func punch(_ t: Double, _ at: Double, _ amount: Double = 0.1) -> Double {
    t >= at ? amount * exp(-(t - at) * 9) : 0
}

/// Camera shake in video pixels, fading over 0.3 seconds.
func shake(_ t: Double, _ at: Double, _ amount: Double = 16) -> Double {
    t >= at && t < at + 0.3 ? amount * (1 - (t - at) / 0.3) : 0
}

/// A repeatable pseudo-random number from 0 to 1.
func hash(_ n: Int) -> Double {
    var x = UInt64(truncatingIfNeeded: n &* 2_654_435_761 &+ 1_013_904_223)
    x ^= x >> 13
    x = x &* 0x5bd1_e995
    x ^= x >> 15
    return Double(x % 10_000) / 10_000
}

// MARK: - The cat

enum Coat: String {
    case ginger, calico, black
    case brownTabby = "brown-tabby"

    var mouthPrefix: String {
        switch self {
        case .ginger, .calico: "cat-mouth"
        case .black: "cat-black-mouth"
        case .brownTabby: "cat-brown-tabby-mouth"
        }
    }
}

enum Eyes {
    case gaze(Int, Int)
    case named(String)
}

/// One drawing of the cat, as the app's `Pose` describes it.
struct Pose {
    var animation = "sit"
    var frame = 0
    var flipped = false
    var eyes: Eyes? = nil
    var mouth: String? = nil
    var effects: [String] = []
    var effectsRise = 0
    var offsetX = 0
    /// Sprite pixels above the ground.
    var lift = 0.0
}

/// The columns of each animation's bottom row that get a ground shadow, from CatArt.swift.
let shadows: [String: Range<Int>] = [
    "sit": 6..<30, "swat-left": 6..<30, "swat-right": 6..<30, "groom": 6..<30, "knead": 6..<30,
    "crouch": 6..<30, "sleep": 5..<30, "walk": 3..<27, "stretch": 3..<29, "leap": 3..<29,
]

/// Effects by name, placed on the app's window grid: 10 rows above the 32-pixel frame.
let effectPlaces: [String: [(String, Int, Int)]] = [
    "heart": [("cat-effect-heart-0", 13, 2)],
    "purr": [("cat-effect-purr-0", 22, 5)],
    "sleep": [("cat-effect-sleep-0", 15, 15), ("cat-effect-sleep-1", 20, 7)],
]

/// Where the cat looks, as the app decides it: wide pupils when the cursor is close, else towards it.
func eyes(lookingAt cursor: CGPoint?, catX: Double) -> Eyes {
    guard let cursor else { return .gaze(0, 0) }
    let dx = cursor.x - (catX + faceOffset.x)
    let dy = cursor.y - (ground + faceOffset.y)
    if hypot(dx, dy) < 150 { return .named("hunting") }
    func step(_ v: Double) -> Int { v > 40 ? 1 : v < -40 ? -1 : 0 }
    return .gaze(step(dx), step(dy))
}

// MARK: - Shots

struct Camera {
    var x: Double
    var zoom: Double
    /// Nil puts the cat's feet low in the frame, under the captions, with the Dock below.
    var y: Double? = nil
}

struct Burst {
    let at: CGPoint
    let age: Double
    let seed: Int
}

/// Everything drawn in one frame.
struct Shot {
    var coat = Coat.ginger
    var catX = home
    var pose = Pose()
    var effectScale = 1.0
    var cursor: CGPoint? = nil
    var cursorPress = 0.0
    var ripples: [(CGPoint, Double)] = []
    var camera = Camera(x: home + faceOffset.x, zoom: 2.4)
    var shake = 0.0
    var flash = 0.0
    var night = 0.0
    var speedLines = false
    var dust: [Burst] = []
}

let swatClip = ([0, 1, 2, 3, 4], [0.14, 0.07, 0.07, 0.16, 0.12])
let swish = [1, 0, 2, 0]

func clicks(_ times: [Double], at point: CGPoint, _ t: Double, into shot: inout Shot) {
    for click in times where t >= click {
        let age = t - click
        if age < 0.1 { shot.cursorPress = 1 - age / 0.1 }
        if age < 0.4 { shot.ripples.append((point, age)) }
    }
}

/// 0 to 3 s. The cursor creeps up and gets swatted, twice. The swipes hit on the beat.
func hook(_ t: Double) -> Shot {
    var shot = Shot()
    shot.cursor = path(
        [
            Key(0, 430, 615), Key(0.55, 306, 668, easeOut), Key(1.02, 306, 668), Key(1.2, 334, 606, easeOut),
            Key(1.6, 334, 606), Key(2.15, 300, 672), Key(2.52, 300, 672), Key(2.75, 440, 560, easeOut),
        ], t)
    shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    if let frame = clipFrame(swatClip.0, swatClip.1, t - 0.79) ?? clipFrame(swatClip.0, swatClip.1, t - 2.29) {
        shot.pose = Pose(animation: "swat-right", frame: frame)
    } else if let frame = clipFrame(swish, every: 0.18, t - 1.45) {
        shot.pose.frame = frame
    }
    shot.camera.zoom = 2.4 + punch(t, 1.0) + punch(t, 2.5, 0.14)
    shot.shake = shake(t, 1.0) + shake(t, 2.5, 22)
    return shot
}

let headPat = CGPoint(x: 238, y: 646)

/// 3 to 4.5 s. One pat: a hop, a silent meow and a heart.
func pat(_ t: Double) -> Shot {
    var shot = Shot()
    shot.cursor = path([Key(3.0, 318, 640), Key(3.38, headPat.x, headPat.y, easeOut)], t)
    clicks([3.5], at: headPat, t, into: &shot)
    if t < 3.5 {
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else {
        let since = t - 3.5
        shot.pose = Pose(eyes: .named("happy"), mouth: since < 0.6 ? "open" : nil, effects: ["heart"], lift: hop(since))
        shot.effectScale = easeOutBack(clamp01(since / 0.2))
    }
    shot.camera.zoom = ramp(t, 3.0, 4.5, 2.4, 2.65) + punch(t, 3.5, 0.06)
    return shot
}

/// 4.5 to 6 s. Three quick pats and the cat purrs, shivering a pixel side to side.
func purr(_ t: Double) -> Shot {
    var shot = Shot()
    let pats = [4.5, 4.75, 5.0]
    shot.cursor = headPat
    clicks(pats, at: headPat, t, into: &shot)
    let last = pats.last(where: { $0 <= t }) ?? pats[0]
    let since = t - last
    if t < 5.0 {
        shot.pose = Pose(eyes: .named("happy"), mouth: since < 0.2 ? "open" : nil, effects: ["heart"], lift: hop(since))
    } else {
        shot.pose = Pose(eyes: .named("happy"), effects: ["purr"], offsetX: Int(t * 20) % 2, lift: hop(since))
        shot.effectScale = easeOutBack(clamp01(since / 0.2))
    }
    shot.camera.zoom = 2.65 + (t >= 5.0 ? 0.3 * easeOut(clamp01((t - 5.0) / 0.25)) : 0) + punch(t, 4.75, 0.05)
    return shot
}

let leapStart = 7.6
let landing = 8.5
let landedX = 60.0

/// 6 to 9 s. A parked cursor: the cat crouches, wiggles and pounces, in slow motion.
func pounce(_ t: Double) -> Shot {
    var shot = Shot()
    shot.cursor = path(
        [Key(6.0, 10, 590), Key(6.4, 94, 690, easeOut), Key(landing, 94, 690), Key(8.75, 30, 600, easeOut)], t)
    let lean = ramp(t, leapStart, landing, 0, 1)
    shot.camera = Camera(x: lerp(169, 128, lean), zoom: lerp(1.7, 2.1, lean) + punch(t, landing, 0.16))
    if t < 6.6 {
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else if t < 6.88 {
        shot.pose.eyes = .named("hunting")
    } else if t < leapStart {
        shot.pose = Pose(animation: "crouch", frame: clipFrame([0, 1, 0, 1, 0, 1], every: 0.12, t - 6.88) ?? 1)
    } else if t < landing {
        // Fast take-off and landing, slow in the middle.
        let u = (t - leapStart) / (landing - leapStart)
        let progress = 0.4 * u + 0.6 * (0.5 + 4 * pow(u - 0.5, 3))
        shot.catX = lerp(home, landedX, progress)
        shot.pose = Pose(animation: "leap", flipped: true, lift: sin(.pi * progress) * 6)
    } else {
        shot.catX = landedX
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: landedX)
    }
    shot.shake = shake(t, landing, 26)
    shot.flash = t >= landing ? 0.35 * exp(-(t - landing) * 12) : 0
    if t >= leapStart { shot.dust.append(Burst(at: CGPoint(x: home + 64, y: ground), age: t - leapStart, seed: 1)) }
    if t >= landing { shot.dust.append(Burst(at: CGPoint(x: landedX + 64, y: ground), age: t - landing, seed: 2)) }
    return shot
}

/// 9 to 11 s. Zoomies along the Dock, with the camera chasing.
func zoomies(_ t: Double) -> Shot {
    var shot = Shot()
    let u = t - 9.0
    shot.catX = -30 + 205 * u
    shot.pose = Pose(animation: "walk", frame: Int(u / 0.07) % 4)
    shot.camera = Camera(x: shot.catX + 64 + 25, zoom: 1.8)
    shot.speedLines = true
    for step in 0..<8 where u >= Double(step) * 0.28 {
        let start = Double(step) * 0.28
        shot.dust.append(Burst(at: CGPoint(x: -30 + 205 * start + 40, y: ground), age: u - start, seed: 10 + step))
    }
    return shot
}

/// 11 to 13 s. A wash, from the app's grooming clip, a little faster.
func groom(_ t: Double) -> Shot {
    var shot = Shot()
    let frame = clipFrame([0, 1, 0, 1, 0, 1, 2, 3, 2, 3, 2], every: 0.18, t - 11.0) ?? 2
    shot.pose = Pose(animation: "groom", frame: frame)
    shot.camera.zoom = ramp(t, 11.0, 13.0, 2.7, 2.9)
    return shot
}

/// 13 to 16 s. Asleep in the dark, then the cursor moves: wake, yawn and stretch on the drop.
func nap(_ t: Double) -> Shot {
    var shot = Shot()
    if t < 14.05 {
        let breath = Int(max(0, t - 13.0) / 0.5) % 2
        shot.pose = Pose(animation: "sleep", frame: breath, effects: ["sleep"], effectsRise: breath)
    } else if t < 14.95 {
        shot.pose = Pose(eyes: .named("closed"), mouth: "yawn")
    } else {
        shot.pose = Pose(animation: "stretch")
    }
    if t >= 14.0 {
        shot.cursor = path(
            [Key(14.0, 430, 560), Key(14.25, 320, 610, easeOut), Key(15.2, 300, 600), Key(16.0, 312, 606)], t)
    }
    shot.night = t < 14.0 ? 0.42 : 0.42 * (1 - clamp01((t - 14.0) / 0.15))
    shot.flash = t >= 14.0 ? 0.4 * exp(-(t - 14.0) * 10) : 0
    shot.camera.zoom = (t < 14.0 ? ramp(t, 13.0, 14.0, 2.3, 2.55) : 2.3) + punch(t, 14.0, 0.15)
    shot.shake = shake(t, 14.0, 12)
    return shot
}

let roulette: [Coat] = [.calico, .black, .brownTabby, .ginger]

/// 16 to 18 s. Every coat in turn, a new one on each eighth note.
func coats(_ t: Double) -> Shot {
    var shot = Shot()
    let step = Int((t - 16.0) / 0.25)
    let since = t - 16.0 - Double(step) * 0.25
    shot.coat = roulette[step % roulette.count]
    shot.pose = Pose(
        eyes: since < 0.12 ? .named("happy") : .gaze(0, 0), mouth: step % 2 == 1 && since < 0.15 ? "open" : nil,
        lift: hop(since, height: 3))
    shot.flash = 0.3 * exp(-since * 25)
    shot.camera.zoom = 2.5 + punch(t, 16.0 + Double(step) * 0.25, 0.04)
    return shot
}

/// 18 to 20 s. The name, a blep, then the cursor creeps back in, ready for the loop to start again.
func outro(_ t: Double) -> Shot {
    var shot = Shot()
    shot.cursor = path([Key(18.0, 600, 615), Key(19.5, 600, 615), Key(20.0, 430, 615, easeIn)], t)
    if t >= 19.5 {
        shot.pose.eyes = eyes(lookingAt: shot.cursor, catX: home)
    } else {
        shot.pose.eyes = t >= 19.0 && t < 19.15 ? .named("closed") : .gaze(0, 0)
    }
    if t >= 18.35 && t < 19.4 { shot.pose.mouth = "tongue" }
    if let frame = clipFrame(swish, every: 0.18, t - 18.6) { shot.pose.frame = frame }
    return shot
}

func scene(_ t: Double) -> Shot {
    switch t {
    case ..<3: hook(t)
    case ..<4.5: pat(t)
    case ..<6: purr(t)
    case ..<9: pounce(t)
    case ..<11: zoomies(t)
    case ..<13: groom(t)
    case ..<16: nap(t)
    case ..<18: coats(t)
    default: outro(t)
    }
}

/// On-screen text, each shown until the next one. *Stars* mark words in the accent colour,
/// and a line starting with ~ is set small.
let captions: [(Double, String)] = [
    (0.0, "I made a cat\nthat lives on my Mac"),
    (1.5, "it *hates*\nmy cursor"),
    (3.0, "but it *loves*\nhead pats"),
    (4.5, "3 pats =\n*purr mode*"),
    (6.0, "so I left my\ncursor still..."),
    (leapStart, "*big mistake*"),
    (9.0, "*orange cat*\nbehavior"),
    (11.0, "mandatory\n*self-care* break"),
    (13.0, "when I ignore it:\n*nap time*"),
    (14.0, "I wiggle the mouse:\n*big stretch*"),
    (16.0, "I've drawn\n*4 cats* so far"),
    (18.0, "I called it *Critters*\n~what should it do next?"),
]

// MARK: - Drawing

let width = Double(videoWidth)
let height = Double(videoHeight)

/// Draws an image with its top-left corner at the rect's origin, in a context whose y axis points down.
func drawImage(_ image: CGImage, in rect: CGRect, flipped: Bool = false, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: flipped ? rect.maxX : rect.minX, y: rect.maxY)
    ctx.scaleBy(x: flipped ? -1 : 1, y: -1)
    ctx.draw(image, in: CGRect(origin: .zero, size: rect.size))
    ctx.restoreGState()
}

func drawSprite(_ name: String, x: Double, y: Double, flipped: Bool = false, scale: Double = 1, ctx: CGContext) {
    let image = sprite(name)
    let w = Double(image.width) * spritePixel
    let h = Double(image.height) * spritePixel
    // Scale about the sprite's middle, for the pop-in of effects.
    let rect = CGRect(x: x + w * (1 - scale) / 2, y: y + h * (1 - scale) / 2, width: w * scale, height: h * scale)
    drawImage(image, in: rect, flipped: flipped, ctx: ctx)
}

/// The cat, drawn as the app's PoseRenderer draws it, with `x` the left edge of its window.
func drawCat(_ shot: Shot, ctx: CGContext) {
    let pose = shot.pose
    let p = spritePixel
    let frameTop = ground - 32 * p
    let x = shot.catX + Double(pose.offsetX) * p
    ctx.interpolationQuality = .none

    if let shadow = shadows[pose.animation] {
        let left = pose.flipped ? 32 - shadow.upperBound : shadow.lowerBound
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: x + Double(left) * p, y: frameTop + 31 * p, width: Double(shadow.count) * p, height: p))
    }

    let y = frameTop - pose.lift * p
    drawSprite("cat-\(shot.coat.rawValue)-\(pose.animation)-\(pose.frame)", x: x, y: y, flipped: pose.flipped, ctx: ctx)

    if let eyes = pose.eyes {
        let name =
            switch eyes {
            case .named(let name): "cat-eyes-\(name)"
            case .gaze(let gx, let gy):
                "cat-eyes-open-\(["left", "middle", "right"][gx + 1])-\(["up", "middle", "down"][gy + 1])"
            }
        for eyeX in [9.0, 18.0] { drawSprite(name, x: x + eyeX * p, y: y + 10 * p, ctx: ctx) }
    }
    if let mouth = pose.mouth {
        drawSprite("\(shot.coat.mouthPrefix)-\(mouth)", x: x + 13 * p, y: y + 15 * p, ctx: ctx)
    }
    let windowTop = frameTop - 10 * p
    for effect in pose.effects {
        for (name, ex, ey) in effectPlaces[effect] ?? [] {
            drawSprite(
                name, x: shot.catX + Double(ex) * p, y: windowTop + Double(ey - pose.effectsRise) * p,
                scale: shot.effectScale, ctx: ctx)
        }
    }
}

/// The macOS arrow pointer, tip at `point`, in screen points.
func drawCursor(at point: CGPoint, press: Double, ctx: CGContext) {
    let outline: [(Double, Double)] = [(0, 0), (0, 17), (4, 13.2), (6.6, 19.3), (9.2, 18.2), (6.6, 12.2), (12, 12.2)]
    let arrow = CGMutablePath()
    arrow.addLines(between: outline.map { CGPoint(x: $0.0, y: $0.1) })
    arrow.closeSubpath()
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    let squeeze = 1 - 0.15 * press
    ctx.scaleBy(x: squeeze, y: squeeze)
    ctx.setShadow(offset: CGSize(width: 0, height: -4), blur: 10, color: CGColor(gray: 0, alpha: 0.45))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setLineJoin(.round)
    ctx.setLineWidth(2.4)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 1))
    ctx.addPath(arrow)
    ctx.strokePath()
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.addPath(arrow)
    ctx.fillPath()
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

func drawRipple(at point: CGPoint, age: Double, ctx: CGContext) {
    let u = age / 0.4
    let r = lerp(4, 24, easeOut(u))
    let circle = CGRect(x: point.x - r, y: point.y - r, width: r * 2, height: r * 2)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.28 * (1 - u)))
    ctx.fillEllipse(in: circle)
    ctx.setStrokeColor(CGColor(gray: 1, alpha: 0.95 * (1 - u)))
    ctx.setLineWidth(2.5)
    ctx.strokeEllipse(in: circle)
}

/// Chunky pixel streaks trailing a running cat.
func drawSpeedLines(catX: Double, t: Double, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.75))
    for i in 0..<7 {
        let length = 28 + 12 * floor(hash(i) * 5)
        let travel = (t * 520 + Double(i) * 41).truncatingRemainder(dividingBy: 150)
        let x = catX + 8 - travel - length
        let y = ground - 24 - Double(i) * 13
        let snap = { (v: Double) in (v / spritePixel).rounded() * spritePixel }
        ctx.fill(CGRect(x: snap(x), y: snap(y), width: snap(length), height: spritePixel))
    }
}

/// A puff of pixel dust that flies up and out, then falls and fades.
func drawDust(_ burst: Burst, ctx: CGContext) {
    guard burst.age < 0.5 else { return }
    let fade = 1 - burst.age / 0.5
    for i in 0..<9 {
        let angle = Double.pi * (1.1 + 0.8 * hash(burst.seed * 31 + i))
        let speed = 60 + 90 * hash(burst.seed * 17 + i)
        let x = burst.at.x + cos(angle) * speed * burst.age
        let y = burst.at.y - 2 + sin(angle) * speed * burst.age * 0.6 + 160 * burst.age * burst.age
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.97, blue: 0.9, alpha: 0.85 * fade))
        ctx.fill(CGRect(x: x - 2, y: min(y, ground - 4), width: spritePixel, height: spritePixel))
    }
}

struct CaptionLine {
    let line: CTLine
    let width: Double
    let ascent: Double
    let descent: Double
    let small: Bool
}

func layOut(_ text: String) -> [CaptionLine] {
    text.split(separator: "\n").map { raw in
        let small = raw.hasPrefix("~")
        let body = small ? String(raw.dropFirst()) : String(raw)
        let font = NSFont.systemFont(ofSize: small ? 50 : 64, weight: small ? .semibold : .black)
        let colour = small ? CGColor(gray: 0.28, alpha: 1) : ink
        let attributed = NSMutableAttributedString()
        for (i, part) in body.components(separatedBy: "*").enumerated() {
            attributed.append(
                NSAttributedString(
                    string: part,
                    attributes: [
                        .font: font,
                        NSAttributedString.Key(kCTForegroundColorAttributeName as String): i % 2 == 1 ? accent : colour,
                    ]))
        }
        let line = CTLineCreateWithAttributedString(attributed)
        var ascent: CGFloat = 0
        var descent: CGFloat = 0
        let lineWidth = CTLineGetTypographicBounds(line, &ascent, &descent, nil)
        return CaptionLine(line: line, width: lineWidth, ascent: ascent, descent: descent, small: small)
    }
}

let laidCaptions = captions.map { ($0.0, layOut($0.1)) }

/// A caption in the style of TikTok's own text: each line on a white rounded box, popping in.
func drawCaption(_ lines: [CaptionLine], age: Double, ctx: CGContext) {
    let top = 290.0
    let padX = 30.0
    let padY = 14.0
    let boxHeights = lines.map { $0.ascent + $0.descent + padY * 2 }
    let middle = top + boxHeights.reduce(0, +) / 2
    let pop = age < 0.18 ? lerp(0.6, 1, easeOutBack(age / 0.18)) : 1

    ctx.saveGState()
    ctx.setAlpha(clamp01(age / 0.05))
    ctx.translateBy(x: width / 2, y: middle)
    ctx.scaleBy(x: pop, y: pop)
    ctx.translateBy(x: -width / 2, y: -middle)

    var y = top
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -6), blur: 24, color: CGColor(gray: 0, alpha: 0.3))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    for (line, boxHeight) in zip(lines, boxHeights) {
        let box = CGRect(x: width / 2 - line.width / 2 - padX, y: y, width: line.width + padX * 2, height: boxHeight)
        ctx.setFillColor(CGColor(gray: 1, alpha: 1))
        ctx.addPath(CGPath(roundedRect: box, cornerWidth: 22, cornerHeight: 22, transform: nil))
        ctx.fillPath()
        y += boxHeight - 6
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()

    y = top
    for (line, boxHeight) in zip(lines, boxHeights) {
        ctx.saveGState()
        ctx.translateBy(x: width / 2 - line.width / 2, y: y + padY + line.ascent)
        ctx.scaleBy(x: 1, y: -1)
        ctx.textPosition = .zero
        CTLineDraw(line.line, ctx)
        ctx.restoreGState()
        y += boxHeight - 6
    }
    ctx.restoreGState()
}

let vignette = CGGradient(
    colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
    colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.32)] as CFArray, locations: [0.5, 1])!

func render(_ t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    let shot = scene(t)
    ctx.saveGState()
    ctx.translateBy(x: 0, y: height)
    ctx.scaleBy(x: 1, y: -1)
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))

    // The camera: points to video pixels, kept inside the 9:16 crop of the desktop.
    let scale = width / screen.width * shot.camera.zoom
    let halfW = width / 2 / scale
    let halfH = height / 2 / scale
    let wobble = shot.shake / scale
    let cx = min(max(shot.camera.x + wobble * sin(t * 83), halfW), screen.width - halfW)
    let feetOnScreen = 1540.0
    let cameraY = shot.camera.y ?? ground - (feetOnScreen - height / 2) / scale
    let cy = min(max(cameraY + wobble * cos(t * 71), halfH), screen.height - halfH)

    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: height / 2)
    ctx.scaleBy(x: scale, y: scale)
    ctx.translateBy(x: -cx, y: -cy)
    ctx.interpolationQuality = .high
    let desktopSize = CGSize(
        width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)
    drawImage(desktop, in: CGRect(origin: .zero, size: desktopSize), ctx: ctx)
    if shot.speedLines { drawSpeedLines(catX: shot.catX, t: t, ctx: ctx) }
    for burst in shot.dust { drawDust(burst, ctx: ctx) }
    drawCat(shot, ctx: ctx)
    for (point, age) in shot.ripples { drawRipple(at: point, age: age, ctx: ctx) }
    if let cursor = shot.cursor { drawCursor(at: cursor, press: shot.cursorPress, ctx: ctx) }
    ctx.restoreGState()

    let full = CGRect(x: 0, y: 0, width: width, height: height)
    if shot.night > 0 {
        ctx.setFillColor(CGColor(srgbRed: 0.03, green: 0.05, blue: 0.2, alpha: shot.night))
        ctx.fill(full)
    }
    let centre = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1150,
        options: [.drawsAfterEndLocation])
    if shot.flash > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: shot.flash))
        ctx.fill(full)
    }
    if let caption = laidCaptions.last(where: { $0.0 <= t }) {
        // The first caption is there from frame 0, which TikTok uses as the cover by default.
        drawCaption(caption.1, age: caption.0 == 0 ? 1 : t - caption.0, ctx: ctx)
    }
    ctx.restoreGState()
}

// MARK: - Sound

/// A mono track of samples, mixed by adding sounds into it.
final class Track {
    var samples: [Float]

    init(seconds: Double) {
        samples = Array(repeating: 0, count: Int(seconds * sampleRate))
    }

    /// Adds a sound starting at `at`. The closure gets seconds since the sound started.
    func add(at: Double, length: Double, gain: Double = 1, _ sound: (Double) -> Double) {
        let start = Int(at * sampleRate)
        for i in 0..<Int(length * sampleRate) where start + i >= 0 && start + i < samples.count {
            samples[start + i] += Float(sound(Double(i) / sampleRate) * gain)
        }
    }
}

/// Repeatable white noise.
struct Noise {
    var state: UInt64 = 0x2545_f491_4f6c_dd1d

    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 20_000) / 10_000 - 1
    }
}

/// A one-pole low-pass filter.
struct LowPass {
    var y = 0.0

    mutating func callAsFunction(_ x: Double, cutoff: Double) -> Double {
        y += (1 - exp(-2 * .pi * cutoff / sampleRate)) * (x - y)
        return y
    }
}

func midi(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }
func square(_ phase: Double, duty: Double = 0.5) -> Double { phase.truncatingRemainder(dividingBy: 1) < duty ? 1 : -1 }
func triangle(_ phase: Double) -> Double { 4 * abs(phase.truncatingRemainder(dividingBy: 1) - 0.5) - 1 }

/// A sine whose pitch glides from `from` to `to` over `over` seconds.
func glide(from: Double, to: Double, over: Double) -> (Double) -> Double {
    var phase = 0.0
    return { u in
        phase += lerp(from, to, clamp01(u / over)) / sampleRate
        return sin(2 * .pi * phase)
    }
}

/// Original chiptune at 120 beats a minute: F, C, Dm, Bb, one bar each. The 10 bars end on C,
/// so the loop resolves back into F. Drums drop out for the nap and come back on the wake.
/// The instruments in the music, for writing each one to its own file.
enum Part: String, CaseIterable {
    case drums, bass, chords, melody
}

func music(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: duration)
    let beat = 0.5
    let breakdown = 13.0..<14.0
    let chords = [[65, 69, 72], [60, 64, 67], [62, 65, 69], [58, 62, 65]]
    let roots = [53, 48, 50, 46]
    let melody: [[Int?]] = [
        [72, nil, 69, nil, 72, 74, 72, nil], [67, nil, 64, nil, 67, 69, 67, nil],
        [69, nil, 65, nil, 69, 72, 74, nil], [72, nil, 70, nil, 69, nil, 65, nil],
    ]
    var noise = Noise()

    for b in 0..<Int(duration / beat) where parts.contains(.drums) {
        let t = Double(b) * beat
        guard !breakdown.contains(t) else { continue }
        track.add(at: t, length: 0.2, gain: 0.8, glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) })
        if b % 2 == 1 {
            var hp = 0.0
            track.add(at: t, length: 0.18, gain: 0.3) { u in
                let n = noise.next()
                defer { hp = n }
                return (n - hp) * exp(-u * 22)
            }
        }
        var hiss = 0.0
        track.add(at: t + beat / 2, length: 0.05, gain: 0.1) { u in
            let n = noise.next()
            defer { hiss = n }
            return (n - hiss) * exp(-u * 90)
        }
    }

    for bar in 0..<Int(duration / 2) {
        let chord = chords[bar % 4]
        for step in 0..<8 {
            let t = Double(bar) * 2 + Double(step) * 0.25
            let quiet = breakdown.contains(t)
            if !quiet && parts.contains(.bass) {
                let bassNote = midi(roots[bar % 4] + (step % 2) * 12)
                track.add(at: t, length: 0.24, gain: 0.24) { u in triangle(u * bassNote) * exp(-u * 6) }
            }
            if !quiet && parts.contains(.melody), let note = melody[bar % 4][step] {
                let f = midi(note + 12)
                track.add(at: t, length: 0.24, gain: 0.07) { u in
                    square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 5)
                }
            }
            for half in 0..<2 where parts.contains(.chords) {
                let s = step * 2 + half
                let tones = chord + chord.map { $0 + 12 }
                let f = midi(tones[[0, 1, 2, 3, 4, 5, 4, 3][s % 8]] + 12)
                track.add(at: t + Double(half) * 0.125, length: 0.12, gain: quiet ? 0.08 : 0.05) { u in
                    (quiet ? triangle(u * f) : square(u * f, duty: 0.25)) * exp(-u * 18)
                }
            }
        }
    }

    guard parts.contains(.drums) else { return track }
    // The build into the wake: a rising noise sweep and a snare roll, then a crash on the drop.
    var filter = LowPass()
    track.add(at: 13.0, length: 1.0, gain: 0.28) { u in filter(noise.next(), cutoff: 300 + 6000 * u * u) * u }
    for i in 0..<8 {
        var hp = 0.0
        track.add(at: 13.5 + Double(i) * 0.0625, length: 0.06, gain: 0.08 + 0.03 * Double(i)) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 40)
        }
    }
    for crash in [0.0, 14.0] {
        var hp = 0.0
        track.add(at: crash, length: 1.4, gain: 0.16) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 3)
        }
    }
    return track
}

infix operator >>> : AdditionPrecedence

/// Shapes a sound: `sound >>> { sample, seconds in ... }`.
func >>> (sound: @escaping (Double) -> Double, shape: @escaping (Double, Double) -> Double) -> (Double) -> Double {
    { u in shape(sound(u), u) }
}

/// Sound effects in time with the pictures.
func effects() -> Track {
    let track = Track(seconds: duration)
    var noise = Noise(state: 0x9e37_79b9_7f4a_7c15)

    func swipe(_ at: Double) {
        var filter = LowPass()
        track.add(at: at - 0.03, length: 0.16, gain: 0.7) { u in
            filter(noise.next(), cutoff: 9000 * exp(-u * 18) + 500) * min(1, u * 120) * exp(-u * 20)
        }
        track.add(at: at, length: 0.12, gain: 0.35, glide(from: 1400, to: 250, over: 0.1) >>> { $0 * exp(-$1 * 25) })
    }
    func click(_ at: Double) {
        track.add(at: at, length: 0.03, gain: 0.35) { u in sin(2 * .pi * 3200 * u) * exp(-u * 220) }
    }
    func pop(_ at: Double, _ pitch: Double = 1) {
        track.add(
            at: at, length: 0.14, gain: 0.45,
            glide(from: 520 * pitch, to: 1350 * pitch, over: 0.07) >>> { $0 * exp(-$1 * 22) })
    }
    func tick(_ at: Double, gain: Double = 0.18) {
        var filter = LowPass()
        track.add(at: at, length: 0.03, gain: gain) { u in filter(noise.next(), cutoff: 2500) * exp(-u * 150) }
    }
    func whoosh(_ at: Double, length: Double, gain: Double) {
        var filter = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            let shape = sin(.pi * u / length)
            return filter(noise.next(), cutoff: 300 + 2800 * shape) * shape
        }
    }
    func blip(_ at: Double, _ note: Int, gain: Double = 0.16) {
        let f = midi(note)
        track.add(at: at, length: 0.1, gain: gain) { u in square(u * f) * exp(-u * 30) }
    }

    swipe(1.0)
    swipe(2.5)
    for at in [3.5, 4.5, 4.75, 5.0] { click(at) }
    pop(3.5)
    pop(4.5, 1.12)
    pop(4.75, 1.26)

    // The purr: a rumble pulsing about 24 times a second.
    var purrFilter = LowPass()
    track.add(at: 5.0, length: 1.0, gain: 2.0) { u in
        let pulse = pow(0.5 + 0.5 * sin(2 * .pi * 24 * u), 2)
        return purrFilter(noise.next(), cutoff: 650) * pulse * min(1, u * 10) * min(1, (1 - u) * 6)
    }

    for i in 0..<6 { tick(6.88 + Double(i) * 0.12, gain: 0.12) }
    whoosh(leapStart, length: 0.9, gain: 0.45)
    track.add(at: landing, length: 0.3, gain: 0.9, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
    tick(landing, gain: 0.4)

    whoosh(9.0, length: 0.45, gain: 0.45)
    for i in 0..<Int(2.0 / 0.14) { tick(9.0 + Double(i) * 0.14, gain: 0.16) }
    for at in [11.18, 11.54, 11.9] { tick(at, gain: 0.08) }

    whoosh(14.0, length: 0.25, gain: 0.35)
    // A sleepy downward sigh for the yawn.
    track.add(
        at: 14.1, length: 0.7, gain: 0.12, glide(from: 520, to: 260, over: 0.7) >>> { s, u in s * sin(.pi * u / 0.7) })

    let scale = [77, 79, 81, 84, 86, 89, 91, 93]
    for (i, note) in scale.enumerated() { blip(16.0 + Double(i) * 0.25, note) }
    for (i, note) in [84, 89, 93, 96].enumerated() { blip(18.0 + Double(i) * 0.06, note, gain: 0.1) }
    return track
}

func writeWAV(_ track: Track, to url: URL) {
    var data = Data()
    func append32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    func append16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    let frames = UInt32(track.samples.count)
    data.append("RIFF".data(using: .ascii)!)
    append32(36 + frames * 4)
    data.append("WAVEfmt ".data(using: .ascii)!)
    append32(16)
    append16(1)
    append16(2)
    append32(UInt32(sampleRate))
    append32(UInt32(sampleRate) * 4)
    append16(4)
    append16(16)
    data.append("data".data(using: .ascii)!)
    append32(frames * 4)
    for sample in track.samples {
        // A soft clip, so stacked sounds round off instead of cracking.
        let value = UInt16(bitPattern: Int16(tanh(Double(sample)) * 32_000))
        append16(value)
        append16(value)
    }
    try! data.write(to: url)
}

// MARK: - Main

if mode == "audio" {
    let out = URL(fileURLWithPath: arguments.count > 4 ? arguments[4] : ".")
    writeWAV(music(), to: out.appendingPathComponent("music.wav"))
    writeWAV(effects(), to: out.appendingPathComponent("sfx.wav"))
    let stems = out.appendingPathComponent("stems")
    try FileManager.default.createDirectory(at: stems, withIntermediateDirectories: true)
    for part in Part.allCases {
        writeWAV(music([part]), to: stems.appendingPathComponent("\(part.rawValue).wav"))
    }
    exit(0)
}

let desktop = loadImage(URL(fileURLWithPath: arguments[3]))
let screenHeight = Double(desktop.height) / pixelsPerPoint
// A 9:16 crop from the left edge, which keeps the whole of the Dock in the screenshot.
let screen = CGSize(width: screenHeight * width / height, height: screenHeight)
guard Double(desktop.width) / pixelsPerPoint >= screen.width else {
    fatalError("The screenshot is too narrow for 9:16")
}

let ctx = CGContext(
    data: nil, width: videoWidth, height: videoHeight, bitsPerComponent: 8, bytesPerRow: videoWidth * 4,
    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!

let only = ProcessInfo.processInfo.environment["FRAME"].flatMap(Int.init)
for n in only.map({ [$0] }) ?? Array(0..<Int(duration * fps)) {
    render(Double(n) / fps, desktop: desktop, screen: screen, ctx: ctx)
    fwrite(ctx.data!, 1, videoWidth * videoHeight * 4, stdout)
}
fflush(stdout)
