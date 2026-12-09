// The made video, made 2026-12-09: how the cat videos are made. A pixel door on the Dock opens onto code. The cat
// slams it, then gives in, and the camera goes through the doorway into a breakdown: a timeline of cue times, a
// scene asked what is on screen at a time, a frame taken apart into layers and pasted back together a sprite at a
// time, 1,200 frames piped into ffmpeg, and sound made from maths. On the second drop the camera comes back out
// and every cat slams the door.
//
// It runs 40 seconds, the theme twice. The code it shows is read from this file and shared.swift as it renders,
// so it is always the real code. The frames it lists are this video's own frames.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// How the cat videos are made, with a door gag around it.
struct MadeVideo: Video {
    let name = "made"
    /// The theme twice.
    let length = 2 * duration
    #if PICTURE
    func scene(_ t: Double) -> Shot { madeScene(t) }
    var captions: [(Double, String)] { madeCaptions }
    var pixelCaptions: PixelCaptions? { madePixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.made() }
    func musicParts(_ parts: Set<Part>) -> Track { madeSoundtrack(parts) }
    /// A clip for each bar of both times through the theme, and the hush cut off on its own each time.
    var barLines: [Double] {
        Array(stride(from: 0, to: length, by: 2)) + [Music.breakdown, Music.breakdown + duration]
    }
    #endif
}

enum MadeCue {
    static let slam = 1.5
    static let stack = Music.drop
    static let frames = duration
    static let music = 26.0

    // The door, before the breakdown: it swings wide, the cat slams it, then paws it open, and the camera goes in.
    static let swingOpen = 0.5
    static let tremble = 1.0
    static let paw = 2.5
    static let dive = 2.75
    static let room = 3.0
    // The timeline: a ruler, a marker on each beat, and the code for them.
    static let ruler = 4.0
    static let markers = [4.5, 5.0, 5.5, 6.0]
    static let cuePanel = 6.0
    // The scene: a playhead scrubs forward and back, then parks on the frame that gets taken apart.
    static let preview = 8.0
    static let scrubBack = 9.5
    static let parked = 10.0
    /// The time of the frame taken apart and built again.
    static let frozen = 1.0
    static let grow = 12.0
    static let tilt = Music.breakdown
    /// The frame is pasted back together, a part on each beat. The second eye follows the first a quarter-beat on.
    static let build = 16.0
    static let pastes = [16.0, 16.5, 17.0, 17.5, 18.0, 18.25, 18.5]
    static let built = 19.5
    // The frames: one zoomed into until its pixels show, then a strip of them that speeds up until it plays.
    static let zoomOut = 21.6
    static let strip = 22.0
    static let scroll = 22.4
    static let fullSpeed = 24.0
    static let pipe = 24.0
    static let file = 25.0
    /// The frame zoomed into, which starts the strip: the frame taken apart and built again.
    static let shownFrame = 30
    // The music: its wave drawn live, then only the melody plays, with the maths for one note, then its samples.
    static let maths = 28.0
    static let samples = 30.0
    static let tutti = 32.0
    // Back out through the door on the second drop.
    static let leaving = Music.breakdown + duration
    static let bigSlam = Music.drop + duration
    static let hammer = 36.0
    static let leave = 38.0
    static let lastCreak = 38.5
    static let turn = 38.75
    static let crouch = 39.25
    static let lastPaw = 39.5
}

/// The frame in the middle of the strip at `t`. The strip starts still and speeds up until it moves a frame for every
/// frame of the video, at 30 a second, so each place in it shows the next frame every time and the strip plays.
func stripFrame(_ t: Double) -> Double {
    let cue = MadeCue.self
    let speedUp = cue.fullSpeed - cue.scroll
    // Frames passed while speeding up, so the speed reaches 30 a second just as it ends.
    let passed = speedUp * 30 / 3
    let first = Double(cue.shownFrame)
    if t < cue.scroll { return first }
    if t < cue.fullSpeed { return first + passed * pow((t - cue.scroll) / speedUp, 3) }
    return first + passed + (t - cue.fullSpeed) * 30
}

// MARK: - Picture

#if PICTURE

// MARK: The door

/// Places on the Dock, in screen points.
enum MadeSpot {
    /// The door's left edge. It is 56 points wide and 96 tall.
    static let door = 30.0
    /// The doorway, where the code shows.
    static let doorway = CGRect(x: door + 8, y: ground - 88, width: 40, height: 88)
    /// The left edge of the ginger cat's frame, beside the door.
    static let cat = 76.0
    /// The other cats, leaning on the door after the big slam, from the nearest.
    static let row: [(Coat, Double)] = [(.calico, 128), (.black, 180), (.brownTabby, 232)]
    /// The Xcode icon on the Dock, in the screenshot's pixels and in points, and its corner radius in points.
    static let hammerPixels = CGRect(x: 24, y: 1543, width: 100, height: 100)
    static let hammer = CGRect(x: 12, y: 771.5, width: 50, height: 50)
    static let hammerCorner = 11.5
    /// A strip of empty Dock between Xcode and Music, stretched over Xcode's place while it bounces.
    static let dockPixels = CGRect(x: 136, y: 1535, width: 8, height: 118)
}

/// How far open the door is at each moment, from 0 (shut) to 5 (wide open). It swings evenly between them.
let madeDoorKeys: [(at: Double, open: Double)] = {
    let cue = MadeCue.self
    return [
        (0, 2), (cue.swingOpen, 2), (cue.swingOpen + 0.15, 5), (cue.slam - 0.1, 5), (cue.slam, 0), (cue.paw, 0),
        (cue.paw + 0.1, 5), (cue.bigSlam - 0.1, 5), (cue.bigSlam, 0), (cue.lastCreak, 0), (cue.lastCreak + 0.5, 1),
        (cue.lastPaw, 1), (cue.lastPaw + 0.1, 2), (2 * duration, 2),
    ]
}()

func madeDoorOpening(_ t: Double) -> Double {
    guard let next = madeDoorKeys.firstIndex(where: { $0.at > t }), next > 0 else { return madeDoorKeys.last!.open }
    let (a, b) = (madeDoorKeys[next - 1], madeDoorKeys[next])
    return lerp(a.open, b.open, (t - a.at) / (b.at - a.at))
}

/// Whether a cat that blinks at `blinks` has its eyes shut at `t`.
func madeBlinking(_ t: Double, at blinks: [Double]) -> Bool { blinks.contains { t >= $0 && t < $0 + 0.12 } }

