// The glitch video, made 2026-12-17. A black cat crosses the Dock twice, the same way both times, and ginger swats
// it. It shatters, and the screen turns into falling green code. He plays in the code until he taps a glowing symbol,
// the desktop snaps back, and he turns to the camera: "I think he's onto me". Frame 0 is a flash-forward into the code,
// which rewinds to the start of the story. One column of the rain hides the sentence "I SEE YOU THERE".

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Ginger breaks the simulation.
struct GlitchVideo: Video {
    let name = "glitch"
    #if PICTURE
    func scene(_ t: Double) -> Shot { glitchScene(t) }
    var captions: [(Double, String)] { glitchCaptionLines }
    var pixelCaptions: PixelCaptions? { glitchPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.glitch() }
    func musicParts(_ parts: Set<Part>) -> Track { glitchMusic(parts) }
    #endif
}

/// Every moment the picture and the sound share, in seconds. Story times and video times are the same from `story`.
enum GlitchCue {
    /// Frame 0 to here is a flash-forward into the code, from `flashFrom` in the story.
    static let flash = 1.5
    static let flashFrom = 8.0
    /// Then the picture rewinds to the swat, and cuts hard to the start of the story.
    static let rewindTo = 5.0
    static let story = 2.0
    /// The black cat's 2 walks across the Dock, the same both times. It blinks out between them.
    static let walks = [2.0, 3.0]
    static let walkLength = 0.9
    /// It sticks beside him, stuttering, until he swats it.
    static let stuck = 3.9
    static let crouch = 4.0
    static let swat = 5.0
    /// The music stops like tape on the swat, then comes back crunched on bar 4.
    static let tapeStop = 5.5
    static let crunch = 6.0
    /// The code spreads out from the swat until it fills the screen.
    static let filled = 7.5
    /// Bar 5: he swats the falling characters, right then left.
    static let flies = [8.0, 8.5]
    /// A character lands beside him, and he swats it away.
    static let lands = 9.0
    static let flick = 9.5
    /// His paws turn to code.
    static let paws = 10.0
    /// A column of code pours down at him, and he leaps clear in slow motion.
    static let pour = 11.0
    static let leap = 12.0
    static let landed = 13.0
    /// The breakdown: the glowing symbol, and his slow reach for it.
    static let symbol = Music.breakdown
    static let reach = 13.5
    /// The drop: he taps it, and the desktop snaps back.
    static let snap = Music.drop
    /// He looks round, then at the camera, then squints.
    static let look = 16.0
    static let atCamera = 16.5
    static let squint = 17.0
    static let end = duration
}

#if PICTURE

// MARK: - Characters

/// Half-width katakana on the caption font's 5 by 7 grid, as old LCD character chips drew them, by their sounds.
let glitchKana: [String: [String]] = [
    "a": ["#####", "....#", "..#.#", "..##.", "..#..", "..#..", ".#..."],
    "i": ["....#", "...#.", "..#..", ".##..", "#.#..", "..#..", "..#.."],
    "u": ["..#..", "#####", "#...#", "#...#", "....#", "...#.", "..#.."],
    "e": [".....", "#####", "..#..", "..#..", "..#..", "..#..", "#####"],
    "o": ["...#.", "#####", "...#.", "..##.", ".#.#.", "#..#.", "...#."],
    "ka": [".#...", "#####", ".#..#", ".#..#", ".#..#", "#...#", "#..#."],
    "ki": ["..#..", "#####", "..#..", "#####", "..#..", "..#..", "..#.."],
    "ku": [".####", ".#..#", "#...#", "....#", "...#.", "..#..", ".#..."],
    "ke": [".#...", ".####", "#..#.", "...#.", "...#.", "...#.", "..#.."],
    "ko": [".....", "#####", "....#", "....#", "....#", "#####", "....."],
    "sa": [".#.#.", "#####", ".#.#.", ".#.#.", "...#.", "..#..", ".#..."],
    "shi": [".....", "##...", "....#", "##..#", "....#", "...#.", "###.."],
    "su": [".....", "#####", "....#", "...#.", "..#..", ".#.#.", "#...#"],
    "se": [".#...", "#####", ".#..#", ".#.#.", ".#...", ".#...", "..###"],
    "so": [".....", "#...#", "#...#", ".#..#", "....#", "...#.", ".##.."],
    "ta": [".####", ".#..#", "#.#.#", "...##", "...#.", "..#..", ".#..."],
    "chi": ["...#.", "###..", "..#..", "#####", "..#..", "..#..", ".#..."],
    "tsu": [".....", "#.#.#", "#.#.#", "....#", "...#.", "..#..", ".#..."],
    "te": [".###.", ".....", "#####", "..#..", "..#..", "..#..", ".#..."],
    "to": [".#...", ".#...", ".##..", ".#.#.", ".#...", ".#...", ".#..."],
    "na": ["..#..", "..#..", "#####", "..#..", "..#..", ".#...", "#...."],
    "ni": [".....", ".###.", ".....", ".....", ".....", "#####", "....."],
    "nu": [".....", "#####", "....#", ".#.#.", "..#..", ".#.#.", "#...."],
    "ne": ["..#..", "#####", "...#.", "..#..", ".##.#", "#.#..", "..#.."],
    "no": ["...#.", "...#.", "...#.", "...#.", "..#..", ".#...", "#...."],
    "ha": [".....", ".#.#.", ".#.#.", ".#.#.", "#...#", "#...#", "#...#"],
    "hi": ["#....", "#....", "#..##", "###..", "#....", "#....", ".####"],
    "fu": [".....", "#####", "....#", "....#", "...#.", "..#..", ".#..."],
    "ho": ["..#..", "#####", "..#..", "..#..", "#.#.#", "#.#.#", "..#.."],
    "ma": [".....", "#####", "....#", "...#.", "#.#..", ".#...", "..#.."],
    "mu": ["..#..", "..#..", ".#...", ".#...", "#..#.", "#####", "....#"],
    "me": ["....#", "....#", ".#.#.", "..#..", ".#.#.", "#....", "....."],
    "mo": [".###.", "..#..", "#####", "..#..", "..#..", "..#..", "...##"],
    "ya": [".#...", "#####", ".#..#", ".#.#.", ".#...", ".#...", ".#..."],
    "yu": [".....", ".###.", "...#.", "...#.", "...#.", "#####", "....."],
    "yo": ["#####", "....#", "....#", ".####", "....#", "....#", "#####"],
    "ra": [".###.", ".....", "#####", "....#", "....#", "...#.", "..#.."],
    "ri": ["#..#.", "#..#.", "#..#.", "#..#.", "...#.", "..#..", ".#..."],
    "ru": ["..#..", "..#..", "#.#..", "#.#..", "#.#.#", "#.##.", "#...."],
    "re": ["#....", "#....", "#....", "#...#", "#..#.", "#.#..", "##..."],
    "ro": [".....", "#####", "#...#", "#...#", "#...#", "#####", "....."],
    "wa": ["#####", "#...#", "#...#", "....#", "...#.", "..#..", ".#..."],
    "n": [".....", "##...", "....#", "....#", "...#.", "..#..", "##..."],
    // The small ya of "nya", and the long vowel mark turned upright, as it is in vertical writing.
    "small ya": [".....", ".....", ".#...", "####.", ".#.#.", ".#...", ".#..."],
    "long": ["..#..", "..#..", "..#..", "..#..", "..#..", "..#..", "..#.."],
]

