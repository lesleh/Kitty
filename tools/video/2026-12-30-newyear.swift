// New Year: Benjie is done with 2026. He shoves the 6 off the year, sits where it was, and waits for midnight. Nothing
// happens until Hazel pushes in the 7, and then the firework is his own face. 4 seconds later he starts on the 7.

import Foundation

struct NewYearVideo: Video {
    let name = "newyear"
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { newYearLines }
    func scene(_ t: Double) -> Shot { newYearScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.newYear() }
    func musicParts(_ parts: Set<Part>) -> Track { newYearMusic(parts) }
    #endif
}

enum NewYearCue {
    /// When his paw hits the 6. The first is on frame 0, and the last one does it.
    static let shoves = [0.0, 0.5, 1.0]
    /// The 6 hits the Dock and breaks up.
    static let crash = 2.0
    static let stare = 3.0
    static let gap = 4.0
    /// He hops down, turns round on the spot, and sits.
    static let hop = 4.75
    static let lands = 5.15
    static let turns = [5.5, 6.0, 6.5, 7.0]
    static let sits = 7.5
    static let fixed = 8.0
    static let count = [10.0, 11.0, 12.0]
    /// Midnight, and nothing.
    static let nothing = Music.breakdown
    /// The 7 scrapes along the Dock in 3 goes, stops, then slams home.
    static let scrapes = [13.4, 13.55, 13.7]
    static let slam = 13.86
    static let drop = Music.drop
    /// He comes back down on top of the year.
    static let perched = 14.6
    /// The face scatters, and the words land.
    static let scatter = 16.0
    static let small = [16.5, 17.0, 17.5]
    static let asleep = 15.5
    static let stops = 18.0
    static let glance = 18.5
    static let hunts = 19.0
    static let raises = 19.3
    /// The last firework, whose flash hides the 7 turning back into a 6.
    static let last = 19.6
}

#if PICTURE
import CoreGraphics

let newYearLines: PixelCaptions = {
    typealias Cue = NewYearCue
    return PixelCaptions(
        [
            (0, "my cat is\n*done*\nwith 2026"), (Cue.stare, ""), (Cue.gap, "so now it's\n*202*"), (7.0, ""),
            (Cue.fixed, "*fixed*\nit"), (Cue.count[0], ""), (Cue.scatter, "happy\n*new year*"),
            (Cue.stops, "it's been\n*4 seconds*"),
        ],
        hits: [(Cue.shoves[1], false), (Cue.shoves[2], false), (Cue.crash, true)],
        impacts: [Cue.fixed, Cue.scatter], places: [0: (top: 245, shift: 0)], slam: 1.2)
}()

// MARK: The numbers

/// One of the year's numbers, as solid pixel blocks with a lit top and a shaded side, measured in points from its
/// bottom left corner.
struct YearNumber {
    static let cell = CGSize(width: 12, height: 24)
    static let size = CGSize(width: 72, height: 168)
    static let gap = 12.0
    static let left = 26.0
    static func x(_ slot: Int) -> Double { left + Double(slot) * (size.width + gap) }

    let ink = CGMutablePath()
    let side = CGMutablePath()
    let face = CGMutablePath()
    let lit = CGMutablePath()
    /// The top left of each of its blocks.
    var blocks: [CGPoint] = []

    init(_ ch: Character) {
        struct Cell: Hashable {
            let x: Int, y: Int
        }
        var on = Set<Cell>()
        for (row, line) in titleGlyphs[ch]!.enumerated() {
            for (column, pixel) in line.enumerated() where pixel == "#" {
                blocks.append(
                    CGPoint(x: Double(column) * Self.cell.width, y: Double(row) * Self.cell.height - Self.size.height))
                for i in 0..<3 { for j in 0..<6 { on.insert(Cell(x: column * 3 + i, y: row * 6 + j)) } }
            }
        }
        func add(_ cells: Set<Cell>, to path: CGMutablePath) {
            for c in cells {
                path.addRect(
                    CGRect(x: Double(c.x) * 4, y: Double(c.y) * 4 - Self.size.height, width: 4.05, height: 4.05))
            }
        }
        let shade = Set(on.flatMap { c in [1, 2].map { Cell(x: c.x + $0, y: c.y + $0) } })
        add(
            Set(
                on.union(shade).flatMap { c in
                    (-1...1).flatMap { a in (-1...1).map { Cell(x: c.x + a, y: c.y + $0) } }
                }), to: ink)
        add(shade, to: side)
        add(on, to: face)
        add(on.filter { !on.contains(Cell(x: $0.x, y: $0.y - 1)) || !on.contains(Cell(x: $0.x, y: $0.y - 2)) }, to: lit)
    }