/// The ginger cat by the door.
func madeCat(_ t: Double) -> Pose {
    let cue = MadeCue.self
    // The crouch and the swats have their eyes drawn in, so, as in the app, only the sitting poses get eyes.
    let peek = Pose(animation: "crouch", frame: 0, flipped: true)
    let deadpan = Pose(eyes: .named(madeBlinking(t, at: [cue.bigSlam + 1, cue.hammer + 1]) ? "closed" : "fed-up"))
    // Every swat at the door, the paw meeting it on the cue.
    let swats = [cue.slam, cue.paw, cue.lastPaw]
    for at in swats {
        let frame = Int(((t - at) / 0.05 + 2).rounded(.down))
        if (0..<5).contains(frame) { return Pose(animation: "swat-left", frame: frame) }
    }
    switch t {
    case ..<cue.swingOpen: return peek
    case ..<cue.slam:
        // Wide-eyed at the code, trembling from the second beat.
        return Pose(flipped: true, eyes: .named("hunting"), offsetX: t >= cue.tremble ? Int(t * 8) % 2 : 0)
    case ..<cue.paw: return Pose(flipped: true, eyes: .named("fed-up"))
    case ..<cue.bigSlam: return Pose(flipped: true, eyes: .named("hunting"))
    case ..<cue.turn: return deadpan
    case ..<cue.crouch: return Pose(flipped: true, eyes: .gaze(-1, 0))
    default: return peek
    }
}

/// The other cats: there from the big slam, leaning on the door, then walking off, the farthest first.
func madeRowCats(_ t: Double) -> [RowCat] {
    let cue = MadeCue.self
    guard t >= cue.bigSlam - 0.1 else { return [] }
    return MadeSpot.row.enumerated().compactMap { i, cat in
        let (coat, x) = cat
        let leaves = cue.leave + Double(MadeSpot.row.count - 1 - i) * 0.2
        if t < leaves {
            let blinks = [cue.bigSlam + 1.5 + Double(i) * 0.5]
            return RowCat(coat: coat, x: x, pose: Pose(eyes: .named(madeBlinking(t, at: blinks) ? "closed" : "fed-up")))
        }
        let walked = x + (t - leaves) * 170
        guard walked < screen.width else { return nil }
        return RowCat(coat: coat, x: walked, pose: Pose(animation: "walk", frame: Int(t / 0.12) % 4))
    }
}

/// The height a camera puts in the middle of the frame, as `cameraView` works it out before keeping it on screen.
func middleOf(_ camera: Camera) -> Double {
    camera.middle ?? ground - (camera.feet - height / 2) / (width / screen.width * camera.zoom)
}

/// A camera `u` of the way from `a` to `b`. The zoom changes evenly in steps of size, and the position follows it,
/// so a point that stays in the frame moves steadily across it.
func blendCamera(_ a: Camera, _ b: Camera, _ u: Double) -> Camera {
    let u = clamp01(u)
    let zoom = a.zoom * pow(b.zoom / a.zoom, u)
    let along = a.zoom == b.zoom ? u : (1 / a.zoom - 1 / zoom) / (1 / a.zoom - 1 / b.zoom)
    return Camera(
        x: lerp(a.x, b.x, along), zoom: zoom, below: lerp(a.below, b.below, along),
        middle: lerp(middleOf(a), middleOf(b), along))
}

/// The door and the cat, a dive through the doorway, and the whole row after the big slam, with more of the Dock.
func madeCamera(_ t: Double) -> Camera {
    let cue = MadeCue.self
    let side = Camera(x: 125, zoom: 2.3, feet: 1350, below: 30)
    let inside = Camera(x: MadeSpot.doorway.midX, zoom: 11, middle: MadeSpot.doorway.midY + 5)
    let row = Camera(x: 175, zoom: 1.35, feet: 1150, below: 170)
    switch t {
    case ..<cue.dive: return side
    case ..<cue.bigSlam: return blendCamera(side, inside, easeIn((t - cue.dive) / 0.5))
    case ..<cue.leave: return blendCamera(inside, row, easeOut((t - cue.bigSlam - 0.15) / 0.5))
    default: return blendCamera(row, side, easeInOut((t - cue.leave) / 1.5))
    }
}

// MARK: The code

/// The lines of a file in the repo.
func sourceLines(_ path: String) -> [String] {
    guard let text = try? String(contentsOf: repo.appendingPathComponent(path), encoding: .utf8) else {
        fatalError("Cannot read \(path)")
    }
    var lines = text.components(separatedBy: "\n")
    if lines.last == "" { lines.removeLast() }
    return lines
}

/// `count` lines of a file from the first that starts with `prefix`, once its indent is taken off, with their indent
/// beyond it kept.
func excerpt(_ lines: [String], from prefix: String, count: Int) -> [String] {
    guard let start = lines.firstIndex(where: { $0.trimmingCharacters(in: .whitespaces).hasPrefix(prefix) }) else {
        fatalError("No line starts with \(prefix)")
    }
    let chosen = lines[start..<start + count]
    let indent = chosen.first!.prefix { $0 == " " }.count
    return chosen.map { String($0.dropFirst(min(indent, $0.prefix { $0 == " " }.count))) }
}

let madeSource = sourceLines("tools/video/2026-12-09-made.swift")
let codeBackground = CGColor(srgbRed: 0.12, green: 0.12, blue: 0.14, alpha: 1)
let codeGreen = CGColor(srgbRed: 0.55, green: 1, blue: 0.62, alpha: 1)
let codeComment = CGColor(srgbRed: 0.42, green: 0.47, blue: 0.53, alpha: 1)
let codeGutter = CGColor(srgbRed: 0.33, green: 0.34, blue: 0.38, alpha: 1)
let codePlain = CGColor(srgbRed: 0.87, green: 0.87, blue: 0.88, alpha: 1)
let codeKeyword = CGColor(srgbRed: 0.99, green: 0.37, blue: 0.64, alpha: 1)
let codeType = CGColor(srgbRed: 0.36, green: 0.85, blue: 1, alpha: 1)
let codeNumber = CGColor(srgbRed: 0.82, green: 0.75, blue: 0.41, alpha: 1)
let codeString = CGColor(srgbRed: 0.99, green: 0.42, blue: 0.36, alpha: 1)

let swiftKeywords: Set<String> = [
    "func", "let", "var", "if", "else", "guard", "return", "for", "in", "while", "switch", "case", "default",
    "struct", "enum", "extension", "protocol", "static", "mutating", "import", "true", "false", "nil", "self",
    "where", "break", "continue",
]

/// A line of Swift split into runs, each with its colour: comments, strings, numbers, keywords and types.
func swiftRuns(_ line: String) -> [(String, CGColor)] {
    var runs: [(String, CGColor)] = []
    var rest = Substring(line)
    while let first = rest.first {
        if rest.hasPrefix("//") {
            runs.append((String(rest), codeComment))
            break
        }
        let token: Substring
        let colour: CGColor
        if first == "\"" {
            let end = rest.dropFirst().firstIndex(of: "\"").map { rest.index(after: $0) } ?? rest.endIndex
            token = rest[..<end]
            colour = codeString
        } else if first.isNumber {
            token = rest.prefix { $0.isNumber || $0 == "_" || $0 == "." }
            colour = codeNumber
        } else if first.isLetter || first == "_" {
            token = rest.prefix { $0.isLetter || $0.isNumber || $0 == "_" }
            let word = String(token)
            colour = swiftKeywords.contains(word) ? codeKeyword : first.isUppercase ? codeType : codePlain
        } else {
            token = rest.prefix { !($0.isLetter || $0.isNumber || $0 == "_" || $0 == "\"") }
            colour = codePlain
        }
        runs.append((String(token), colour))
        rest = rest.dropFirst(token.count)
    }
    return runs
}