/// The rain's characters: the katakana mirrored, as the film's are, with digits and a few capitals mixed in.
let glitchRainGlyphs: [[String]] =
    glitchKana.keys.sorted().filter { $0 != "small ya" && $0 != "long" }.map { key in
        glitchKana[key]!.map { String($0.reversed()) }
    } + "0123456789AEKRTZ".map { pixelGlyphs[$0]! }

/// Words the right way round, fixed in their cells: "neko" (cat) and "nyaa" (meow), by column and first row.
let glitchHiddenWords: [(column: Int, row: Int, word: [String])] = [
    (20, 9, ["ne", "ko"]),
    (7, 18, ["ni", "small ya", "long"]),
]

/// The sentence hidden in one column, top to bottom.
let glitchSentence = "I SEE YOU THERE"
let glitchSentenceColumn = 3

/// The kanji for cat, 13 by 11, for the glowing symbol.
let glitchKanji = [
    "#...#..#...#.",
    ".#.#..#######",
    "..#....#...#.",
    ".#.#.........",
    "...#..#######",
    "..##..#..#..#",
    ".#.#..#..#..#",
    "#..#..#######",
    "...#..#..#..#",
    "...#..#..#..#",
    ".##...#######",
]

// MARK: - Places

/// Ginger's place on the Dock, and where the leap lands him, in screen points.
let glitchHome = 130.0
let glitchLanding = 60.0
/// Where the black cat stops beside him, and where each walk starts, off the left of the frame.
let glitchBlackStop = 250.0
let glitchBlackStart = -130.0
/// Where the swat hits the black cat, which the code spreads from.
let glitchHit = CGPoint(x: glitchBlackStop + 50, y: ground - 50)
/// Where his reach meets the glowing symbol.
let glitchSymbol = CGPoint(x: glitchLanding + 145, y: ground - 64)
/// Where the character he swats away lands.
let glitchLanded = CGPoint(x: glitchHome + 152, y: ground)
/// Water below the screenshot, so the wide shots can put his feet high enough for the Dock to clear TikTok's caption.
let glitchBelow = 160.0

/// The rain's grid in video pixels: a 5 by 7 glyph at 6 pixels a font pixel, in cells 42 wide and 54 tall.
let glitchPx = 6.0
let glitchCellWidth = 42.0
let glitchCellHeight = 54.0
let glitchColumns = 26
let glitchRows = 36
let glitchLeft = 6.0

func glitchCellX(_ column: Int) -> Double { glitchLeft + Double(column) * glitchCellWidth }

// MARK: - Video pixels

/// Where a point in the context's current space lands in the frame, in video pixels with y going down.
func glitchVideoPoint(_ p: CGPoint, ctx: CGContext) -> CGPoint {
    let device = p.applying(ctx.ctm)
    return CGPoint(x: device.x, y: height - device.y)
}

/// Video pixels per screen point in the context's current space.
func glitchScale(_ ctx: CGContext) -> Double { abs(ctx.ctm.a) }

/// Draws `body` in video pixels with y going down, whatever camera the context is in.
func glitchInVideoPixels(_ ctx: CGContext, _ body: () -> Void) {
    ctx.saveGState()
    ctx.concatenate(ctx.ctm.inverted())
    ctx.translateBy(x: 0, y: height)
    ctx.scaleBy(x: 1, y: -1)
    body()
    ctx.restoreGState()
}

/// Draws a glyph with its top-left corner at `x`, `y`, in video pixels, centred in a 5-wide cell.
func glitchDrawGlyph(_ rows: [String], x: Double, y: Double, px: Double, colour: CGColor, ctx: CGContext) {
    let inset = Double(5 - (rows.first?.count ?? 5)) / 2 * px
    ctx.setFillColor(colour)
    for (row, line) in rows.enumerated() {
        for (column, pixel) in line.enumerated() where pixel == "#" {
            ctx.fill(CGRect(x: x + inset + Double(column) * px, y: y + Double(row) * px, width: px, height: px))
        }
    }
}

/// The rain's green at a brightness from 0 to 1, and a pale green-white for the head of a stream.
func glitchGreen(_ light: Double) -> CGColor {
    light > 1
        ? CGColor(srgbRed: 0.82, green: 1, blue: 0.86, alpha: 1)
        : CGColor(srgbRed: 0.08 * light, green: 0.95 * light, blue: 0.32 * light, alpha: 1)
}