    static let all: [Character: YearNumber] = Dictionary(uniqueKeysWithValues: "0123467".map { ($0, YearNumber($0)) })

    /// Draws the number with its bottom left at `at`, leaning `turn` radians about its bottom right corner.
    static func draw(_ ch: Character, at: CGPoint, turn: Double = 0, gold: Bool = false, ctx: CGContext) {
        let n = all[ch]!
        ctx.saveGState()
        ctx.translateBy(x: at.x + size.width, y: at.y)
        ctx.rotate(by: turn)
        ctx.translateBy(x: -size.width, y: 0)
        ctx.setShouldAntialias(turn != 0)
        for (path, colour) in [
            (n.ink, 0x2C1834), (n.side, gold ? 0xBE6828 : 0x8A76B0), (n.face, gold ? 0xFFCE54 : 0xF5EEE4),
            (n.lit, gold ? 0xFFF0AA : 0xFFFFFF),
        ] {
            ctx.setFillColor(hexColour(colour))
            ctx.addPath(path)
            ctx.fillPath()
        }
        ctx.restoreGState()
    }
}

let newYearTop = ground - YearNumber.size.height
let newYearLast = YearNumber.x(3)

/// How far the 6 leans: a notch for each shove, rocking, then all the way over.
func newYearLean(_ t: Double) -> Double {
    typealias Cue = NewYearCue
    if t >= Cue.shoves[2] {
        let u = (t - Cue.shoves[2]) / (Cue.crash - Cue.shoves[2])
        return 0.16 + 0.06 * easeOut(clamp01(u / 0.2)) + 1.25 * pow(u, 3.2)
    }
    if t >= Cue.shoves[1] {
        return 0.11 + 0.05 * easeOut(clamp01((t - Cue.shoves[1]) / 0.1))
            + wobble(t - Cue.shoves[1], size: 0.05, decay: 7, speed: 22)
    }
    return 0.05 + 0.06 * easeOut(clamp01(t / 0.1)) + wobble(t, size: 0.05, decay: 7, speed: 22)
}

/// The blocks of the broken 6, flying up off the Dock and down past it.
func drawNewYearRubble(_ age: Double, ctx: CGContext) {
    guard age >= 0, age < 1.6 else { return }
    let lean = newYearLean(NewYearCue.crash)
    for (i, block) in YearNumber.all["6"]!.blocks.enumerated() {
        let dx = block.x + 6 - YearNumber.size.width
        let dy = block.y + 12
        let start = CGPoint(
            x: newYearLast + YearNumber.size.width + dx * cos(lean) - dy * sin(lean),
            y: ground + dx * sin(lean) + dy * cos(lean))
        let vx = -330 * hash(i * 7 + 1) + 30
        let vy = -230 - 420 * hash(i * 5 + 2)
        let x = start.x + vx * age
        let y = min(start.y, ground - 14) + vy * age + 750 * age * age
        ctx.saveGState()
        ctx.translateBy(x: x, y: y)
        ctx.rotate(by: lean + (hash(i + 40) - 0.5) * 16 * age)
        ctx.scaleBy(x: 1.5, y: 1.5)
        for (inset, colour) in [(-4.0, 0x2C1834), (0, 0x8A76B0)] {
            ctx.setFillColor(hexColour(colour))
            ctx.fill(CGRect(x: -6 + inset, y: -12 + inset, width: 12 - 2 * inset, height: 24 - 2 * inset))
        }
        ctx.setFillColor(hexColour(0xF5EEE4))
        ctx.fill(CGRect(x: -6, y: -12, width: 9, height: 20))
        ctx.restoreGState()
    }
}