/// A line of code coloured as Xcode colours it, with its line number in front if given.
func codeLine(_ line: String, number: Int? = nil, size: Double, swift: Bool = true) -> CTLine {
    let font = NSFont.monospacedSystemFont(ofSize: size, weight: .medium)
    func run(_ text: String, _ colour: CGColor) -> NSAttributedString {
        NSAttributedString(
            string: text,
            attributes: [.font: font, NSAttributedString.Key(kCTForegroundColorAttributeName as String): colour])
    }
    let text = NSMutableAttributedString(string: "")
    if let number { text.append(run(String(format: "%4d  ", number), codeGutter)) }
    for (part, colour) in swift ? swiftRuns(line) : [(line, codePlain)] { text.append(run(part, colour)) }
    return CTLineCreateWithAttributedString(text)
}

/// Draws a line of code with its baseline starting at `at`, in a context whose y goes down.
func drawCodeLine(_ line: CTLine, at: CGPoint, scale: Double = 1, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: at.x, y: at.y)
    ctx.scaleBy(x: scale, y: -scale)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

/// The code in the doorway: this file, a line on with each half-beat. Through the hush the camera is inside the
/// doorway, so `madeScene` sits in the middle then.
let doorwayLines = madeSource.enumerated().map { codeLine($0.element, number: $0.offset + 1, size: 10) }
let doorwayRow = 1.1

func drawDoorwayCode(_ t: Double, ctx: CGContext) {
    let box = MadeSpot.doorway
    let scene = madeSource.firstIndex { $0.hasPrefix("func madeScene(") }!
    let steps = Int(t * 2) % 80
    let top = scene - 34 - Int(MadeCue.leaving * 2) + steps
    ctx.saveGState()
    ctx.clip(to: box)
    ctx.setFillColor(codeBackground)
    ctx.fill(box)
    for row in 0...Int(box.height / doorwayRow) {
        let index = ((top + row) % madeSource.count + madeSource.count) % madeSource.count
        let at = CGPoint(x: box.minX + 0.5, y: box.minY + (Double(row) + 0.8) * doorwayRow)
        drawCodeLine(doorwayLines[index], at: at, scale: doorwayRow / 13, ctx: ctx)
    }
    ctx.restoreGState()
}

/// Green light from the doorway, falling on the Dock and the cat, brighter the wider the door is open.
func drawSpill(_ open: Double, ctx: CGContext) {
    guard open > 0 else { return }
    let centre = CGPoint(x: MadeSpot.doorway.maxX, y: ground - 40)
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [codeGreen.copy(alpha: 0.4 * open / 5)!, codeGreen.copy(alpha: 0)!] as CFArray, locations: [0, 1])!
    ctx.saveGState()
    ctx.setBlendMode(.screen)
    ctx.drawRadialGradient(glow, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 150, options: [])
    ctx.restoreGState()
}

/// The Xcode icon, lifted off the Dock and hopping on each beat.
func drawHammer(_ t: Double, ctx: CGContext) {
    let age = t - MadeCue.hammer
    let stop = MadeCue.leave + 0.5
    guard age >= 0, t < stop, let icon = desktop.cropping(to: MadeSpot.hammerPixels),
        let dock = desktop.cropping(to: MadeSpot.dockPixels)
    else { return }
    // A Dock bounce on every beat: up and back down, landing on the beat, the last one ending at `stop`.
    let u = (age / Score.beat).truncatingRemainder(dividingBy: 1)
    let hop = 26 * 4 * u * (1 - u)
    let box = MadeSpot.hammer
    ctx.saveGState()
    ctx.interpolationQuality = .high
    drawImage(dock, in: CGRect(x: box.minX - 4, y: box.minY - 4, width: box.width + 8, height: 59), ctx: ctx)
    let rect = box.offsetBy(dx: 0, dy: -hop)
    let corner = MadeSpot.hammerCorner
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil))
    ctx.clip()
    drawImage(icon, in: rect, ctx: ctx)
    ctx.restoreGState()
}

/// The door, the cats and the camera: everything outside the breakdown, and what the breakdown takes apart.
func madeDoorShot(_ t: Double) -> Shot {
    let cue = MadeCue.self
    var shot = Shot()
    shot.catX = MadeSpot.cat
    shot.pose = madeCat(t)
    shot.camera = madeCamera(t)
    let open = madeDoorOpening(t)
    shot.draw(.desktop) { ctx in
        if open > 0 { drawDoorwayCode(t, ctx: ctx) }
        drawSprite("door-\(Int(open.rounded()))", x: MadeSpot.door, y: ground - 96, ctx: ctx)
    }
    for cat in madeRowCats(t) { shot.add(cat) }
    shot.draw(.front) { ctx in
        drawSpill(open, ctx: ctx)
        if t >= cue.hammer { drawHammer(t, ctx: ctx) }
    }

    // The door swings wide with a punch in. Every slam thuds: a punch, a shake and a puff of dust.
    if t >= cue.swingOpen { shot.camera.zoom += punch(t, cue.swingOpen, 0.06) }
    for (at, size) in [(cue.slam, 1.0), (cue.bigSlam, 2.0)] where t >= at {
        shot.camera.zoom += punch(t, at, 0.06 * size)
        shot.shake += shake(t, at, 16 * size)
        shot.add(Dust(at: CGPoint(x: MadeSpot.door + 56, y: ground), age: t - at, seed: Int(at * 10)))
    }
    for paw in [cue.paw, cue.lastPaw] where t >= paw { shot.shake += shake(t, paw, 4) }
    if t >= cue.bigSlam { shot.flash = 0.7 * clamp01(1 - (t - cue.bigSlam) / 0.25) }
    return shot
}

// MARK: Shared pieces of the breakdown

let madeCodeSize = 42.0

/// A box of code, popping in: real lines, large enough to read on a phone, coloured as Swift unless `swift` is false.
func drawCodePanel(
    _ lines: [String], top: Double, age: Double, alpha: Double = 1, size: Double = madeCodeSize, swift: Bool = true,
    ctx: CGContext
) {
    guard age >= 0, alpha > 0 else { return }
    let row = size * 1.3
    let set = lines.map { codeLine($0, size: size, swift: swift) }
    let widest = set.map { CTLineGetTypographicBounds($0, nil, nil, nil) }.max() ?? 0
    let box = CGRect(x: 540 - widest / 2 - 30, y: top, width: widest + 60, height: Double(lines.count) * row + 40)
    let pop = age < 0.15 ? lerp(0.6, 1, easeOutBack(age / 0.15)) : 1
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.translateBy(x: box.midX, y: box.midY)
    ctx.scaleBy(x: pop, y: pop)
    ctx.translateBy(x: -box.midX, y: -box.midY)
    let shape = CGPath(roundedRect: box, cornerWidth: 18, cornerHeight: 18, transform: nil)
    ctx.setFillColor(codeBackground.copy(alpha: 0.96)!)
    ctx.addPath(shape)
    ctx.fillPath()
    ctx.setStrokeColor(codeGreen.copy(alpha: 0.6)!)
    ctx.setLineWidth(4)
    ctx.addPath(shape)
    ctx.strokePath()
    for (i, line) in set.enumerated() {
        drawCodeLine(line, at: CGPoint(x: box.minX + 30, y: box.minY + 20 + (Double(i) + 0.78) * row), ctx: ctx)
    }
    ctx.restoreGState()
}

