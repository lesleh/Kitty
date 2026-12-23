// Draws the picture of a TikTok video: 20 seconds (46 for the music video), vertical, with the cats drawn
// from the app's own sprites, sitting on the Dock of a real desktop screenshot.
// Each video's own scene and captions are in its file, such as tools/video/2026-12-01-cursor.swift. Run it
// through the video's script, such as 2026-12-01-cursor.sh, which builds it and encodes the output with ffmpeg.
//
//   picture <repo> <screenshot> [cursor|coats|sphynx|yarn|install|music|mouse|panic|glowup|dangle|morph|grounded|blowup|vfx] [stages-dir]
//       raw RGBA frames, 1080x1920 at FPS frames a second (30 by default), to standard output. The Sphynx video needs the stage sprites, and
//       the install video needs the app icon, both drawn into stages-dir by the video's script. The morph video
//       needs its footage, and the play fight video its photo, which their scripts put there.

import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO

// MARK: - Settings

let videoWidth = 1080
let videoHeight = 1920
/// Frames a second. Scenes work in seconds, so they draw the same at any rate.
let fps = ProcessInfo.processInfo.environment["FPS"].flatMap(Double.init) ?? 30

// The desktop is laid out in screen points. The screenshot is a Retina capture: 2 pixels to a point.
// The Dock positions below are measured from desktop.webp, the screenshot every video uses.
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
guard (3...5).contains(arguments.count),
    let video = (videos + referenceVideos).first(where: { $0.name == (arguments.count >= 4 ? arguments[3] : "cursor") })
else {
    let names = videos.map(\.name).joined(separator: "|")
    FileHandle.standardError.write("usage: picture <repo> <screenshot> [\(names)] [stages-dir]\n".data(using: .utf8)!)
    exit(2)
}
let repo = URL(fileURLWithPath: arguments[1])
/// Sprites drawn only for the videos, from tools/video/stages, when the app's asset catalog has no such image.
let stages = arguments.count == 5 ? URL(fileURLWithPath: arguments[4]) : nil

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
    if let stage = stages?.appendingPathComponent("\(name).png"), FileManager.default.fileExists(atPath: stage.path) {
        spriteCache[name] = loadImage(stage)
        return spriteCache[name]!
    }
    let group = name.hasPrefix("toy-") ? "Toys" : name.hasPrefix("mouse-") ? "Mouse" : "Cat"
    let folder = repo.appendingPathComponent("Kitty/Assets.xcassets/\(group)/\(name).imageset")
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
    case ginger, calico, black, sphynx
    case brownTabby = "brown-tabby"

    /// This coat's own version of an eye or mouth image, such as "eyes-hunting", where the art has one,
    /// or else the shared one, as CatArt.swift picks them.
    func face(_ name: String) -> String {
        let own = "cat-\(rawValue)-\(name)"
        let folder = repo.appendingPathComponent("Kitty/Assets.xcassets/Cat/\(own).imageset")
        return FileManager.default.fileExists(atPath: folder.path) ? own : "cat-\(name)"
    }
}

enum Eyes {
    case gaze(Int, Int)
    case named(String)
}

/// Animations whose body sprites have their own eyes, so an eyes layer on them would draw a second pair.
let animationsWithEyes: Set<String> = [
    "crouch", "walk", "swat-left", "swat-right", "leap", "groom", "sleep", "stretch",
]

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
    /// A sprite to draw in place of the coat's own frame, such as a stage of the Sphynx clues.
    var sprite: String? = nil
}

/// The columns of each animation's bottom row that get a ground shadow, from CatArt.swift.
let shadows: [String: Range<Int>] = [
    "sit": 6..<30, "swat-left": 6..<30, "swat-right": 6..<30, "groom": 6..<30, "knead": 6..<30,
    "crouch": 6..<30, "sleep": 2..<31, "walk": 3..<27, "stretch": 3..<29, "leap": 3..<29,
]

/// Effects by name, placed on the app's window grid: 10 rows above the 32-pixel frame.
let effectPlaces: [String: [(String, Int, Int)]] = [
    "heart": [("cat-effect-heart-0", 13, 2)],
    "purr": [("cat-effect-purr-0", 22, 5)],
    "sleep": [("cat-effect-sleep-0", 15, 13), ("cat-effect-sleep-1", 20, 5)],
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
    /// Where the cat's feet sit on screen, in video pixels. Low by default, under the captions and effects.
    var feet = 1540.0
    /// Points of extra water allowed below the screenshot, so the cat can sit higher in the frame.
    var below = 0.0
    /// A height on the desktop, in points, to put in the middle of the frame instead of placing the feet.
    var middle: Double? = nil
}