/// Where the 7's left edge is: in from the right in 3 scrapes, then one shove home.
func newYearSeven(_ t: Double) -> Double {
    typealias Cue = NewYearCue
    if t < Cue.slam {
        var x = 478.0
        for at in Cue.scrapes { x -= 31 * easeOut(clamp01((t - at) / 0.11)) }
        return x
    }
    return lerp(385, newYearLast, easeIn(clamp01((t - Cue.slam) / (Cue.drop - Cue.slam))))
}

// MARK: The sky

/// How dark the desktop is: night, and darker with each number of the countdown.
func newYearDark(_ t: Double) -> Double {
    typealias Cue = NewYearCue
    let night = 0.80
    if t >= Cue.last { return night }
    if t >= Cue.drop { return night - 0.15 * exp(-(t - Cue.drop) * 0.9) }
    return night + 0.06 * Double(Cue.count.filter { t >= $0 }.count)
}

/// One of Benjie's heads as sparks, a pixel to each, with its place from the middle of the face.
let newYearHeads: [[(x: Double, y: Double, colour: CGColor, dark: Bool)]] = ["newyear-laugh", "newyear-grin"].map {
    name in
    opaquePixels(name).map { p in
        let c = p.colour.components!
        let ink = c[0] < 0.3
        let eye = ink && (11...13).contains(p.y) && (4...19).contains(p.x)
        let mouth = c[0] >= 0.3 && c[0] < 0.5
        let colour = eye ? hexColour(0x461228) : ink ? hexColour(0xFF5C28) : mouth ? hexColour(0xFF466A) : p.colour
        return (Double(p.x) - 11.5, Double(p.y) - 9.5, colour, eye)
    }
}

/// The big one, in video pixels: a rush of sparks that opens out into Benjie's face, laughs, then scatters.
func drawNewYearFace(_ t: Double, ctx: CGContext) {
    typealias Cue = NewYearCue
    let age = t - Cue.drop
    guard age >= 0, t < Cue.scatter + 1 else { return }
    let centre = CGPoint(x: 510, y: 392)
    let gone = max(0, t - Cue.scatter)
    let fade = clamp01(1 - gone / 0.9)
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [hexColour(0xFF8A3C, alpha: 0.6 * fade), hexColour(0xFF8A3C, alpha: 0)] as CFArray, locations: [0, 1])!
    ctx.saveGState()
    ctx.setBlendMode(.screen)
    ctx.drawRadialGradient(
        glow, startCenter: centre, startRadius: 0, endCenter: centre, endRadius: 1000 * easeOut(clamp01(age / 0.3)),
        options: [])
    ctx.restoreGState()

    // The rays that fly on past it.
    for i in 0..<80 {
        let angle = 2 * .pi * Double(i) / 80 + 0.02
        for k in 0..<7 {
            let far =
                (430 + 330 * easeOut(clamp01(age / 0.9))) * easeOut(clamp01(age / 0.35)) + Double(k) * 26 + 160 * gone
            let on = clamp01(1.4 - age * 0.55 - Double(k) * 0.08) * (hash(i * 9 + k + Int(t * 12)) > 0.35 ? 1 : 0.35)
            guard on > 0 else { continue }
            ctx.setFillColor(hexColour(k > 3 ? 0xFFF0C0 : 0xFFB450, alpha: on * fade))
            ctx.fill(CGRect(x: centre.x + cos(angle) * far, y: centre.y + sin(angle) * far * 0.86, width: 9, height: 9))
        }
    }

    let laugh = t < Cue.scatter && Int(age / 0.25) % 2 == 1 && age > 0.5
    let size = 33.0
    // It bursts past its size and settles, then jigs with each laugh.
    let open = age < 0.3 ? 1.06 * easeOut(age / 0.3) : lerp(1.06, 1, easeOut(clamp01((age - 0.3) / 0.2)))
    let jig = laugh ? -10.0 : 0
    for (i, spark) in newYearHeads[laugh ? 1 : 0].enumerated() {
        let fly = 1 + gone * (1.2 + 2.2 * hash(i))
        let x = centre.x + spark.x * size * open * fly
        let y = centre.y + spark.y * size * open * fly + jig + 520 * gone * gone * (0.6 + hash(i + 500))
        let on = fade * (gone > 0 && hash(i + Int(t * 20)) < 0.3 ? 0.4 : 1)
        let square = CGRect(x: x - 18, y: y - 18, width: 36, height: 36)
        if spark.dark {
            ctx.setFillColor(spark.colour.copy(alpha: on)!)
            ctx.fill(square)
            continue
        }
        ctx.setFillColor(spark.colour.copy(alpha: 0.3 * on)!)
        ctx.fill(square)
        ctx.setFillColor(spark.colour.copy(alpha: on)!)
        ctx.fill(CGRect(x: x - 9, y: y - 16, width: 18, height: 32))
        ctx.fill(CGRect(x: x - 16, y: y - 9, width: 32, height: 18))
        // White hot as it opens, and it twinkles after.
        let heat = max(clamp01(1 - age / 0.45), hash(i * 3 + Int(t * 10)) > 0.9 ? 0.7 : 0.22)
        ctx.setFillColor(CGColor(gray: 1, alpha: heat * on))
        ctx.fill(CGRect(x: x - 9, y: y - 9, width: 18, height: 18))
    }
}