/// A label in the captions' pixel font, cream on plum, centred on `centre`.
func drawMadeTag(_ text: String, centre: CGPoint, px: Double = 4, alpha: Double = 1, ctx: CGContext) {
    guard alpha > 0 else { return }
    let w = pixelTextWidth(text, px: px) + 6 * px
    let h = 13 * px
    let box = CGRect(x: centre.x - w / 2, y: centre.y - h / 2, width: w, height: h)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.setFillColor(pixelCream)
    ctx.addPath(pixelBoxPath(box, step: px))
    ctx.fillPath()
    ctx.setFillColor(pixelPlum)
    ctx.addPath(pixelBoxPath(box.insetBy(dx: px, dy: px), step: px))
    ctx.fillPath()
    drawPixelText(text, at: CGPoint(x: box.minX + 3 * px, y: box.minY + 3 * px), px: px, colour: pixelCream, ctx: ctx)
    ctx.restoreGState()
}

/// The room behind the door: the dark of Xcode's editor, with a faint grid drifting down.
func drawRoom(_ t: Double, alpha: Double, ctx: CGContext) {
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.setFillColor(codeBackground)
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    ctx.setStrokeColor(codeGreen.copy(alpha: 0.06)!)
    ctx.setLineWidth(2)
    let drift = (t * 20).truncatingRemainder(dividingBy: 90)
    for x in stride(from: 0.0, through: width, by: 90) {
        ctx.move(to: CGPoint(x: x, y: 0))
        ctx.addLine(to: CGPoint(x: x, y: height))
    }
    for y in stride(from: drift - 90, through: height, by: 90) {
        ctx.move(to: CGPoint(x: 0, y: y))
        ctx.addLine(to: CGPoint(x: width, y: y))
    }
    ctx.strokePath()
    ctx.restoreGState()
}

/// Draws a frame of this video's door scene, captions and all, into `rect`, with a border.
func drawPreview(_ shot: Shot, t: Double, in rect: CGRect, captions: Double = 1, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: rect.minX, y: rect.minY)
    ctx.scaleBy(x: rect.width / width, y: rect.height / height)
    ctx.clip(to: CGRect(x: 0, y: 0, width: width, height: height))
    drawFrame(shot, t: t, desktop: desktop, screen: screen, ctx: ctx)
    if captions > 0 {
        ctx.setAlpha(captions)
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        madePixelCaptions.draw(t, ctx: ctx)
        ctx.endTransparencyLayer()
    }
    ctx.restoreGState()
    ctx.setStrokeColor(codeGreen)
    ctx.setLineWidth(4)
    ctx.stroke(rect.insetBy(dx: -2, dy: -2))
}

// MARK: The timeline and the scene

let rulerY = 1400.0
func rulerX(_ time: Double) -> Double { 80 + time / (2 * duration) * 820 }

/// The video's 40 seconds as a ruler, with a marker for each named cue.
func drawRuler(_ t: Double, alpha: Double, ctx: CGContext) {
    let slide = easeOut(clamp01((t - MadeCue.ruler) / 0.4))
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.translateBy(x: (slide - 1) * width, y: 0)
    ctx.setFillColor(pixelCream)
    ctx.fill(CGRect(x: rulerX(0), y: rulerY, width: rulerX(2 * duration) - rulerX(0), height: 6))
    for beat in 0...Int(4 * duration) {
        let bar = beat % 4 == 0
        ctx.fill(CGRect(x: rulerX(Double(beat) / 2) - 2, y: rulerY + 6, width: 4, height: bar ? 26 : 12))
    }
    for seconds in stride(from: 0, through: Int(2 * duration), by: 10) {
        let label = "\(seconds)"
        drawPixelText(
            label, at: CGPoint(x: rulerX(Double(seconds)) - pixelTextWidth(label, px: 4) / 2, y: rulerY + 44), px: 4,
            colour: codeGreen, ctx: ctx)
    }
    let markers = [
        ("slam", MadeCue.slam), ("stack", MadeCue.stack), ("frames", MadeCue.frames), ("music", MadeCue.music),
    ]
    // The markers make way for the scene's code once the preview starts.
    let gone = clamp01((t - MadeCue.preview) / 0.2)
    for ((name, time), pops) in zip(markers, MadeCue.markers) where t >= pops && gone < 1 {
        let x = rulerX(time)
        let pop = easeOutBack(clamp01((t - pops) / 0.15)) * (1 - gone)
        let rise = (name == "frames" ? 150 : 60) * pop
        ctx.setFillColor(accent.copy(alpha: 1 - gone)!)
        ctx.fill(CGRect(x: x - 3, y: rulerY - rise, width: 6, height: rise))
        drawMadeTag(name, centre: CGPoint(x: x, y: rulerY - rise - 30), px: 5, alpha: pop, ctx: ctx)
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

/// The time the playhead shows: forward through the door gag, back, then parked on the frame taken apart.
func playhead(_ t: Double) -> Double {
    let cue = MadeCue.self
    let end = 2.9
    switch t {
    case ..<cue.scrubBack: return end * clamp01((t - cue.preview) / (cue.scrubBack - cue.preview))
    case ..<cue.parked: return lerp(end, cue.frozen, easeInOut((t - cue.scrubBack) / (cue.parked - cue.scrubBack)))
    default: return cue.frozen
    }
}

let previewSmall = CGRect(x: 540 - 162, y: 560, width: 324, height: 576)
let fullFrame = CGRect(x: 0, y: 0, width: width, height: height)

func lerp(_ a: CGRect, _ b: CGRect, _ u: Double) -> CGRect {
    CGRect(
        x: lerp(a.minX, b.minX, u), y: lerp(a.minY, b.minY, u), width: lerp(a.width, b.width, u),
        height: lerp(a.height, b.height, u))
}

/// The timeline and the scene, from the ruler sliding in until the preview fills the screen.
func drawTimeline(_ t: Double, ctx: CGContext) {
    let cue = MadeCue.self
    let fade = 1 - clamp01((t - cue.grow) / 0.4)
    let cueLines = excerpt(madeSource, from: "enum MadeCue {", count: 5) + ["    ..."]
    drawCodePanel(cueLines, top: 800, age: t - cue.cuePanel, alpha: 1 - clamp01((t - cue.preview) / 0.2), ctx: ctx)
    drawRuler(t, alpha: fade, ctx: ctx)
    guard t >= cue.preview else { return }
    let at = playhead(t)
    ctx.setFillColor(accent.copy(alpha: fade)!)
    ctx.fill(CGRect(x: rulerX(at) - 4, y: rulerY - 30, width: 8, height: 70))
    // The scene's signature, and the call the preview is making right now, its time ticking with the playhead.
    let sceneLine = excerpt(sourceLines("tools/video/shared.swift"), from: "func scene(", count: 1)
    let call = "scene(\(String(format: "%.2f", at)))"
    drawCodePanel(sceneLine + ["", call], top: 1170, age: t - cue.preview - 0.2, alpha: fade, ctx: ctx)
    let grown = easeInOut(clamp01((t - cue.grow) / 0.8))
    let appear = easeOutBack(clamp01((t - cue.preview) / 0.2))
    let rect = lerp(previewSmall, fullFrame, grown)
    let popped = CGRect(
        x: rect.midX - rect.width * appear / 2, y: rect.midY - rect.height * appear / 2, width: rect.width * appear,
        height: rect.height * appear)
    drawPreview(madeDoorShot(at), t: at, in: popped, captions: 1 - grown, ctx: ctx)
}

// MARK: The stack

/// The frame that is taken apart and built again: the cat wide-eyed at the open door.
let frozenShot = madeDoorShot(MadeCue.frozen)

/// A frame seen from above and to the side, as a slab, centred on `centreY`. `u` runs from flat (0) to a slab (1).
func slab(_ u: Double, centreY: Double) -> CGAffineTransform {
    let tilt = CGAffineTransform(
        a: lerp(1, 0.42, u), b: lerp(0, 0.12, u), c: lerp(0, -0.22, u), d: lerp(1, 0.16, u), tx: 0, ty: 0)
    return CGAffineTransform(translationX: -540, y: -960).concatenating(tilt)
        .concatenating(CGAffineTransform(translationX: 540, y: lerp(960, centreY, u)))
}

/// The parts of the frozen frame, back to front, as the stack labels them.
let stackParts: [(name: String, parts: Set<WorldPart>)] = [
    ("desktop", [.desktop]), ("door", [.back]), ("cats", [.cats]), ("glow", [.front]), ("caption", []),
]

/// The frame grows to fill the screen, tilts back into a slab on the hush, and bursts into its layers on the drop.
func drawStack(_ t: Double, ctx: CGContext) {
    let cue = MadeCue.self
    let tilt = easeInOut(clamp01((t - cue.tilt) / 0.8))
    if t < cue.stack {
        ctx.saveGState()
        ctx.concatenate(slab(tilt, centreY: 1180))
        drawPreview(frozenShot, t: cue.frozen, in: fullFrame, captions: tilt, ctx: ctx)
        ctx.restoreGState()
        return
    }
    let apart = easeOutBack(clamp01((t - cue.stack) / 0.4))
    for (i, part) in stackParts.enumerated() {
        let centreY = 1180 - (Double(i) - 2) * 210 * apart
        let place = slab(1, centreY: centreY)
        ctx.saveGState()
        ctx.concatenate(place)
        ctx.clip(to: fullFrame)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.08))
        ctx.fill(fullFrame)
        if part.parts.isEmpty {
            madePixelCaptions.draw(cue.frozen, ctx: ctx)
        } else {
            drawWorld(frozenShot, t: cue.frozen, desktop: desktop, screen: screen, parts: part.parts, ctx: ctx)
        }
        ctx.restoreGState()
        let corners = [(0, 0), (width, 0), (width, height), (0, height)].map {
            CGPoint(x: $0.0, y: $0.1).applying(place)
        }
        ctx.setStrokeColor(codeGreen)
        ctx.setLineWidth(4)
        ctx.addLines(between: corners + [corners[0]])
        ctx.strokePath()
        let edge = CGPoint(x: width, y: height / 2).applying(place)
        drawMadeTag(part.name, centre: CGPoint(x: edge.x + 90, y: edge.y), alpha: apart > 0.5 ? 1 : 0, ctx: ctx)
    }
}