// MARK: - Timing

/// How far through the slow-motion leap he is: quick off the Dock, slow in the air, quick to land.
func glitchLeapProgress(_ t: Double) -> Double {
    let u = clamp01((t - GlitchCue.leap) / (GlitchCue.landed - GlitchCue.leap))
    return remap(u, [(0, 0), (0.2, 0.32), (0.8, 0.68), (1, 1)])
}

/// The left edge of ginger's frame.
func glitchGingerX(_ t: Double) -> Double {
    if t < GlitchCue.leap { return glitchHome }
    if t < GlitchCue.landed { return lerp(glitchHome, glitchLanding, glitchLeapProgress(t)) }
    return glitchLanding
}

/// The black cat's frame and pose, or nil when it is not there. It walks across twice, blinks out between, then sticks
/// beside him and stutters in place until the swat breaks it.
func glitchBlackCat(_ t: Double) -> (x: Double, pose: Pose)? {
    let cue = GlitchCue.self
    guard t >= cue.story && t < cue.swat else { return nil }
    if t >= cue.walks[1] && t < cue.walks[1] + 0.067 { return nil }
    for walk in cue.walks where t >= walk && t < walk + cue.walkLength {
        let x = lerp(glitchBlackStart, glitchBlackStop, (t - walk) / cue.walkLength)
        return (x, Pose(animation: "walk", frame: Int((t - walk) / 0.075) % 4))
    }
    if t >= cue.stuck {
        let frame = Int((t - cue.stuck) / 0.07) % 2
        return (glitchBlackStop + Double(frame) * 3, Pose(animation: "walk", frame: frame))
    }
    return (glitchBlackStop, Pose(animation: "walk", frame: 0))
}

/// Where ginger looks while he sits.
func glitchEyes(_ t: Double) -> Eyes {
    let cue = GlitchCue.self
    if t < cue.stuck {
        // He follows the black cat, which snaps his eyes back left when it starts again.
        guard let black = glitchBlackCat(t) else { return .gaze(-1, 0) }
        let dx = black.x - glitchHome
        return .gaze(dx < -40 ? -1 : dx > 40 ? 1 : 0, 0)
    }
    let keys: [(Double, Eyes)] = [
        (cue.stuck, .gaze(1, 0)), (5.3, .gaze(1, 0)), (5.75, .gaze(-1, 0)), (6.25, .gaze(1, -1)),
        (6.75, .gaze(-1, -1)), (7.25, .gaze(0, -1)), (8.6, .gaze(1, -1)), (9.65, .gaze(1, 1)), (cue.paws, .gaze(0, 1)),
        (10.5, .named("hunting")), (cue.pour, .gaze(0, -1)), (11.5, .named("hunting")), (cue.landed, .gaze(1, -1)),
        (cue.snap, .named("hunting")), (14.5, .gaze(-1, 0)), (15.0, .gaze(1, 0)), (15.5, .gaze(-1, 0)),
        (cue.look, .gaze(1, 0)), (cue.atCamera, .gaze(0, 0)), (cue.squint, .named("fed-up")),
    ]
    return keys.last(where: { $0.0 <= t })?.1 ?? .gaze(0, 0)
}

/// Ginger's pose.
func glitchGinger(_ t: Double) -> Pose {
    let cue = GlitchCue.self
    // The slow reach for the symbol, touching it on the drop.
    if let frame = clipFrame([0, 1, 2, 3, 4], [0.25, 0.25, 0.15, 0.15, 0.12], t - cue.reach) {
        return Pose(animation: "swat-right", frame: frame)
    }
    let swats = [(cue.swat, "right"), (cue.flies[0], "right"), (cue.flies[1], "left"), (cue.flick, "right")]
    for (at, side) in swats {
        if let frame = clipFrame(swatClip.0, swatClip.1, t - at + swatHitsAfter) {
            return Pose(animation: "swat-\(side)", frame: frame)
        }
    }
    if t >= cue.crouch && t < cue.swat {
        return Pose(animation: "crouch", frame: clipFrame([0, 1, 0, 1, 0, 1, 0, 1], every: 0.12, t - cue.crouch) ?? 1)
    }
    if t >= cue.lands - 0.1 && t < cue.flick { return Pose(animation: "crouch", frame: 0) }
    if t >= cue.leap && t < cue.landed {
        return Pose(animation: "leap", flipped: true, lift: (sin(.pi * glitchLeapProgress(t)) * 16).rounded())
    }
    let lift = hop(t - cue.walks[1] - 0.05, height: 3) + hop(t - cue.landed, height: 2) + hop(t - cue.snap - 0.3)
    return Pose(eyes: glitchEyes(t), lift: lift)
}

/// The camera for each shot.
func glitchCamera(_ t: Double) -> Camera {
    let cue = GlitchCue.self
    switch t {
    case ..<cue.stuck:
        return Camera(x: 230, zoom: 1.25, feet: 1350, below: glitchBelow)
    case ..<cue.crunch:
        // A push in on the two cats once the black cat sticks, both faces clear of TikTok's buttons.
        let u = easeInOut(clamp01((t - cue.stuck) / (cue.swat - cue.stuck)))
        return Camera(
            x: lerp(230, 258, u), zoom: lerp(1.25, 1.6, u), feet: lerp(1350, 1400, u), below: glitchBelow)
    case ..<cue.flies[0]:
        return Camera(x: 230, zoom: 1.1, feet: 1350, below: glitchBelow)
    case ..<cue.lands:
        return Camera(x: 194, zoom: 1.6, feet: 1350, below: glitchBelow)
    case ..<cue.paws:
        return Camera(x: 236, zoom: 2.2, feet: 1400, below: glitchBelow)
    case ..<cue.pour:
        // Close on his paws, tilting up to his face.
        let u = easeInOut(clamp01((t - cue.paws) / 0.9))
        return Camera(x: 194, zoom: 2.6, below: 200, middle: lerp(ground - 15, ground - 72, u))
    case ..<cue.landed:
        return Camera(x: 170, zoom: 1.3, feet: 1400, below: glitchBelow)
    case ..<cue.snap:
        let u = easeOut(clamp01(t - cue.landed))
        return Camera(x: 166, zoom: lerp(1.6, 1.9, u), feet: 1450, below: glitchBelow)
    case ..<cue.look:
        return Camera(x: 158, zoom: 1.5, feet: 1350, below: glitchBelow)
    default:
        // The slow push in to his face for the look.
        let u = easeInOut(clamp01((t - cue.look) / 3.5))
        return Camera(x: lerp(158, 124, u), zoom: lerp(1.5, 2.3, u), feet: lerp(1350, 1300, u), below: glitchBelow)
    }
}