/// An ordinary firework, in video pixels.
func drawNewYearBurst(at centre: CGPoint, radius: Double, colour: Int, age: Double, ctx: CGContext) {
    guard age >= 0, age < 1.1 else { return }
    for i in 0..<28 {
        let angle = 2 * .pi * Double(i) / 28
        for k in 0..<5 {
            let far = radius * easeOut(clamp01(age / 0.6)) * (1 - Double(k) * 0.13)
            let x = centre.x + cos(angle) * far
            let y = centre.y + sin(angle) * far + 90 * age * age
            ctx.setFillColor(
                hexColour(k == 0 ? 0xFFFFFF : colour, alpha: clamp01(1.5 - age * 1.5) * (1 - Double(k) * 0.17)))
            ctx.fill(CGRect(x: (x / 9).rounded() * 9, y: (y / 9).rounded() * 9, width: 9, height: 9))
        }
    }
}

/// The countdown, in video pixels: each number slams in bigger than the last.
func drawNewYearCount(_ t: Double, ctx: CGContext) {
    typealias Cue = NewYearCue
    guard t >= Cue.count[0], t < Cue.nothing, let i = Cue.count.lastIndex(where: { t >= $0 }) else { return }
    let age = t - Cue.count[i]
    let block = [58.0, 74, 92][i] * (age < 0.05 ? 1.35 : lerp(1.35, 1, easeOutBack(clamp01((age - 0.05) / 0.2))))
    let bands = PixelCaptions.titleBands(accent)
    let glyph = titleGlyphs[Character(String(3 - i))]!
    var cells: [(Double, Double, Int)] = []
    for (r, line) in glyph.enumerated() {
        for (c, pixel) in line.enumerated() where pixel == "#" { cells.append((Double(c) - 3, Double(r) - 3.5, r)) }
    }
    for (grow, shift) in [(0.35, 0.3), (0.35, 0), (0, 0)] {
        for (x, y, band) in cells {
            ctx.setFillColor(shift > 0 ? PixelCaptions.titleShadow : grow > 0 ? pixelPlum : bands[band])
            ctx.fill(
                CGRect(
                    x: 510 + (x - grow + shift) * block, y: 440 + (y - grow + shift) * block,
                    width: (1 + 2 * grow) * block + 0.5,
                    height: (1 + 2 * grow) * block + 0.5))
        }
    }
}