// MARK: The paste-in

/// What each paste adds, as the log names it.
let pasteLog = [
    "paste desktop.webp", "paste door-5.png", "draw this file", "paste cat-ginger-sit-0.png",
    "paste cat-eyes-hunting.png", "paste cat-eyes-hunting.png", "draw the glow",
]

/// The frozen frame seen from further back while it is built, so the log fits above the cat.
let buildShot: Shot = {
    var shot = frozenShot
    shot.camera = Camera(x: 125, zoom: 1.9, feet: 1480, below: 80)
    return shot
}()

/// Runs `body` in desktop points, as the frozen frame's camera sees them, moved down the screen by `drop` pixels.
func withFrozenCamera(drop: Double, ctx: CGContext, _ body: () -> Void) {
    let view = cameraView(buildShot, t: MadeCue.frozen, screen: screen)
    ctx.saveGState()
    ctx.translateBy(x: width / 2, y: height / 2 + drop)
    ctx.scaleBy(x: view.scale, y: view.scale)
    ctx.translateBy(x: -view.centre.x, y: -view.centre.y)
    body()
    ctx.restoreGState()
}

/// The frozen frame built again from nothing, a part dropping into place on each beat, with a log of each paste.
func drawBuild(_ t: Double, ctx: CGContext) {
    let cue = MadeCue.self
    ctx.setFillColor(CGColor(gray: 0, alpha: 1))
    ctx.fill(fullFrame)
    let p = spritePixel
    let catTop = ground - 32 * p
    var bodyPose = frozenShot.pose
    bodyPose.eyes = nil
    for (i, at) in cue.pastes.enumerated() where t >= at {
        let drop = -240 * (1 - easeOutBack(clamp01((t - at) / 0.22)))
        switch i {
        case 0:
            ctx.saveGState()
            ctx.translateBy(x: 0, y: drop)
            drawWorld(buildShot, t: cue.frozen, desktop: desktop, screen: screen, parts: [.desktop], ctx: ctx)
            ctx.restoreGState()
        case 1:
            withFrozenCamera(drop: drop, ctx: ctx) {
                drawSprite("door-5", x: MadeSpot.door, y: ground - 96, ctx: ctx)
            }
        case 2:
            withFrozenCamera(drop: drop, ctx: ctx) { drawDoorwayCode(cue.frozen, ctx: ctx) }
        case 3:
            withFrozenCamera(drop: drop, ctx: ctx) {
                drawCat(coat: .ginger, catX: MadeSpot.cat, pose: bodyPose, t: cue.frozen, ctx: ctx)
            }
        case 4, 5:
            withFrozenCamera(drop: drop, ctx: ctx) {
                let x = MadeSpot.cat + (i == 4 ? 9 : 18) * p
                drawSprite(Coat.ginger.face("eyes-hunting"), x: x, y: catTop + 10 * p, ctx: ctx)
            }
        default:
            withFrozenCamera(drop: drop, ctx: ctx) { drawSpill(5, ctx: ctx) }
        }
    }
    // The door sits in front of the code, so it is drawn again once the code is in.
    if t >= cue.pastes[2] {
        withFrozenCamera(drop: 0, ctx: ctx) {
            drawSprite("door-5", x: MadeSpot.door, y: ground - 96, ctx: ctx)
        }
    }
    let shown = cue.pastes.filter { t >= $0 }.count
    let lines = Array(pasteLog.prefix(shown))
    drawCodePanel(
        lines.isEmpty ? [" "] : lines, top: 540, age: t - cue.build, alpha: t < cue.built ? 1 : 0, size: 32,
        swift: false, ctx: ctx)
}

