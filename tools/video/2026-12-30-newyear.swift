// New Year: Benjie is done with 2026. He bats the 6 off the year, and then midnight comes and nothing happens, until Hazel
// pushes in the 7. The firework is his own face.

import Foundation

struct NewYearVideo: Video {
    let name = "newyear"
    var length: Double { NewYearCue.end }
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
    static let count = [4.0, 5.0, 6.0]
    /// Midnight, and nothing.
    static let nothing = 7.0
    /// The 7 scrapes along the Dock in 3 goes, stops, then slams home.
    static let scrapes = [7.4, 7.55, 7.7]
    static let slam = 7.86
    static let drop = 8.0
    /// He comes back down on top of the year.
    static let perched = 8.6
    static let asleep = 9.5
    /// The face scatters, and the words land.
    static let scatter = 10.0
    static let small = [10.5, 11.5, 12.5]
    /// He stops laughing, and just looks pleased.
    static let content = 12.0
    /// The last firework, whose flash hides the 7 turning back into a 6.
    static let last = 13.6
    static let end = 14.0
}

#if PICTURE
import CoreGraphics

let newYearLines: PixelCaptions = {
    typealias Cue = NewYearCue
    return PixelCaptions(
        [
            (0, "my cat is\n*done*\nwith 2026"), (Cue.stare, ""), (Cue.scatter, "happy\n*new year*"),
        ],
        hits: [(Cue.shoves[1], false), (Cue.shoves[2], false), (Cue.crash, true)],
        impacts: [Cue.scatter], places: [0: (top: 245, shift: 0)], slam: 1.2)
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

/// The 6 fallen apart into its own pixels, which scatter, bounce on the Dock and go out one by one.
func drawNewYearPixels(_ age: Double, ctx: CGContext) {
    guard age >= 0, age < 1.8 else { return }
    let lean = newYearLean(NewYearCue.crash)
    let pixel = 4.0
    let floor = ground - pixel
    let gravity = 1500.0
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    var i = 0
    for block in YearNumber.all["6"]!.blocks {
        for row in 0..<6 {
            for column in 0..<3 {
                i += 1
                guard age < 0.9 + 0.9 * hash(i * 3 + 5) else { continue }
                let dx = block.x + (Double(column) + 0.5) * pixel - YearNumber.size.width
                let dy = block.y + (Double(row) + 0.5) * pixel
                let startX = newYearLast + YearNumber.size.width + dx * cos(lean) - dy * sin(lean)
                let startY = min(floor, ground + dx * sin(lean) + dy * cos(lean))
                // Up and out from the crash, then a smaller hop off the Dock each time it lands.
                var x = startX
                var y = startY
                var vx = -300 * hash(i * 7 + 1) + 70
                var vy = -120 - 480 * hash(i * 5 + 2)
                var left = age
                for _ in 0..<5 {
                    let lands = (-vy + (vy * vy + 2 * gravity * (floor - y)).squareRoot()) / gravity
                    if left < lands {
                        x += vx * left
                        y += vy * left + gravity * left * left / 2
                        left = 0
                        break
                    }
                    x += vx * lands
                    y = floor
                    vy = -(vy + gravity * lands) * (0.3 + 0.2 * hash(i + 90))
                    vx *= 0.6
                    left -= lands
                }
                // They bounce off the side of the 2.
                let wall = newYearLast - 2
                if x < wall { x = 2 * wall - x }
                let shade = hash(i * 11 + 3)
                let colour = shade < 0.2 ? 0xFFFFFF : shade > 0.8 ? 0x8A76B0 : 0xF5EEE4
                ctx.setFillColor(hexColour(colour))
                ctx.fill(
                    CGRect(
                        x: (x / 2).rounded() * 2 - pixel / 2, y: (y / 2).rounded() * 2, width: pixel, height: pixel))
            }
        }
    }
    ctx.restoreGState()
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
    let block = [50.0, 60, 70][i] * (age < 0.05 ? 1.35 : lerp(1.35, 1, easeOutBack(clamp01((age - 0.05) / 0.2))))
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
                    x: 510 + (x - grow + shift) * block, y: 390 + (y - grow + shift) * block,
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
func newYearBenjie(_ t: Double) -> (x: Double, up: Double, pose: Pose) {
    typealias Cue = NewYearCue
    let top = YearNumber.size.height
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
    case ..<Cue.count[0]:
        return (newYearPerch, top, Pose(eyes: t < Cue.stare ? .gaze(1, 1) : .gaze(0, 0)))
    case ..<Cue.nothing:
        let beat = t - t.rounded(.down)
        return (
            newYearPerch, top + hop(beat, height: 2) * spritePixel, Pose(eyes: beat < 0.5 ? .gaze(0, -1) : .gaze(0, 0))
        )
    case ..<Cue.drop:
        // Only his eyes move: at us, then down at the gap, then at the noise.
        let since = t - Cue.nothing
        let blink = since >= 0.2 && since < 0.3
        return (newYearPerch, top, Pose(eyes: blink ? .named("closed") : since < 0.3 ? .gaze(0, 0) : .gaze(1, 1)))
    case ..<Cue.perched:
        let u = (t - Cue.drop) / (Cue.perched - Cue.drop)
        let p = thrown(CGPoint(x: newYearPerch, y: -top), CGPoint(x: newYearPerch, y: -top), u, height: 26)
        return (p.x, -p.y, Pose(animation: "fall", frame: Int(t / 0.1) % 2))
    case ..<Cue.content:
        let laugh = Int((t - Cue.drop) / 0.25) % 2 == 0
        let bob = hop(t - Cue.perched) + (laugh ? 1 : 0)
        return (newYearPerch, top + bob * spritePixel, Pose(eyes: .named("happy"), mouth: laugh ? "open" : nil))
    default:
        return (newYearPerch, top, Pose(frame: swish[Int(t / 0.5) % 4], eyes: .named("happy")))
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
            pose: Pose(animation: "walk", frame: pushing ? Int(t / 0.05) % 8 : 0, flipped: true), t: t, ctx: ctx)
    } else if t < Cue.drop + 0.9 {
        drawNewYearCat(.calico, x: rest, pose: Pose(animation: "walk", frame: 0, flipped: true), t: t, ctx: ctx)
    } else if t < Cue.asleep {
        // One slow blink, and that is that.
        drawNewYearCat(
            .calico, x: rest + 22, pose: Pose(eyes: t > Cue.drop + 1.2 ? .named("closed") : .named("fed-up")), t: t,
            ctx: ctx)
    } else {
        let breath = Int((t - Cue.asleep) / 1) % 2
        drawNewYearCat(
            .calico, x: rest + 26,
            pose: Pose(
                animation: "sleep", frame: breath, effects: t > Cue.asleep + 1 ? ["sleep"] : [], effectsRise: breath),
            t: t, ctx: ctx)
    }
}