// MARK: The cats

/// Draws a cat standing `up` points above the Dock, with its shadow under its feet.
func drawNewYearCat(_ coat: Coat, x: Double, up: Double = 0, pose: Pose, t: Double, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: 0, y: -up)
    drawCat(coat: coat, catX: x, pose: pose, t: t, ctx: ctx)
    ctx.restoreGState()
}

/// Where he stands to reach the last number from on top of the one before it.
let newYearPerch = 156.0
/// Where he sits in the gap.
let newYearSeat = 256.0

func newYearBenjie(_ t: Double) -> (x: Double, up: Double, pose: Pose) {
    typealias Cue = NewYearCue
    let top = YearNumber.size.height
    let swishing = swish[Int(t / 0.5) % 4]
    switch t {
    case ..<Cue.crash:
        // A swat at each shove, then he watches it go.
        for at in Cue.shoves.reversed() where t >= at {
            let since = t - at
            let next = at == Cue.shoves.last ? 9.0 : 0.5 - since
            let frame = next < 0.21 ? (next > 0.13 ? 0 : 1) : since < 0.08 ? 2 : since < 0.29 ? 3 : 4
            if at == Cue.shoves.last && since > 0.45 { break }
            return (newYearPerch, top, Pose(animation: "swat-right", frame: frame))
        }
        return (newYearPerch, top, Pose(eyes: .gaze(1, t < 1.7 ? 0 : 1)))
    case ..<Cue.gap:
        return (newYearPerch, top, Pose(eyes: t < Cue.stare ? .gaze(1, 1) : .gaze(0, 0)))
    case ..<Cue.hop:
        if t >= 4.4 { return (newYearPerch, top, Pose(animation: "crouch", frame: Int(t / 0.09) % 2)) }
        return (newYearPerch, top, Pose(eyes: .gaze(1, 1)))
    case ..<Cue.lands:
        // Drawn as a fall, which has no ground shadow to hang in the air under him.
        let u = (t - Cue.hop) / (Cue.lands - Cue.hop)
        let p = thrown(CGPoint(x: newYearPerch, y: -top), CGPoint(x: newYearSeat, y: 0), u, height: 46)
        return (p.x, -p.y, Pose(animation: "fall", sprite: "cat-ginger-leap-0"))
    case ..<Cue.sits:
        let turn = Cue.turns.filter { t >= $0 }.count
        let since = t - (turn == 0 ? Cue.lands : Cue.turns[turn - 1])
        // 3 quick steps each way, then a look at the spot.
        let step = since < 0.36 ? Int(since / 0.09) * 2 % 8 : 0
        return (
            newYearSeat, 0,
            Pose(
                animation: "walk", frame: step, flipped: turn % 2 == 1,
                offsetX: since < 0.36 ? Int(since / 0.18) * (turn % 2 == 1 ? -1 : 1) : 0)
        )
    case ..<Cue.count[0]:
        if t < Cue.fixed { return (newYearSeat, 0, Pose(eyes: .gaze(0, 0))) }
        let proud = t < 9.4
        return (
            newYearSeat, hop(t - Cue.fixed) * spritePixel,
            Pose(frame: swishing, eyes: proud ? .named("happy") : .gaze(0, 0))
        )
    case ..<Cue.nothing:
        let beat = t - t.rounded(.down)
        return (newYearSeat, hop(beat, height: 2) * spritePixel, Pose(eyes: beat < 0.5 ? .gaze(0, -1) : .gaze(0, 0)))
    case ..<Cue.drop:
        // Only his eyes move.
        let blink = t >= 13.2 && t < 13.3
        let squash = t >= 13.94
        return (
            newYearSeat - (squash ? 10 : 0), 0,
            Pose(eyes: blink ? .named("closed") : t >= 13.5 ? .gaze(1, 0) : .gaze(0, 0))
        )
    case ..<Cue.perched:
        let u = (t - Cue.drop) / (Cue.perched - Cue.drop)
        let p = thrown(CGPoint(x: newYearSeat - 10, y: 0), CGPoint(x: newYearPerch, y: -top), u, height: 90)
        return (p.x, -p.y, Pose(animation: "fall", frame: Int(t / 0.1) % 2))
    case ..<Cue.stops:
        let laugh = Int((t - Cue.drop) / 0.25) % 2 == 0
        let bob = hop(t - Cue.perched) + (laugh ? 1 : 0)
        return (newYearPerch, top + bob * spritePixel, Pose(eyes: .named("happy"), mouth: laugh ? "open" : nil))
    case ..<Cue.hunts:
        return (newYearPerch, top, Pose(eyes: t < Cue.glance ? .gaze(0, 0) : .gaze(1, 1)))
    case ..<Cue.raises:
        return (newYearPerch, top, Pose(eyes: .named("hunting")))
    default:
        return (newYearPerch, top, Pose(animation: "swat-right", frame: t < Cue.raises + 0.12 ? 0 : 1))
    }
}