// MARK: - The rain

/// How lit cell `column`, `row` is: 2 streams fall down each column, each a bright head with a fading tail. Over 1
/// marks a head.
func glitchLight(_ column: Int, _ row: Int, _ t: Double) -> Double {
    var light = 0.0
    for k in 0..<2 {
        let n = column * 2 + k
        let speed = 8 + 11 * hash(n * 17 + 3)
        let tail = 7 + 15 * hash(n * 31 + 7)
        let period = 44 + 34 * hash(n * 29 + 5)
        let head = (t * speed + period * hash(n * 37 + 11)).truncatingRemainder(dividingBy: period) - 6
        let behind = head - Double(row)
        guard behind >= 0 && behind < tail else { continue }
        light = max(light, behind < 1 ? 1.5 : pow(1 - behind / tail, 1.3))
    }
    return light
}

/// The character in a cell. Each cell changes at its own rate, and the hidden words never change.
func glitchCharacter(_ column: Int, _ row: Int, _ t: Double) -> [String] {
    for hidden in glitchHiddenWords where hidden.column == column {
        let i = row - hidden.row
        if i >= 0 && i < hidden.word.count { return glitchKana[hidden.word[i]]! }
    }
    let rate = 0.4 + 3 * hash(column * 7 + row * 131)
    let tick = Int((t * rate + hash(column * 3 + row * 17)).rounded(.down))
    let pick = hash(column * 7919 + row * 104_729 + tick * 15_485_863)
    return glitchRainGlyphs[min(glitchRainGlyphs.count - 1, Int(pick * Double(glitchRainGlyphs.count)))]
}

/// The code behind the cats: black cells with falling characters, spreading out from the swat until they fill the
/// screen, the column that pours at him, the hidden sentence, and the parting round the glowing symbol.
struct GlitchRain: Layer {
    /// Story time.
    let time: Double
    var depth: Depth { .desktop }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let cue = GlitchCue.self
        let s = time
        guard s >= cue.swat && s < cue.snap else { return }
        let full = s >= cue.filled
        let centre = glitchVideoPoint(glitchHit, ctx: ctx)
        let spread = pow(clamp01((s - cue.swat) / (cue.filled - cue.swat)), 1.6)
        let radius = full ? Double.infinity : (20 + 680 * spread) * glitchScale(ctx)
        let pourX = glitchVideoPoint(CGPoint(x: glitchHome + 64, y: ground), ctx: ctx).x
        let groundY = glitchVideoPoint(CGPoint(x: 0, y: ground), ctx: ctx).y
        let partX = glitchVideoPoint(CGPoint(x: glitchSymbol.x - 40, y: ground), ctx: ctx).x
        let open = s >= cue.symbol ? 380 * easeOut(clamp01((s - cue.symbol) / 0.4)) : -1000
        let sentence = s >= cue.flashFrom && s < cue.snap

        /// The sentence falls as one block, its letters never changing, brightest at the bottom like a stream.
        func drawGlitchSentence(_ s: Double, fade: Double) {
            let top = 290 + 32 * (s - cue.flashFrom)
            let letters = Array(glitchSentence)
            for (i, letter) in letters.enumerated() where letter != " " {
                let light = lerp(0.5, 0.9, Double(i) / Double(letters.count - 1)) * fade
                guard light > 0.06 else { continue }
                glitchDrawGlyph(
                    pixelGlyphs[letter]!, x: glitchCellX(glitchSentenceColumn), y: top + Double(i) * glitchCellHeight,
                    px: glitchPx, colour: glitchGreen(light), ctx: ctx)
            }
        }

        glitchInVideoPixels(ctx) {
            if full {
                ctx.setFillColor(CGColor(gray: 0, alpha: 1))
                ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            }
            for column in 0..<glitchColumns {
                let x = glitchCellX(column)
                let middle = x + glitchCellWidth / 2 - 6
                let fade = clamp01((abs(middle - partX) - open) / 100)
                let pouring = s >= cue.pour && abs(middle - pourX) < 60
                for row in 0..<glitchRows {
                    let y = Double(row) * glitchCellHeight
                    var light = glitchLight(column, row, s)
                    if !full {
                        let distance = hypot(middle - centre.x, y + 27 - centre.y)
                        guard distance < radius else { continue }
                        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
                        ctx.fill(CGRect(x: x - 6, y: y, width: glitchCellWidth, height: glitchCellHeight))
                        // The edge where the desktop is breaking up glows.
                        if radius - distance < 70 { light = max(light, 0.9) }
                    }
                    if pouring {
                        // Its head reaches where he sat as he leaps clear, then it carries on down.
                        let head = (s - cue.pour) * groundY / 1.3 / glitchCellHeight
                        let behind = head - Double(row)
                        if behind >= 0 && behind < groundY / glitchCellHeight {
                            light = max(light, behind < 1 ? 1.5 : 1)
                        }
                    }
                    if sentence && column == glitchSentenceColumn { continue }
                    light *= fade
                    guard light > 0.06 else { continue }
                    glitchDrawGlyph(
                        glitchCharacter(column, row, s), x: x, y: y + 6, px: glitchPx, colour: glitchGreen(light),
                        ctx: ctx)
                }
            }
            if sentence {
                drawGlitchSentence(s, fade: clamp01((abs(glitchCellX(glitchSentenceColumn) + 15 - partX) - open) / 100))
            }
        }
    }
}