/// The opening and ending put the cat higher, so the Dock shows above TikTok's caption and username.
let opening = Camera(x: home + faceOffset.x, zoom: 2.3, feet: 1350, below: 30)

/// How far back a layer is drawn. Layers at the same depth draw in the order they were added.
enum Depth {
    /// On the desktop behind the cats, in screen points, over the screenshot.
    case desktop
    /// Other cats, behind the main one.
    case cats
    /// On the desktop in front of the cats, in screen points.
    case front
    /// Click ripples, under the cursor.
    case clicks
    /// Over the whole frame, in video pixels, under the flash and the caption.
    case screen
}

/// Something drawn in a shot, other than the main cat and the cursor. A video can add its own kinds.
protocol Layer {
    var depth: Depth { get }
    /// Draws the layer in `shot`, `t` seconds into the video.
    func draw(in shot: Shot, t: Double, ctx: CGContext)
}

/// A video's own drawing, at a depth.
struct Drawing: Layer {
    let depth: Depth
    let body: (CGContext) -> Void
    func draw(in shot: Shot, t: Double, ctx: CGContext) { body(ctx) }
}

/// Another cat in the shot, for shots of the whole row.
struct RowCat: Layer {
    var coat: Coat
    var x: Double
    var pose: Pose
    var depth: Depth { .cats }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawCat(coat: coat, catX: x, pose: pose, t: t, ctx: ctx) }
}

/// Everything drawn in one frame.
struct Shot {
    var coat = Coat.ginger
    var catX = home
    var pose = Pose()
    var effectScale = 1.0
    /// The main cat is a dark shape with glowing eyes and a question mark: the next coat, still a secret.
    var mystery = false
    /// Whether a mystery cat has its question mark. Close up, it would run into the caption.
    var questionMark = true
    /// Whether the main cat is out of sight, such as before it arrives.
    var catHidden = false
    var cursor: CGPoint? = nil
    var cursorPress = 0.0
    var camera = Camera(x: home + faceOffset.x, zoom: 2.4)
    var shake = 0.0
    var flash = 0.0
    var night = 0.0
    /// How a filmed shot is shot, with depth of field and a grade, as film.swift draws it. Nil draws it flat.
    var look: Look? = nil
    /// Everything else, such as dust, confetti and a video's own drawing.
    var layers: [any Layer] = []

    mutating func add(_ layer: any Layer) { layers.append(layer) }
    /// Adds a video's own drawing at `depth`.
    mutating func draw(_ depth: Depth, _ body: @escaping (CGContext) -> Void) {
        add(Drawing(depth: depth, body: body))
    }
}

/// Text that pops off a hit, as arcade games show a combo: it springs in, rises and fades.
struct Pop: Layer {
    let text: String
    let at: CGPoint
    let age: Double
    var size = 20.0
    var colour = accent
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawPop(self, ctx: ctx) }
}

/// A ripple spreading from a click.
struct Ripple: Layer {
    let at: CGPoint
    let age: Double
    var depth: Depth { .clicks }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawRipple(at: at, age: age, ctx: ctx) }
}

/// Chunky pixel streaks trailing the running main cat.
struct SpeedLines: Layer {
    var depth: Depth { .desktop }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawSpeedLines(catX: shot.catX, t: t, ctx: ctx) }
}

/// A puff of pixel dust that flies up and out, then falls and fades.
struct Dust: Layer {
    let at: CGPoint
    let age: Double
    let seed: Int
    var depth: Depth { .desktop }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawDust(self, ctx: ctx) }
}

/// Pixel confetti that bursts up and out, then falls and fades.
struct Confetti: Layer {
    let at: CGPoint
    let age: Double
    let seed: Int
    var depth: Depth { .front }
    func draw(in shot: Shot, t: Double, ctx: CGContext) { drawConfetti(self, ctx: ctx) }
}

let swatClip = ([0, 1, 2, 3, 4], [0.08, 0.13, 0.08, 0.15, 0.12])
/// The paw hits at the start of the swipe frame, this long into the swat.
let swatHitsAfter = 0.21
let swish = [1, 0, 2, 0]