func drawNewYearHazel(_ t: Double, ctx: CGContext) {
    typealias Cue = NewYearCue
    guard t >= Cue.scrapes[0] else { return }
    let behind = 48.0
    let rest = newYearLast + behind
    if t < Cue.drop + 0.1 {
        let pushing = t < Cue.slam ? Cue.scrapes.contains { t >= $0 && t < $0 + 0.11 } : true
        drawNewYearCat(
            .calico, x: newYearSeven(t) + behind,
            pose: Pose(animation: "walk", frame: pushing ? Int(t / 0.06) % 4 : 0, flipped: true), t: t, ctx: ctx)
    } else if t < 14.9 {
        drawNewYearCat(.calico, x: rest, pose: Pose(animation: "walk", frame: 0, flipped: true), t: t, ctx: ctx)
    } else if t < Cue.asleep {
        // One slow blink, and that is that.
        drawNewYearCat(
            .calico, x: rest + 22, pose: Pose(eyes: t > 15.2 ? .named("closed") : .named("fed-up")), t: t, ctx: ctx)
    } else {
        let breath = Int((t - Cue.asleep) / 1) % 2
        drawNewYearCat(
            .calico, x: rest + 26,
            pose: Pose(animation: "sleep", frame: breath, effects: t > 16.5 ? ["sleep"] : [], effectsRise: breath),
            t: t, ctx: ctx)
    }
}

// MARK: The scene