// MARK: The scene

func newYearScene(_ t: Double) -> Shot {
    typealias Cue = NewYearCue
    var shot = Shot()
    shot.catHidden = true
    shot.camera = Camera(x: 236.8, zoom: 1, feet: 1380, below: 190)
    if t >= Cue.stare && t < Cue.count[0] {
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
    shot.flash = flash(t, Cue.drop, 0.8, decay: 18) + pow(clamp01((t - Cue.last) / (Cue.end - Cue.last - 0.03)), 2.5)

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
        let ride = t < Cue.count[0] ? bounce(t - Cue.crash - 0.05, size: 10, decay: 7, speed: 14) : 0
        drawNewYearCat(.ginger, x: benjie.x, up: benjie.up + ride, pose: benjie.pose, t: t, ctx: ctx)
    }
    shot.draw(.front) { drawNewYearPixels(t - Cue.crash, ctx: $0) }
    for (i, x) in [330.0, 370, 410, 450].enumerated() where t >= Cue.crash {
        shot.add(
            Puffs(
                at: CGPoint(x: x, y: ground), age: t - Cue.crash - 0.02 * Double(i), direction: i % 2 == 0 ? -1 : 1,
                pixel: 10))
    }
    if t >= Cue.drop { shot.add(Dust(at: CGPoint(x: 314, y: ground), age: t - Cue.drop, seed: 4)) }
    shot.draw(.screen) { drawNewYearCount(t, ctx: $0) }
    return shot
}
#endif

// MARK: - Sound

#if SOUND
/// The theme from its start, stopped dead at midnight, and back at its own drop with the 7. What it skips is hidden in the
/// silence, so there is no join to hear: it stops on a B flat chord and comes back on one.
func newYearMusic(_ parts: Set<Part>) -> Track {
    typealias Cue = NewYearCue
    let theme = music(parts)
    let track = Track(seconds: Cue.end)
    track.mix(theme, from: 0, length: Cue.nothing, at: 0)
    track.mix(theme, from: Music.drop, length: Cue.end - Cue.drop, at: Cue.drop)
    for i in Int((Cue.nothing - 0.01) * sampleRate)..<Int(Cue.nothing * sampleRate) {
        track.samples[i] *= Float(clamp01((Cue.nothing - Double(i) / sampleRate) / 0.01))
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
        // Pixels pattering down on the Dock, thinning out.
        for i in 0..<34 {
            let u = Double(i) / 34
            tick(Cue.crash + 0.12 + 1.2 * pow(u, 1.5) + 0.02 * hash01(i), gain: 0.5 * (1 - 0.8 * u))
        }
        // One last pixel, late, in the stare.
        tick(3.5, gain: 0.4)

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