// MARK: The frames

/// Draws this video's frame `n` as the video draws it, into a context the size of the video.
func drawMadeFrame(_ n: Int, captions: Bool = true, into frame: CGContext) {
    let t = Double(n) / 30
    frame.saveGState()
    frame.translateBy(x: 0, y: height)
    frame.scaleBy(x: 1, y: -1)
    drawFrame(madeScene(t), t: t, desktop: desktop, screen: screen, ctx: frame)
    if captions { madePixelCaptions.draw(t, ctx: frame) }
    frame.restoreGState()
}

func videoContext(width: Int, height: Int) -> CGContext {
    CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
}

/// The frame zoomed into, full size, without its caption, which would clash with the one on screen.
let shownFrameImage: CGImage = {
    let frame = videoContext(width: videoWidth, height: videoHeight)
    drawMadeFrame(MadeCue.shownFrame, captions: false, into: frame)
    return frame.makeImage()!
}()

let stripScale = 0.3
let stripStep = 360.0
let stripY = 1000.0

/// The frames in the strip, drawn once each at the strip's size.
nonisolated(unsafe) var stripImages: [Int: CGImage] = [:]
let fullFrameContext = videoContext(width: videoWidth, height: videoHeight)

func stripImage(_ n: Int) -> CGImage {
    if let image = stripImages[n] { return image }
    drawMadeFrame(n, into: fullFrameContext)
    let small = videoContext(width: Int(width * stripScale), height: Int(height * stripScale))
    small.interpolationQuality = .high
    small.draw(fullFrameContext.makeImage()!, in: CGRect(x: 0, y: 0, width: small.width, height: small.height))
    stripImages[n] = small.makeImage()!
    return stripImages[n]!
}

/// The point zoomed in on: the ginger cat's left eye.
let zoomedPoint: CGPoint = {
    let t = Double(MadeCue.shownFrame) / 30
    let eye = CGPoint(x: MadeSpot.cat + 11 * spritePixel, y: ground - 20 * spritePixel)
    return onScreen(eye, shot: madeDoorShot(t), t: t, screen: screen)
}()

/// The shown frame at `scale` times its size, with the point `focus` of it at `at` on screen. Close up, its pixels
/// show as a grid.
func drawShownFrame(scale: Double, focus: CGPoint, at: CGPoint, ctx: CGContext) {
    let rect = CGRect(
        x: at.x - focus.x * scale, y: at.y - focus.y * scale, width: width * scale, height: height * scale)
    ctx.saveGState()
    ctx.interpolationQuality = scale > 1 ? .none : .high
    drawImage(shownFrameImage, in: rect, ctx: ctx)
    ctx.restoreGState()
    let grid = clamp01((scale - 5) / 4)
    guard grid > 0 else { return }
    ctx.setStrokeColor(CGColor(gray: 0, alpha: 0.35 * grid))
    ctx.setLineWidth(2)
    let first = CGPoint(x: (-rect.minX / scale).rounded(.down), y: (-rect.minY / scale).rounded(.down))
    for i in 0...Int(width / scale) + 1 {
        let x = rect.minX + (first.x + Double(i)) * scale
        ctx.move(to: CGPoint(x: x, y: 0))
        ctx.addLine(to: CGPoint(x: x, y: height))
    }
    for i in 0...Int(height / scale) + 1 {
        let y = rect.minY + (first.y + Double(i)) * scale
        ctx.move(to: CGPoint(x: 0, y: y))
        ctx.addLine(to: CGPoint(x: width, y: y))
    }
    ctx.strokePath()
}