func newYearScene(_ t: Double) -> Shot {
    typealias Cue = NewYearCue
    var shot = Shot()
    shot.catHidden = true
    shot.camera = Camera(x: 236.8, zoom: 1, feet: 1380, below: 190)
    if t >= Cue.stare && t < Cue.gap {
        shot.camera = Camera(
            x: newYearPerch + 64, zoom: 2.6 + 0.12 * (t - Cue.stare), below: 190, middle: newYearTop - 66)
    }
    for at in Cue.shoves { shot.shake += shake(t, at, 9) }
    shot.shake += shake(t, Cue.crash, 46) + shake(t, Cue.crash + 0.12, 22) + shake(t, Cue.drop, 40)
    for (i, at) in Cue.count.enumerated() {
        shot.shake += shake(t, at, [12, 20, 32][i])
        shot.camera.zoom += punch(t, at, 0.03 + 0.03 * Double(i))
    }
    shot.camera.zoom += punch(t, Cue.crash, 0.07) + punch(t, Cue.drop, 0.12)
    shot.flash = flash(t, Cue.drop, 0.8, decay: 18) + pow(clamp01((t - Cue.last) / (duration - Cue.last - 0.03)), 2.5)

    // The Dock's icons jump when something heavy lands, nearest first.
    var lift: [String: Double] = [:]
    let centres = MacDock.layout([:]).centres
    for (name, x) in centres where name != "divider" {
        for (at, from, size) in [(Cue.crash, 420.0, 16.0), (Cue.drop, 300, 9)] {
            lift[name, default: 0] += bounce(t - at - abs(x - from) / 1600, size: size, decay: 6, speed: 13)
        }
    }
    shot.draw(.desktop) { ctx in
        MacDock.drawGround(ctx: ctx)
        ctx.saveGState()
        ctx.setBlendMode(.multiply)
        let dark = newYearDark(t)
        ctx.setFillColor(CGColor(srgbRed: 1 - dark, green: 1 - 0.95 * dark, blue: 1 - 0.68 * dark, alpha: 1))
        ctx.fill(CGRect(x: -50, y: -50, width: 700, height: 1300))
        ctx.restoreGState()
        MacDock.draw(lift: lift, ctx: ctx)
        ctx.setFillColor(CGColor(srgbRed: 0.04, green: 0.04, blue: 0.2, alpha: 0.3))
        ctx.fill(CGRect(x: 0, y: ground, width: 480, height: MacDock.height))
    }
    // The fireworks are in the sky, so they go behind everything on the Dock.
    let camera = shot
    shot.draw(.desktop) { ctx in
        guard t >= Cue.drop else { return }
        let view = cameraView(camera, t: t, screen: screen)
        ctx.saveGState()
        ctx.translateBy(x: view.centre.x, y: view.centre.y)
        ctx.scaleBy(x: 1 / view.scale, y: 1 / view.scale)
        ctx.translateBy(x: -width / 2, y: -height / 2)
        drawNewYearFace(t, ctx: ctx)
        for (i, (x, y, colour)) in [(180.0, 700.0, 0x7FE0FF), (850, 560, 0xFF7FB0), (270, 230, 0xB9F27C)].enumerated() {
            drawNewYearBurst(at: CGPoint(x: x, y: y), radius: 230, colour: colour, age: t - Cue.small[i], ctx: ctx)
        }
        drawNewYearBurst(at: CGPoint(x: 540, y: 620), radius: 620, colour: 0xFFD870, age: t - Cue.last, ctx: ctx)
        ctx.restoreGState()
    }
    shot.draw(.cats) { ctx in
        for (i, ch) in "202".enumerated() {
            let jump = bounce(t - Cue.crash - 0.05 * Double(3 - i), size: 10, decay: 7, speed: 14)
            YearNumber.draw(ch, at: CGPoint(x: YearNumber.x(i), y: ground - jump), ctx: ctx)
        }
        if t < Cue.crash {
            YearNumber.draw("6", at: CGPoint(x: newYearLast, y: ground), turn: newYearLean(t), ctx: ctx)
        }
        drawNewYearHazel(t, ctx: ctx)
        if t >= Cue.scrapes[0] {
            YearNumber.draw("7", at: CGPoint(x: newYearSeven(t), y: ground), gold: true, ctx: ctx)
        }
        let benjie = newYearBenjie(t)
        let ride = t < Cue.hop ? bounce(t - Cue.crash - 0.05, size: 10, decay: 7, speed: 14) : 0
        drawNewYearCat(.ginger, x: benjie.x, up: benjie.up + ride, pose: benjie.pose, t: t, ctx: ctx)
    }
    shot.draw(.front) { drawNewYearRubble(t - Cue.crash, ctx: $0) }
    for (i, x) in [330.0, 370, 410, 450].enumerated() where t >= Cue.crash {
        shot.add(
            Puffs(
                at: CGPoint(x: x, y: ground), age: t - Cue.crash - 0.02 * Double(i), direction: i % 2 == 0 ? -1 : 1,
                pixel: 10))
    }
    for at in [Cue.lands, Cue.drop] where t >= at {
        shot.add(Dust(at: CGPoint(x: 314, y: ground), age: t - at, seed: 4))
    }
    shot.draw(.screen) { drawNewYearCount(t, ctx: $0) }
    return shot
}
#endif

// MARK: - Sound

#if SOUND
/// The theme, stopped dead at midnight and back with the 7.
func newYearMusic(_ parts: Set<Part>) -> Track {
    let track = music(parts)
    let (from, to) = (NewYearCue.nothing, NewYearCue.drop)
    for i in Int((from - 0.01) * sampleRate)..<Int(to * sampleRate) {
        track.samples[i] *= Float(clamp01((from - Double(i) / sampleRate) / 0.01))
    }
    return track
}