func clicks(_ times: [Double], at point: CGPoint, _ t: Double, into shot: inout Shot) {
    for click in times where t >= click {
        let age = t - click
        if age < 0.1 { shot.cursorPress = 1 - age / 0.1 }
        if age < 0.4 { shot.add(Ripple(at: point, age: age)) }
    }
}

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
    // Sprites are pixel art, so never smooth them, whatever the caller last set.
    ctx.saveGState()
    ctx.interpolationQuality = .none
    drawImage(image, in: rect, flipped: flipped, ctx: ctx)
    ctx.restoreGState()
}

/// A question mark in sprite pixels, for the mystery cat.
let questionMarkPixels = [".###.", "#...#", "....#", "...#.", "..#..", ".....", "..#.."]

/// A cat, drawn as the app's PoseRenderer draws it, with `catX` the left edge of its window.
/// A mystery cat is drawn as a dark shape, with its eyes and, unless `questionMark` is false, a question mark
/// over its head.
func drawCat(
    coat: Coat, catX: Double, pose: Pose, effectScale: Double = 1, mystery: Bool = false, questionMark: Bool = true,
    t: Double, ctx: CGContext
) {
    let p = spritePixel
    let frameTop = ground - 32 * p
    let x = catX + Double(pose.offsetX) * p
    ctx.interpolationQuality = .none

    if let shadow = shadows[pose.animation] {
        let left = pose.flipped ? 32 - shadow.upperBound : shadow.lowerBound
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.22))
        ctx.fill(CGRect(x: x + Double(left) * p, y: frameTop + 31 * p, width: Double(shadow.count) * p, height: p))
    }

    let y = frameTop - pose.lift * p
    let body = pose.sprite ?? "cat-\(coat.rawValue)-\(pose.animation)-\(pose.frame)"
    if mystery {
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawSprite(body, x: x, y: y, flipped: pose.flipped, ctx: ctx)
        ctx.setBlendMode(.sourceAtop)
        ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.1, blue: 0.16, alpha: 1))
        ctx.fill(CGRect(x: x, y: y, width: 32 * p, height: 32 * p))
        ctx.endTransparencyLayer()
        ctx.restoreGState()
        let bob = (sin(t * 5) * 1.2).rounded() * p
        for (row, line) in questionMarkPixels.enumerated() where questionMark {
            for (column, pixel) in line.enumerated() where pixel == "#" {
                let square = CGRect(
                    x: catX + (13.5 + Double(column)) * p, y: frameTop - 9 * p + Double(row) * p + bob, width: p,
                    height: p)
                ctx.setFillColor(CGColor(gray: 0, alpha: 0.5))
                ctx.fill(square.offsetBy(dx: p / 2, dy: p / 2))
                ctx.setFillColor(CGColor(gray: 1, alpha: 1))
                ctx.fill(square)
            }
        }
    } else {
        drawSprite(body, x: x, y: y, flipped: pose.flipped, ctx: ctx)
    }

    if let eyes = pose.eyes, !animationsWithEyes.contains(pose.animation) {
        let name =
            switch eyes {
            case .named(let name): coat.face("eyes-\(name)")
            case .gaze(let gx, let gy):
                coat.face("eyes-open-\(["left", "middle", "right"][gx + 1])-\(["up", "middle", "down"][gy + 1])")
            }
        for eyeX in [9.0, 18.0] { drawSprite(name, x: x + eyeX * p, y: y + 10 * p, ctx: ctx) }
    }
    if let mouth = pose.mouth, !mystery {
        drawSprite(coat.face("mouth-\(mouth)"), x: x + 13 * p, y: y + 15 * p, ctx: ctx)
    }
    let windowTop = frameTop - 10 * p
    for effect in pose.effects {
        for (name, ex, ey) in effectPlaces[effect] ?? [] {
            drawSprite(
                name, x: catX + Double(ex) * p, y: windowTop + Double(ey - pose.effectsRise) * p,
                scale: effectScale, ctx: ctx)
        }
    }
}