// MARK: - Code in front of the cats

/// A burst of characters flying out from `origin`, in video pixels, falling as they go.
func drawGlitchBurst(
    origin: CGPoint, age: Double, seed: Int, count: Int, life: Double, push: Double, spread: CGSize = .zero,
    ctx: CGContext
) {
    guard age >= 0 && age < life else { return }
    for i in 0..<count {
        let n = seed * 97 + i
        let angle = -.pi / 2 + (hash(n) - 0.5) * 2.6
        let speed = 250 + 550 * hash(n + 1)
        let start = CGPoint(
            x: origin.x + (hash(n + 2) - 0.5) * spread.width, y: origin.y + (hash(n + 3) - 0.5) * spread.height)
        let x = start.x + (cos(angle) * speed + push) * age
        let y = start.y + sin(angle) * speed * age + 800 * age * age
        let light = 1.2 * (1 - age / life)
        let glyph = glitchRainGlyphs[Int(hash(n + 4) * Double(glitchRainGlyphs.count))]
        glitchDrawGlyph(glyph, x: x, y: y, px: 4, colour: glitchGreen(min(1, light)), ctx: ctx)
    }
}

/// Code in front of the cats: flickers on the stuck black cat, its shatter, the characters he swats, and the glowing
/// symbol.
struct GlitchFront: Layer {
    /// Story time.
    let time: Double
    var depth: Depth { .front }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let cue = GlitchCue.self
        let s = time
        let p = spritePixel
        let frameTop = ground - 32 * p
        let scale = glitchScale(ctx)
        // Points to video pixels, worked out before leaving the camera's space.
        let blackBody = glitchVideoPoint(CGPoint(x: glitchBlackStop + 64, y: ground - 56), ctx: ctx)
        let rightPaw = glitchVideoPoint(CGPoint(x: glitchHome + 31 * p, y: frameTop + 18 * p), ctx: ctx)
        let leftPaw = glitchVideoPoint(CGPoint(x: glitchHome + 1 * p, y: frameTop + 18 * p), ctx: ctx)
        let landed = glitchVideoPoint(glitchLanded, ctx: ctx)
        let symbol = glitchVideoPoint(glitchSymbol, ctx: ctx)

        glitchInVideoPixels(ctx) {
            // Green characters flicker on the black cat while it is stuck.
            if s >= cue.crouch && s < cue.swat {
                let tick = Int(s * 10)
                for i in 0..<3 {
                    let n = tick * 13 + i
                    let x = blackBody.x + (hash(n) - 0.5) * 70 * scale
                    let y = blackBody.y + (hash(n + 5) - 0.5) * 60 * scale
                    let glyph = glitchRainGlyphs[Int(hash(n + 9) * Double(glitchRainGlyphs.count))]
                    glitchDrawGlyph(glyph, x: x, y: y, px: 5, colour: glitchGreen(1), ctx: ctx)
                }
            }
            // The swat shatters it into characters, flung away from his paw.
            drawGlitchBurst(
                origin: blackBody, age: s - cue.swat, seed: 5, count: 34, life: 1.2, push: 450,
                spread: CGSize(width: 90 * scale, height: 80 * scale), ctx: ctx)

            // The characters he swats like flies: each falls to his paw and bursts on the hit.
            for (at, paw, seed) in [(cue.flies[0], rightPaw, 8), (cue.flies[1], leftPaw, 9)] {
                if s >= at - 1 && s < at {
                    glitchDrawGlyph(
                        glitchRainGlyphs[seed * 3], x: paw.x - 15, y: paw.y - 21 - (at - s) * 260, px: glitchPx,
                        colour: glitchGreen(1.5), ctx: ctx)
                }
                drawGlitchBurst(
                    origin: paw, age: s - at, seed: seed, count: 9, life: 0.6, push: paw.x > leftPaw.x ? 250 : -250,
                    ctx: ctx)
            }

            // A character drops beside him, sits glowing, and goes flying when he swats it.
            if s >= cue.lands - 0.4 && s < cue.flick + 0.8 {
                let glyph = glitchRainGlyphs[17]
                let px = 7.0
                let rest = CGPoint(x: landed.x - 2.5 * px, y: landed.y - 7 * px)
                ctx.saveGState()
                if s < cue.lands {
                    ctx.translateBy(x: 0, y: -(1 - easeIn(clamp01((s - cue.lands + 0.4) / 0.4))) * 700)
                } else if s >= cue.flick {
                    let age = s - cue.flick
                    ctx.translateBy(x: 1100 * age, y: -380 * age + 1100 * age * age)
                    ctx.translateBy(x: rest.x + 2.5 * px, y: rest.y + 3.5 * px)
                    ctx.rotate(by: 9 * age)
                    ctx.translateBy(x: -rest.x - 2.5 * px, y: -rest.y - 3.5 * px)
                }
                let pulse = s >= cue.lands && s < cue.flick ? 1.2 + 0.3 * sin(s * 20) : 1.5
                glitchDrawGlyph(glyph, x: rest.x, y: rest.y, px: px, colour: glitchGreen(pulse), ctx: ctx)
                ctx.restoreGState()
            }

            // The glowing symbol: the kanji for cat, hanging where his reach will meet it.
            if s >= cue.symbol && s < cue.snap {
                let grow = easeOutBack(clamp01((s - cue.symbol) / 0.3))
                let px = 12 * grow * (1 + 0.04 * sin(2 * .pi * 2 * s))
                let size = CGSize(width: 13 * px, height: 11 * px)
                let halo = CGGradient(
                    colorsSpace: filmSpace,
                    colors: [
                        CGColor(srgbRed: 0.2, green: 1, blue: 0.4, alpha: 0.35),
                        CGColor(srgbRed: 0.2, green: 1, blue: 0.4, alpha: 0),
                    ] as CFArray, locations: [0, 1])!
                ctx.drawRadialGradient(
                    halo, startCenter: symbol, startRadius: 0, endCenter: symbol, endRadius: 2 * size.width,
                    options: [])
                let origin = CGPoint(x: symbol.x - size.width / 2 + 0.3 * size.width, y: symbol.y - size.height / 2)
                ctx.setFillColor(glitchGreen(1.5))
                for (row, line) in glitchKanji.enumerated() {
                    for (column, pixel) in line.enumerated() where pixel == "#" {
                        ctx.fill(
                            CGRect(
                                x: origin.x + Double(column) * px, y: origin.y + Double(row) * px, width: px,
                                height: px))
                    }
                }
            }
        }
    }
}