extension Effects {
    /// Something very heavy landing. The higher knock is there for phone speakers.
    func newYearThump(_ at: Double, gain: Double, pitch: Double = 1) {
        track.add(
            at: at, length: 0.7, gain: gain,
            glide(from: 190 * pitch, to: 48 * pitch, over: 0.22) >>> { $0 * exp(-$1 * 7) })
        var noise = Noise(state: seed)
        var low = LowPass()
        track.add(at: at, length: 0.4, gain: gain * 1.1) { u in
            low(noise.next(), cutoff: 1500 * exp(-u * 9) + 180) * exp(-u * 11)
        }
    }
    /// A soft boom, then crackle that thins out. No sharp bang, as people watch these with their cats.
    func newYearFirework(_ at: Double, gain: Double, crackle: Double) {
        newYearThump(at, gain: gain, pitch: 0.9)
        for i in 0..<Int(crackle * 45) {
            let u = hash01(i)
            tick(at + 0.12 + crackle * u * u, gain: gain * 0.3 * (1 - u))
        }
    }
    private func hash01(_ i: Int) -> Double { (Double(i) * 0.618034).truncatingRemainder(dividingBy: 1) }

    func newYear() {
        typealias Cue = NewYearCue
        for (i, at) in Cue.shoves.enumerated() {
            swipe(at, gain: 0.8)
            alertBonk(at, 48 - i * 2, gain: 0.7)
        }
        // It groans over, then lands.
        strain(1.1, length: 0.85, gain: 0.5)
        whoosh(1.5, length: 0.55, gain: 0.6)
        newYearThump(Cue.crash, gain: 1.3)
        for i in 0..<9 {
            alertBonk(Cue.crash + 0.1 + 0.085 * Double(i), 50 + (i * 5) % 13, gain: 0.4 * exp(-Double(i) * 0.25))
        }
        // One last block, late, in the stare.
        alertBonk(3.5, 67, gain: 0.3)

        whoosh(Cue.hop, length: 0.4, gain: 0.4)
        newYearThump(Cue.lands, gain: 0.3, pitch: 1.5)
        for turn in [Cue.lands] + Cue.turns.dropLast() { for i in 0..<4 { tick(turn + 0.09 * Double(i), gain: 0.35) } }
        for i in 0..<4 { tick(Cue.turns[3] + 0.09 * Double(i), gain: 0.35) }
        pop(Cue.sits, 0.7)
        // Ta-da.
        for (i, note) in [72, 77, 81, 84].enumerated() { blip(Cue.fixed + (i < 1 ? 0 : 0.14), note, gain: 0.22) }

        for (i, at) in Cue.count.enumerated() {
            newYearThump(at, gain: 0.7 + 0.25 * Double(i), pitch: 1.3 - 0.2 * Double(i))
            alertBonk(at, 57 - 4 * i, gain: 0.6)
        }
        // Stone along the Dock.
        for at in Cue.scrapes {
            var noise = Noise(state: seed)
            var low = LowPass()
            track.add(at: at, length: 0.12, gain: 0.9) { u in
                low(noise.next(), cutoff: 900) * (0.5 + 0.5 * sin(2 * .pi * 55 * u)) * sin(.pi * u / 0.12)
            }
        }
        whoosh(Cue.slam, length: 0.16, gain: 0.6)
        alertBonk(Cue.drop, 52, gain: 0.9)
        pop(Cue.drop + 0.05, 0.6)
        newYearFirework(Cue.drop, gain: 1.2, crackle: 1.6)
        tick(Cue.perched, gain: 0.4)
        newYearFirework(Cue.scatter, gain: 0.7, crackle: 0.9)
        for at in Cue.small { newYearFirework(at, gain: 0.45, crackle: 0.5) }
        whoosh(Cue.last - 0.1, length: 0.5, gain: 0.5)
    }
}
#endif