func drawPop(_ pop: Pop, ctx: CGContext) {
    guard pop.age < 0.8 else { return }
    let font = NSFont.systemFont(ofSize: pop.size, weight: .black)
    let attributed = NSAttributedString(
        string: pop.text,
        attributes: [
            .font: font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): pop.colour,
            NSAttributedString.Key(kCTStrokeColorAttributeName as String): CGColor(gray: 1, alpha: 1),
            NSAttributedString.Key(kCTStrokeWidthAttributeName as String): -7,
        ])
    let line = CTLineCreateWithAttributedString(attributed)
    let width = CTLineGetTypographicBounds(line, nil, nil, nil)
    let scale = pop.age < 0.15 ? lerp(0.4, 1, easeOutBack(pop.age / 0.15)) : 1
    let rise = 34 * easeOut(clamp01(pop.age / 0.8))
    ctx.saveGState()
    ctx.setAlpha(clamp01((0.8 - pop.age) / 0.25))
    ctx.translateBy(x: pop.at.x + 10, y: pop.at.y - 34 - rise)
    ctx.scaleBy(x: scale, y: -scale)
    ctx.textPosition = CGPoint(x: -width / 2, y: 0)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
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

let confettiColours = [
    accent, CGColor(srgbRed: 0.93, green: 0.75, blue: 0.67, alpha: 1),
    CGColor(srgbRed: 0.5, green: 0.84, blue: 0.75, alpha: 1),
    CGColor(gray: 1, alpha: 1), CGColor(srgbRed: 0.97, green: 0.63, blue: 0.69, alpha: 1),
]

func drawConfetti(_ burst: Confetti, ctx: CGContext) {
    guard burst.age < 1.4 else { return }
    let fade = clamp01((1.4 - burst.age) / 0.4)
    for i in 0..<36 {
        let angle = -Double.pi * (0.1 + 0.8 * hash(burst.seed * 41 + i))
        let speed = 160 + 260 * hash(burst.seed * 23 + i)
        let x = burst.at.x + cos(angle) * speed * burst.age
        let y = burst.at.y + sin(angle) * speed * burst.age + 380 * burst.age * burst.age
        ctx.setFillColor(confettiColours[i % confettiColours.count].copy(alpha: fade)!)
        ctx.fill(CGRect(x: x, y: min(y, ground - 4), width: spritePixel, height: spritePixel))
    }
}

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