/// A strip of film: this video's frames side by side, with sprocket holes, the frame `at` in the middle.
func drawStrip(at: Double, alpha: Double, skip: Int? = nil, ctx: CGContext) {
    let w = width * stripScale
    let h = height * stripScale
    let band = CGRect(x: 0, y: stripY - h / 2 - 50, width: width, height: h + 100)
    ctx.saveGState()
    ctx.setAlpha(alpha)
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    ctx.setFillColor(CGColor(gray: 0.06, alpha: 1))
    ctx.fill(band)
    // The holes move with the film: 6 to a frame.
    let shift = (at * stripStep).truncatingRemainder(dividingBy: stripStep / 6)
    ctx.setFillColor(CGColor(gray: 0.85, alpha: 1))
    for i in -1...Int(width / (stripStep / 6)) + 1 {
        let x = Double(i) * stripStep / 6 - shift
        for y in [band.minY + 14, band.maxY - 36] {
            ctx.addPath(
                CGPath(
                    roundedRect: CGRect(x: x, y: y, width: 26, height: 22), cornerWidth: 5, cornerHeight: 5,
                    transform: nil))
        }
    }
    ctx.fillPath()
    let middle = Int(at.rounded(.down))
    for n in middle - 3...middle + 3 where n >= 0 && n != skip {
        let x = width / 2 + (Double(n) - at) * stripStep
        let rect = CGRect(x: x - w / 2, y: stripY - h / 2, width: w, height: h)
        guard rect.maxX > 0, rect.minX < width else { continue }
        drawImage(stripImage(n), in: rect, ctx: ctx)
        drawMadeTag("frame \(n)", centre: CGPoint(x: x, y: band.maxY + 44), px: 5, ctx: ctx)
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

/// A frame zoomed into until its pixels show, shrunk into a strip of frames, and the strip speeding up until it
/// plays, then running into ffmpeg.
func drawFrames(_ t: Double, ctx: CGContext) {
    let cue = MadeCue.self
    let frameCentre = CGPoint(x: width / 2, y: height / 2)
    if t < cue.scroll {
        // Into the cat's eye until every pixel is a square, back out, then down to its place in the strip.
        let into = easeInOut(clamp01((t - cue.frames) / 1.0)) * (1 - easeInOut(clamp01((t - cue.zoomOut) / 0.4)))
        let shrink = easeInOut(clamp01((t - cue.strip) / 0.4))
        drawStrip(at: Double(cue.shownFrame), alpha: shrink, skip: cue.shownFrame, ctx: ctx)
        if shrink > 0 {
            let scale = pow(stripScale, shrink)
            let at = lerp(frameCentre, CGPoint(x: width / 2, y: stripY), (1 - 1 / scale) / (1 - 1 / stripScale))
            drawShownFrame(scale: scale, focus: frameCentre, at: at, ctx: ctx)
        } else {
            let scale = pow(16, into)
            let at = lerp(zoomedPoint, frameCentre, (1 - 1 / scale) / (1 - 1 / 16))
            drawShownFrame(scale: scale, focus: zoomedPoint, at: at, ctx: ctx)
            drawMadeTag(
                "1 of 2,073,600 pixels", centre: CGPoint(x: 540, y: 1250), px: 6,
                alpha: t > cue.frames + 0.9 && t < cue.zoomOut ? 1 : 0, ctx: ctx)
        }
        return
    }

    // ffmpeg slides in on the left, and the strip runs into it.
    let pipeIn = easeOut(clamp01((t - cue.pipe) / 0.3))
    let pipe = CGRect(x: -300 + 330 * pipeIn, y: stripY - 360, width: 300, height: 720)
    ctx.saveGState()
    if t >= cue.pipe { ctx.clip(to: CGRect(x: pipe.maxX, y: 0, width: width, height: height)) }
    drawStrip(at: stripFrame(t), alpha: 1, ctx: ctx)
    ctx.restoreGState()
    guard t >= cue.pipe else { return }
    ctx.setFillColor(pixelCream)
    ctx.addPath(pixelBoxPath(pipe, step: 6))
    ctx.fillPath()
    ctx.setFillColor(pixelPlum)
    ctx.addPath(pixelBoxPath(pipe.insetBy(dx: 6, dy: 6), step: 6))
    ctx.fillPath()
    let label = "ffmpeg"
    drawPixelText(
        label, at: CGPoint(x: pipe.midX - pixelTextWidth(label, px: 7) / 2, y: pipe.midY - 24), px: 7,
        colour: pixelCream, ctx: ctx)
    guard t >= cue.file else { return }
    let out = easeOutBack(clamp01((t - cue.file) / 0.25))
    drawMadeTag("made.mp4", centre: CGPoint(x: pipe.midX, y: pipe.maxY + 70), px: 8 * out, ctx: ctx)
}

// MARK: The music

/// This video's music, as the sound program wrote it before the picture is drawn: one channel, -1 to 1.
let musicSamples: [Double] = {
    guard let stages,
        let data = try? Data(contentsOf: stages.deletingLastPathComponent().appendingPathComponent("music.wav"))
    else { return [] }
    // A 44-byte header, then 16-bit stereo frames with the same sample on both sides.
    return stride(from: 44, to: data.count - 3, by: 4).map { i in
        Double(Int16(bitPattern: UInt16(data[i]) | UInt16(data[i + 1]) << 8)) / 32_000
    }
}()

/// The sample the wave stops on to be zoomed into: in the middle of a melody note, with nothing else playing.
let heldSample = Int((MadeCue.samples + 0.1) * 48_000)

/// The real line that makes a melody note, from the sound program, split at its products to fit a phone.
let noteLines: [String] = {
    let sound = sourceLines("tools/video/sound/main.swift")
    let pitch = excerpt(sound, from: "let f = midi(note + 12)", count: 1)
    let shape = excerpt(sound, from: "square(u * f *", count: 1)
    var parts: [String] = []
    var depth = 0
    var part = ""
    var rest = Substring(shape[0])
    while let c = rest.first {
        if c == "(" { depth += 1 }
        if c == ")" { depth -= 1 }
        if depth == 0 && rest.hasPrefix(" * ") {
            parts.append(part)
            part = "*"
            rest = rest.dropFirst(2)
            continue
        }
        part.append(c)
        rest = rest.dropFirst()
    }
    parts.append(part)
    return ["// one melody note, u seconds in"] + pitch + [parts[0]] + parts.dropFirst().map { "    " + $0 }
}()

/// The music's last 2 seconds as a wave, scrolling as it plays. It stops on a melody note and zooms in until each
/// sample is a dot.
func drawSound(_ t: Double, ctx: CGContext) {
    let cue = MadeCue.self
    let box = CGRect(x: 60, y: 540, width: 960, height: 420)
    ctx.setFillColor(codeBackground.copy(alpha: 0.96)!)
    ctx.addPath(CGPath(roundedRect: box, cornerWidth: 18, cornerHeight: 18, transform: nil))
    ctx.fillPath()
    let zoom = easeInOut(clamp01((t - cue.samples) / 0.6))
    let end = min(Int(t * 48_000), heldSample)
    let span = 96_000 * pow(120 / 96_000, zoom)
    let first = Double(end) - span
    let mid = box.midY
    let window = musicSamples[max(0, end - 96_000)..<min(end, musicSamples.count)]
    let fit = box.height / 2 * 0.9 / max(0.05, window.map(abs).max() ?? 0)
    ctx.saveGState()
    ctx.clip(to: box)
    if span > box.width {
        ctx.setFillColor(codeGreen)
        let perColumn = span / box.width
        for column in 0..<Int(box.width) {
            let a = max(0, Int(first + Double(column) * perColumn))
            let b = min(Int(first + Double(column + 1) * perColumn), musicSamples.count)
            guard a < b else { continue }
            let slice = musicSamples[a..<b]
            let top = mid - slice.max()! * fit
            let bottom = mid - slice.min()! * fit
            ctx.fill(CGRect(x: box.minX + Double(column), y: top, width: 1, height: max(2, bottom - top)))
        }
    } else {
        for i in 0..<Int(span) {
            let index = Int(first) + i
            guard index >= 0, index < musicSamples.count else { continue }
            let x = box.minX + (Double(i) + 0.5) * box.width / span
            let y = mid - musicSamples[index] * fit
            ctx.setFillColor(codeGreen.copy(alpha: 0.5)!)
            ctx.fill(CGRect(x: x - 1.5, y: min(y, mid), width: 3, height: abs(y - mid)))
            ctx.setFillColor(codeGreen)
            ctx.fillEllipse(in: CGRect(x: x - 7, y: y - 7, width: 14, height: 14))
        }
    }
    ctx.restoreGState()
    ctx.setStrokeColor(codeGreen.copy(alpha: 0.6)!)
    ctx.setLineWidth(4)
    ctx.addPath(CGPath(roundedRect: box, cornerWidth: 18, cornerHeight: 18, transform: nil))
    ctx.strokePath()
    drawCodePanel(noteLines, top: 1000, age: t - cue.maths, alpha: t >= cue.maths ? 1 : 0, size: 36, ctx: ctx)
}

// MARK: The scene

/// Draws the frame you are watching.
// If you paused to read this: hi.
func madeScene(_ t: Double) -> Shot {
    let cue = MadeCue.self
    var shot = madeDoorShot(t)
    // TODO: stop the cats opening this door.
    let room = clamp01((t - cue.room) / 0.5) * (1 - clamp01((t - cue.leaving) / 0.5))
    guard room > 0 else { return shot }
    shot.draw(.screen) { ctx in
        drawRoom(t, alpha: room, ctx: ctx)
        guard room == 1 else { return }
        switch t {
        case ..<cue.tilt: drawTimeline(t, ctx: ctx)
        case ..<cue.build: drawStack(t, ctx: ctx)
        case ..<cue.frames: drawBuild(t, ctx: ctx)
        case ..<cue.music: drawFrames(t, ctx: ctx)
        default: drawSound(t, ctx: ctx)
        }
    }
    // A flash as the stack bursts apart, and as the frame is done.
    for (at, size) in [(cue.stack, 0.35), (cue.built, 0.3)] where t >= at {
        shot.flash += size * clamp01(1 - (t - at) / 0.2)
    }
    return shot
}

let madeCaptions: [(Double, String)] = [
    (0, "how my cat videos\nare *made*"),
    (MadeCue.slam, "*nope*"),
    (3.5, "no video editor,\njust *code*"),
    (5.5, "every moment\ngets a *time*"),
    (MadeCue.preview, "each frame asks\none *question*"),
    (MadeCue.parked, "what's on screen\nat time *t*?"),
    (MadeCue.grow, "no memory,\njust *time*"),
    (MadeCue.tilt, ""),
    (MadeCue.stack, "a frame is\na *stack*"),
    (MadeCue.build, "*paste* the\nsprites in"),
    (MadeCue.pastes[4], "eyes go on\n*separately*"),
    (MadeCue.frames, "*8 MB* of\npixels each"),
    (MadeCue.strip, "then do it\n*1,200 times*"),
    (MadeCue.pipe, "*10 GB* straight\ninto ffmpeg"),
    (MadeCue.music, "the music has\n*no files*"),
    (MadeCue.maths, "every note\nis *maths*"),
    (MadeCue.samples, "*48,000* numbers\na second"),
    (MadeCue.leaving, ""),
    (MadeCue.bigSlam, "that's enough\nof *that*"),
    (MadeCue.hammer, "all I've got\nis a *hammer*"),
    (MadeCue.leave, "so everything\nlooks like *code*"),
]

/// The captions in the pixel look, knocked by every slam, paste and paw.
let madePixelCaptions = PixelCaptions(
    madeCaptions,
    hits: [(MadeCue.slam, true), (MadeCue.paw, false), (MadeCue.stack, true), (MadeCue.bigSlam, true)]
        + MadeCue.pastes.map { ($0, false) } + [(MadeCue.lastPaw, false)])

#endif

// MARK: - Sound

#if SOUND

/// The made video's music: the theme twice.
func madeSoundtrack(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: MadeVideo().length)
    let theme = music(parts)
    track.mix(theme, from: 0, length: duration, at: 0)
    // The second time through, the melody plays alone while its maths is on screen.
    let alone = (MadeCue.maths - duration)..<(MadeCue.tutti - duration)
    let melody = music(parts.intersection([.melody]))
    track.mix(theme, from: 0, length: alone.lowerBound, at: duration)
    track.mix(melody, from: alone.lowerBound, length: alone.upperBound - alone.lowerBound, at: MadeCue.maths)
    track.mix(theme, from: alone.upperBound, length: duration - alone.upperBound, at: MadeCue.tutti)
    return track
}

/// A door creaking: clicks that speed up then slow down, each ringing 2 wooden tones.
struct Creak {
    let length: Double
    let rate = 48_000.0
    var time = 0.0
    var phase = 0.0
    var ring = 1.0

    mutating func next() -> Double {
        let swell = sin(.pi * time / length)
        time += 1 / rate
        phase += (30 + 45 * swell) / rate
        ring += 1 / rate
        if phase >= 1 {
            phase -= 1
            ring = 0
        }
        let wood =
            sin(2 * .pi * 720 * ring)
            + 0.6 * sin(2 * .pi * 1630 * ring)
        return wood * exp(-260 * ring) * swell
    }
}

extension Effects {
    func creak(_ at: Double, length: Double, gain: Double = 0.3) {
        var creak = Creak(length: length)
        track.add(at: at, length: length, gain: gain) { _ in creak.next() }
    }
    /// The door slamming: a low thud, a knock of wood and the latch.
    func slam(_ at: Double, gain: Double = 1) {
        track.add(
            at: at, length: 0.35, gain: 0.9 * gain, glide(from: 120, to: 38, over: 0.3) >>> { $0 * exp(-$1 * 11) })
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.12, gain: 0.5 * gain) { u in filter(noise.next(), cutoff: 1400) * exp(-u * 45) }
        click(at + 0.03)
    }

    /// The made video's sound effects.
    func made() {
        let cue = MadeCue.self
        // The door swings wide, the cat trembles and slams it, then sighs and paws it open, and in we go.
        creak(cue.swingOpen, length: 0.25, gain: 0.25)
        whoosh(cue.swingOpen, length: 0.3, gain: 0.3)
        for i in 0..<2 { tick(cue.tremble + Double(i) * 0.25, gain: 0.08) }
        swipe(cue.slam - 0.1)
        slam(cue.slam)
        sigh(cue.slam + 0.5)
        swipe(cue.paw - 0.05, gain: 0.5)
        creak(cue.paw, length: 0.3, gain: 0.25)
        whoosh(cue.dive, length: 0.5, gain: 0.45)

        // The timeline and the scene.
        whoosh(cue.ruler, length: 0.4, gain: 0.3)
        for (i, marker) in cue.markers.enumerated() { pop(marker, 1 + 0.1 * Double(i)) }
        tick(cue.cuePanel + 0.05, gain: 0.15)
        pop(cue.preview, 0.8)
        whoosh(cue.preview, length: cue.scrubBack - cue.preview, gain: 0.12)
        whoosh(cue.scrubBack, length: 0.5, gain: 0.2)
        tick(cue.parked + 0.05, gain: 0.15)
        whoosh(cue.grow, length: 0.8, gain: 0.3)

        // The stack bursts apart, and the frame is pasted back together.
        slam(cue.stack, gain: 0.7)
        whoosh(cue.stack, length: 0.4, gain: 0.4)
        for (i, paste) in cue.pastes.enumerated() { pop(paste, 0.8 + 0.08 * Double(i)) }
        sparkle(cue.built)

        // A frame is zoomed into, then a strip of them speeds up until it plays, into ffmpeg.
        whoosh(cue.frames, length: 1.0, gain: 0.35)
        whoosh(cue.zoomOut, length: 0.4, gain: 0.25)
        whoosh(cue.strip, length: 0.4, gain: 0.25)
        // A projector's click for every frame that passes the middle, speeding up into a whirr.
        var passed = Int(stripFrame(cue.scroll))
        for step in 0..<Int((cue.music - cue.scroll) * 480) {
            let at = cue.scroll + Double(step) / 480
            guard Int(stripFrame(at)) > passed else { continue }
            passed = Int(stripFrame(at))
            tick(at, gain: 0.07)
        }
        whoosh(cue.pipe, length: 0.5, gain: 0.3)
        pop(cue.file, 1.2)

        // The melody on its own, its maths popping in, then the wave held and zoomed into.
        tick(cue.maths + 0.05, gain: 0.15)
        whoosh(cue.samples, length: 0.6, gain: 0.3)

        // Back out, every cat slams the door, the hammer hops, and the door creaks open again.
        slam(cue.bigSlam, gain: 1.2)
        // A tick each time the hammer lands back on the Dock.
        for beat in 1...5 { tick(cue.hammer + Double(beat) * Score.beat, gain: 0.12) }
        for i in 0..<10 { tick(cue.leave + Double(i) * 0.12, gain: 0.06) }
        creak(cue.lastCreak, length: 0.5)
        swipe(cue.lastPaw - 0.05, gain: 0.4)
        creak(cue.lastPaw, length: 0.2, gain: 0.25)
    }
}

#endif