// MARK: - Ginger turning to code

/// Ginger, drawn with code creeping up from his paws: green over the bottom of the sprite, with bright pixels
/// flickering in it. In the leap, faded copies trail behind him.
struct GlitchCoded: Layer {
    /// Story time.
    let time: Double
    var depth: Depth { .cats }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let code = easeOut(clamp01((time - GlitchCue.paws) / 1.0))
        if time >= GlitchCue.leap && time < GlitchCue.landed + 0.1 {
            for k in (1...3).reversed() {
                let past = time - Double(k) * 0.09
                guard past >= GlitchCue.leap else { continue }
                ctx.saveGState()
                ctx.setAlpha(0.42 - 0.12 * Double(k))
                drawGlitchCoded(x: glitchGingerX(past), pose: glitchGinger(past), code: code, t: past, ctx: ctx)
                ctx.restoreGState()
            }
        }
        drawGlitchCoded(x: glitchGingerX(time), pose: glitchGinger(time), code: code, t: time, ctx: ctx)
    }
}

func drawGlitchCoded(x: Double, pose: Pose, code: Double, t: Double, ctx: CGContext) {
    let p = spritePixel
    let top = ground - 32 * p - pose.lift * p
    let from = 32 - 15 * code
    ctx.saveGState()
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    drawCat(coat: .ginger, catX: x, pose: pose, t: t, ctx: ctx)
    ctx.setBlendMode(.sourceAtop)
    ctx.setFillColor(CGColor(srgbRed: 0.02, green: 0.28, blue: 0.1, alpha: 1))
    ctx.fill(CGRect(x: x, y: top + from * p, width: 32 * p, height: (32 - from + 1) * p))
    ctx.setFillColor(CGColor(srgbRed: 0.75, green: 1, blue: 0.8, alpha: 1))
    let tick = Int(t * 12)
    for row in Int(from.rounded(.up))..<32 {
        for column in 0..<32 where hash(row * 37 + column * 101 + tick * 7) < 0.34 {
            ctx.fill(CGRect(x: x + Double(column) * p, y: top + Double(row) * p, width: p, height: p))
        }
    }
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

// MARK: - Glitches over the frame

/// The rewind: a tracking band rolling up, streaks of noise, and a REW mark.
struct GlitchRewind: Layer {
    let time: Double
    var depth: Depth { .screen }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let frame = Int((time * fps).rounded())
        let roll = ((time - GlitchCue.flash) * 4).truncatingRemainder(dividingBy: 1)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.14))
        ctx.fill(CGRect(x: 0, y: height - roll * (height + 200), width: width, height: 150))
        for i in 0..<18 {
            let y = hash(frame * 31 + i) * height
            let x = hash(frame * 47 + i) * width * 0.6
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.25 + 0.45 * hash(frame * 59 + i)))
            ctx.fill(CGRect(x: x, y: y, width: width * (0.2 + 0.5 * hash(frame * 71 + i)), height: 2 + 5 * hash(i)))
        }
        // Two left-pointing triangles and REW, top left inside the safe area.
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.9))
        for k in 0..<2 {
            let left = 150 + Double(k) * 36
            let arrow = CGMutablePath()
            arrow.move(to: CGPoint(x: left, y: 300))
            arrow.addLine(to: CGPoint(x: left + 36, y: 278))
            arrow.addLine(to: CGPoint(x: left + 36, y: 322))
            arrow.closeSubpath()
            ctx.addPath(arrow)
            ctx.fillPath()
        }
        drawPixelText("REW", at: CGPoint(x: 240, y: 272), px: 8, colour: CGColor(gray: 1, alpha: 0.9), ctx: ctx)
    }
}

/// A tear across the frame for a couple of frames: bars of green and magenta knocked sideways.
struct GlitchTear: Layer {
    let time: Double
    var depth: Depth { .screen }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let frame = Int((time * fps).rounded())
        for i in 0..<7 {
            let y = hash(frame * 13 + i) * height
            let green = i % 2 == 0
            ctx.setFillColor(
                CGColor(srgbRed: green ? 0.2 : 1, green: green ? 1 : 0.2, blue: green ? 0.4 : 0.9, alpha: 0.35))
            ctx.fill(CGRect(x: (hash(frame * 17 + i) - 0.5) * 200, y: y, width: width, height: 6 + 30 * hash(i * 3)))
        }
    }
}

// MARK: - Shots