func drawDust(_ burst: Dust, ctx: CGContext) {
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

extension Video {
    var pixelCaptions: PixelCaptions? { nil }
}

let laidCaptions = video.captions.map { ($0.0, layOut($0.1)) }
/// Videos whose captions use the pixel look in captions.swift. The others keep the white boxes.
let pixelCaptions = video.pixelCaptions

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

/// Water from beside the Dock, stretched under the bottom of the screenshot and darkened towards the edge.
/// It only shows behind TikTok's own buttons, when the cat sits high in the frame.
func drawWaterBelow(_ desktop: CGImage, screen: CGSize, depth: Double, ctx: CGContext) {
    guard let water = desktop.cropping(to: CGRect(x: 640, y: 1540, width: 500, height: 144)) else { return }
    drawImage(water, in: CGRect(x: 0, y: screen.height - 2, width: screen.width, height: depth + 4), ctx: ctx)
    let shade = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [CGColor(gray: 0, alpha: 0), CGColor(gray: 0, alpha: 0.7)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(
        shade, start: CGPoint(x: 0, y: screen.height), end: CGPoint(x: 0, y: screen.height + depth), options: [])
}

/// The parts of a shot's world, back to front, for a video that draws them one at a time.
enum WorldPart: CaseIterable {
    /// The desktop screenshot, and the water under it.
    case desktop
    /// The `.desktop` layers.
    case back
    /// The `.cats` layers and the main cat.
    case cats
    /// The `.front` and `.clicks` layers, and the cursor.
    case front
}

/// Where the shot's camera looks: video pixels per point, and the desktop point in the middle of the frame. It
/// stays inside the 9:16 crop of the desktop.
func cameraView(_ shot: Shot, t: Double, screen: CGSize) -> (scale: Double, centre: CGPoint) {
    let scale = width / screen.width * shot.camera.zoom
    let halfW = width / 2 / scale
    let halfH = height / 2 / scale
    let wobble = shot.shake / scale
    let cx = min(max(shot.camera.x + wobble * sin(t * 83), halfW), screen.width - halfW)
    let cameraY = shot.camera.middle ?? ground - (shot.camera.feet - height / 2) / scale
    let cy = min(max(cameraY + wobble * cos(t * 71), halfH), screen.height + shot.camera.below - halfH)
    return (scale, CGPoint(x: cx, y: cy))
}

/// Where a desktop point lands in the frame, in video pixels.
func onScreen(_ point: CGPoint, shot: Shot, t: Double, screen: CGSize) -> CGPoint {
    let view = cameraView(shot, t: t, screen: screen)
    return CGPoint(
        x: width / 2 + (point.x - view.centre.x) * view.scale, y: height / 2 + (point.y - view.centre.y) * view.scale)
}

/// Draws the parts of the shot's world, through its camera.
func drawWorld(
    _ shot: Shot, t: Double, desktop: CGImage, screen: CGSize, parts: Set<WorldPart> = Set(WorldPart.allCases),
    ctx: CGContext
) {
    func drawLayers(_ depth: Depth) {
        for layer in shot.layers where layer.depth == depth { layer.draw(in: shot, t: t, ctx: ctx) }
    }
    let view = cameraView(shot, t: t, screen: screen)
    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: height / 2)
    ctx.scaleBy(x: view.scale, y: view.scale)
    ctx.translateBy(x: -view.centre.x, y: -view.centre.y)
    ctx.interpolationQuality = .high
    if parts.contains(.desktop) {
        let desktopSize = CGSize(
            width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint)
        if shot.camera.below > 0 { drawWaterBelow(desktop, screen: screen, depth: shot.camera.below, ctx: ctx) }
        drawImage(desktop, in: CGRect(origin: .zero, size: desktopSize), ctx: ctx)
    }
    if parts.contains(.back) { drawLayers(.desktop) }
    if parts.contains(.cats) {
        drawLayers(.cats)
        if !shot.catHidden {
            drawCat(
                coat: shot.coat, catX: shot.catX, pose: shot.pose, effectScale: shot.effectScale,
                mystery: shot.mystery, questionMark: shot.questionMark, t: t, ctx: ctx)
        }
    }
    if parts.contains(.front) {
        drawLayers(.front)
        drawLayers(.clicks)
        if let cursor = shot.cursor { drawCursor(at: cursor, press: shot.cursorPress, ctx: ctx) }
    }
    ctx.restoreGState()
}

/// Draws the whole of a shot but the captions, in video pixels with y going down.
func drawFrame(_ shot: Shot, t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    drawWorld(shot, t: t, desktop: desktop, screen: screen, ctx: ctx)

    let full = CGRect(x: 0, y: 0, width: width, height: height)
    if shot.night > 0 {
        ctx.setFillColor(CGColor(srgbRed: 0.03, green: 0.05, blue: 0.2, alpha: shot.night))
        ctx.fill(full)
    }
    let centre = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1150,
        options: [.drawsAfterEndLocation])
    for layer in shot.layers where layer.depth == .screen { layer.draw(in: shot, t: t, ctx: ctx) }
    if shot.flash > 0 {
        ctx.setFillColor(CGColor(gray: 1, alpha: shot.flash))
        ctx.fill(full)
    }
}

/// Draws the video's frame at `t`, captions and all.
func render(_ t: Double, desktop: CGImage, screen: CGSize, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: 0, y: height)
    ctx.scaleBy(x: 1, y: -1)
    let shot = video.scene(t)
    if let look = shot.look {
        film(shot, look: look, t: t, desktop: desktop, screen: screen, ctx: ctx)
    } else {
        drawFrame(shot, t: t, desktop: desktop, screen: screen, ctx: ctx)
    }
    if let pixelCaptions {
        pixelCaptions.draw(t, ctx: ctx)
    } else if let caption = laidCaptions.last(where: { $0.0 <= t }) {
        // The first caption is there from frame 0, which TikTok uses as the cover by default.
        drawCaption(caption.1, age: caption.0 == 0 ? 1 : t - caption.0, ctx: ctx)
    }
    ctx.restoreGState()
}

// MARK: - Main

if let golden = environment["GOLDEN"] {
    writeGolden(to: golden)
    exit(0)
}

let desktop = loadImage(URL(fileURLWithPath: arguments[2]))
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
for n in only.map({ [$0] }) ?? Array(0..<Int(video.length * fps)) {
    let t = Double(n) / fps
    render(t, desktop: desktop, screen: screen, ctx: ctx)
    if writesReference {
        dump(frame: n, t: t, shot: video.scene(t), caption: laidCaptions.lastIndex(where: { $0.0 <= t }))
        writePNG(frame: n, ctx: ctx)
    } else {
        fwrite(ctx.data!, 1, videoWidth * videoHeight * 4, stdout)
    }
}
fflush(stdout)