/// The story, at `s` seconds into it.
func glitchStory(_ s: Double) -> Shot {
    let cue = GlitchCue.self
    var shot = Shot()
    shot.catX = glitchGingerX(s)
    shot.pose = glitchGinger(s)
    shot.camera = glitchCamera(s)
    shot.camera.zoom *= 1 + punch(s, cue.swat, 0.06) + punch(s, cue.flies[0], 0.04) + punch(s, cue.snap, 0.06)
    shot.shake =
        shake(s, cue.walks[1], 6) + shake(s, cue.swat, 14) + shake(s, cue.landed, 8) + shake(s, cue.snap, 16)
    shot.flash = s >= cue.snap ? 0.9 * exp(-(s - cue.snap) * 7) : 0

    shot.add(GlitchRain(time: s))
    if let black = glitchBlackCat(s) { shot.add(RowCat(coat: .black, x: black.x, pose: black.pose)) }
    if s >= cue.paws && s < cue.snap {
        shot.catHidden = true
        shot.add(GlitchCoded(time: s))
    }
    shot.add(GlitchFront(time: s))
    for at in [cue.walks[1], cue.swat] where s >= at && s < at + 0.1 { shot.add(GlitchTear(time: s)) }

    // A touch brighter when the desktop snaps back, settling over a second.
    var grade = Grade.day
    if s >= cue.snap { grade.exposure = 0.2 * exp(-(s - cue.snap) * 2.5) }
    let inCode = s >= cue.swat && s < cue.snap
    shot.look = Look(grade: grade, reflection: false, bloom: inCode ? 0.6 : 0.2, grain: 0.03)
    return shot
}

func glitchScene(_ t: Double) -> Shot {
    let cue = GlitchCue.self
    if t < cue.flash { return glitchStory(cue.flashFrom + t) }
    if t < cue.story {
        // The rewind: the story runs backwards, faster and faster, from the end of the flash-forward to the swat.
        let u = easeIn((t - cue.flash) / (cue.story - cue.flash))
        var shot = glitchStory(lerp(cue.flashFrom + cue.flash, cue.rewindTo, u))
        shot.add(GlitchRewind(time: t))
        return shot
    }
    return glitchStory(t)
}

// MARK: - Captions

let glitchCaptionLines: [(Double, String)] = [
    (0, ""),
    (GlitchCue.story, "don't touch\nthat, *Benjie*"),
    (4.5, "Benjie."),
    (6.5, "oh dear"),
    (8.5, ""),
    (GlitchCue.atCamera, "I think he's\n*onto* me"),
    // Nothing, so the last line squashes out before the cut back into the code.
    (GlitchCue.end - 0.25, ""),
]

/// The glitch, the swat and the snap knock the captions about.
let glitchHits: [(at: Double, big: Bool)] = [
    (at: GlitchCue.walks[1], big: false), (at: GlitchCue.swat, big: true), (at: GlitchCue.flick, big: false),
    (at: GlitchCue.snap, big: true),
]

let glitchPixelCaptions = PixelCaptions(glitchCaptionLines, hits: glitchHits, style: .box)

#endif

// MARK: - Sound

#if SOUND

/// Where the music plays from at `t`, and whether it is crunched, or nil where it is silent: crunched in the code,
/// rewound, stopped like tape on the swat, slowed in the leap, and silent in the hush.
func glitchMusicRead(_ t: Double) -> (at: Double, crunched: Bool)? {
    let cue = GlitchCue.self
    switch t {
    case ..<cue.flash: return (t, true)
    case ..<cue.story: return (cue.flash - (t - cue.flash) * 3, true)
    case ..<cue.swat: return (t, false)
    case ..<cue.tapeStop:
        let u = t - cue.swat
        return (cue.swat + u - u * u, true)
    case ..<cue.crunch: return nil
    case ..<cue.leap: return (t, true)
    case ..<cue.landed:
        let u = t - cue.leap
        return (cue.leap + u - 0.25 * u * u, true)
    case ..<cue.snap: return nil
    default: return (t, false)
    }
}

/// The theme, cut about by the story. Crunched means fewer samples and fewer levels, through a low-pass.
func glitchMusic(_ parts: Set<Part>) -> Track {
    let source = music(parts)
    let out = Track(seconds: duration)
    let cuts = [GlitchCue.flash, GlitchCue.story, GlitchCue.swat, GlitchCue.tapeStop, GlitchCue.crunch, 13, 14]
    var filter = LowPass()
    var held = 0.0
    for i in 0..<out.samples.count {
        let t = Double(i) / sampleRate
        guard let read = glitchMusicRead(t) else { continue }
        let position = read.at * sampleRate
        let j = Int(position.rounded(.down))
        guard j >= 0 && j + 1 < source.samples.count else { continue }
        let f = position - Double(j)
        var x = Double(source.samples[j]) * (1 - f) + Double(source.samples[j + 1]) * f
        if read.crunched {
            if i % 5 == 0 { held = x }
            x = filter((held * 20).rounded() / 20, cutoff: 2800) * 1.2
        } else {
            filter.y = x
        }
        // A few milliseconds' fade either side of each cut, so the jumps do not click.
        let edge = cuts.map { clamp01(abs(t - $0) / 0.004) }.min() ?? 1
        out.samples[i] = Float(x * edge)
    }
    return out
}

extension Effects {
    /// The swats and scattering code, the rewind, the black cat's footsteps and stutter, the shatter, the hum of the
    /// code, the pour and the leap, the held tone of the hush, and the snap back.
    func glitch() {
        let cue = GlitchCue.self
        glitchHum(0, until: cue.flash)
        for at in [0.0, 0.5] {
            swipe(at, gain: 0.8)
            glitchScatter(at)
        }
        glitchRewind(cue.flash, length: cue.story - cue.flash)

        // The same footsteps both times, with a skip between.
        for walk in cue.walks {
            for i in 0..<6 { tick(walk + Double(i) * 0.15, gain: 0.14) }
        }
        glitchSkip(cue.walks[1])
        glitchStutter(cue.stuck, until: cue.swat)
        for i in 0..<8 { tick(cue.crouch + Double(i) * 0.12, gain: 0.1) }
        swipe(cue.swat)
        glitchShatter(cue.swat)

        glitchHum(cue.swat, until: cue.symbol)
        var noise = Noise(state: seed &+ 401)
        for _ in 0..<26 {
            let at = cue.tapeStop + (noise.next() + 1) / 2 * (cue.filled - cue.tapeStop)
            blip(at, 82 + Int((noise.next() + 1) * 7), gain: 0.03)
        }
        for at in cue.flies {
            swipe(at, gain: 0.8)
            glitchScatter(at)
        }
        glitchTink(cue.lands)
        swipe(cue.flick, gain: 0.7)
        glitchTink(cue.flick + 0.02)
        glitchRise(cue.paws, length: 1.0)
        glitchRumble(cue.pour, length: 1.5)
        tick(cue.leap, gain: 0.3)
        glitchThud(cue.landed)
        glitchHush(cue.symbol, until: cue.snap)
        glitchSnap(cue.snap)
    }

    /// The code's hum: a low drone with a slow wobble.
    func glitchHum(_ from: Double, until: Double) {
        let length = until - from
        track.add(at: from, length: length, gain: 0.05) { u in
            let drone = 0.6 * sin(2 * .pi * 110 * u) + 0.3 * sin(2 * .pi * 220.7 * u) + 0.15 * triangle(u * 440)
            return drone * (0.75 + 0.25 * sin(2 * .pi * 5 * u)) * min(1, u / 0.05, (length - u) / 0.05)
        }
    }

    /// Characters scattering: a quick run of falling blips.
    func glitchScatter(_ at: Double) {
        for i in 0..<6 { blip(at + Double(i) * 0.03, 96 - i * 2, gain: 0.05) }
    }

    /// Tape rewinding: a squeal that climbs and warbles over hiss.
    func glitchRewind(_ at: Double, length: Double) {
        var phase = 0.0
        var noise = Noise(state: seed &+ 409)
        var filter = LowPass()
        track.add(at: at, length: length, gain: 0.22) { u in
            let v = u / length
            phase += (700 + 2600 * v * v + 250 * sin(2 * .pi * 23 * u)) / sampleRate
            let hiss = filter(noise.next(), cutoff: 5000)
            return (0.35 * square(phase, duty: 0.3) + 0.6 * hiss) * min(1, u / 0.02, (length - u) / 0.02)
        }
    }

    /// The black cat blinking out: the same short buzz 3 times, like a skipping record.
    func glitchSkip(_ at: Double) {
        for k in 0..<3 {
            track.add(at: at + Double(k) * 0.035, length: 0.03, gain: 0.14) { u in square(u * 660) * exp(-u * 40) }
        }
    }

    /// The stuck black cat: a step repeating on every flicker, over a gated buzz.
    func glitchStutter(_ from: Double, until: Double) {
        var at = from
        while at < until {
            tick(at, gain: 0.1)
            at += 0.07
        }
        let length = until - from
        track.add(at: from, length: length, gain: 0.035) { u in
            square(u * 70) * (square(u / 0.14) > 0 ? 1 : 0.3) * min(1, u / 0.02, (length - u) / 0.02)
        }
    }

    /// The black cat breaking into code: a falling run of blips and a burst of noise.
    func glitchShatter(_ at: Double) {
        for i in 0..<14 { blip(at + Double(i) * 0.025, 100 - i * 3, gain: 0.06) }
        var noise = Noise(state: seed &+ 419)
        var filter = LowPass()
        track.add(at: at, length: 0.3, gain: 0.4) { u in
            filter(noise.next(), cutoff: 7000 * exp(-u * 8) + 400) * exp(-u * 10)
        }
    }

    /// A character landing or flying: a small glassy ring.
    func glitchTink(_ at: Double) {
        track.add(at: at, length: 0.25, gain: 0.16) { u in
            sin(2 * .pi * 2093 * u) * exp(-u * 18) + 0.4 * sin(2 * .pi * 3136 * u) * exp(-u * 25)
        }
    }

    /// His paws turning to code: the hum rising.
    func glitchRise(_ at: Double, length: Double) {
        var noise = Noise(state: seed &+ 421)
        var filter = LowPass()
        let tone = glide(from: 110, to: 260, over: length)
        track.add(at: at, length: length, gain: 0.16) { u in
            let v = u / length
            return (0.7 * tone(u) + 0.5 * filter(noise.next(), cutoff: 300 + 2500 * v)) * v
                * min(1, (length - u) / 0.03)
        }
    }

    /// The column of code coming down: a low rumble with a gritty edge, swelling. No whoosh.
    func glitchRumble(_ at: Double, length: Double) {
        var noise = Noise(state: seed &+ 431)
        var filter = LowPass()
        track.add(at: at, length: length, gain: 0.5) { u in
            let v = u / length
            let rumble = filter(noise.next(), cutoff: 150 + 350 * v) * 2 + 0.12 * square(u * 90)
            return rumble * sin(.pi * v)
        }
    }

    /// Landing from the leap.
    func glitchThud(_ at: Double) {
        track.add(at: at, length: 0.3, gain: 0.7, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        tick(at, gain: 0.3)
    }

    /// The hush: one held tone under the glowing symbol, with a shimmer on top.
    func glitchHush(_ from: Double, until: Double) {
        let length = until - from
        track.add(at: from, length: length, gain: 0.16) { u in
            let tone = sin(2 * .pi * midi(53) * u) + 0.6 * sin(2 * .pi * midi(60) * u)
            let shimmer = 0.2 * triangle(u * midi(77)) * (0.5 + 0.5 * sin(2 * .pi * 4 * u))
            return (tone + shimmer) * min(1, u / 0.15, (length - u) / 0.02)
        }
    }

    /// The desktop snapping back: a sharp click, a bright burst and a pop.
    func glitchSnap(_ at: Double) {
        click(at)
        var noise = Noise(state: seed &+ 433)
        track.add(at: at, length: 0.08, gain: 0.5) { u in noise.next() * exp(-u * 40) }
        track.add(at: at, length: 0.12, gain: 0.3, glide(from: 2200, to: 300, over: 0.1) >>> { $0 * exp(-$1 * 20) })
        pop(at + 0.02, 1.4)
    }
}
#endif
