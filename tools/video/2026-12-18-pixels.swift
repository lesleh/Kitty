// The pixels video, made 2026-12-18: what the pixel cat is made of. The camera pushes in until one orange pixel is
// left, shows its red, green and blue lights, then pulls back while the cat is drawn again a row at a time. A pixel
// heart drops in as his nose on the drop.
//
// The cues and the grid's timing are for the picture and the sound. The rest is built into one of them: the picture
// with -D PICTURE and the sound with -D SOUND. 2026-12-18-pixels.sh builds them. The thud comes from
// 2026-12-04-mouse.swift, and opaquePixels from 2026-12-04-glowup.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// What the pixel cat is made of: taken apart to one pixel, then drawn again a row at a time.
struct PixelsVideo: Video {
    let name = "pixels"
    #if PICTURE
    func scene(_ t: Double) -> Shot { pixelsScene(t) }
    var captions: [(Double, String)] { pixelsCaptions }
    var pixelCaptions: PixelCaptions? { pixelsPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.pixels() }
    #endif
}

/// When things happen in the pixels video.
enum PixelsCue {
    /// The other pixels start to fade, the furthest first.
    static let fade = 0.4
    /// One pixel is left.
    static let alone = 3.0
    /// It splits into its red, green and blue strips, which light one a beat, in time with the caption.
    static let split = 4.0
    static let lights = [split, 4.5, 5.0]
    static let merge = 5.5
    /// "zoom. enhance.": the second word stamps in a beat after the first.
    static let zoom = 2.0
    static let enhance = 2.5
    /// The first row fills out from the pixel as the camera pulls back.
    static let spread = 6.0
    /// The other rows fill, one up and one down.
    static let rows = 8.0
    static let grid = 11.0
    /// The heart appears over his head, then drops into the gap where his nose goes.
    static let heart = Music.breakdown
    /// A heartbeat: 2 beats close together.
    static let heartbeats = [heart, heart + 0.25]
    static let heartDrop = 13.5
    static let nose = Music.drop
    static let blink = 15.0
    static let fedUp = 16.5
    /// The desktop comes back and the camera eases out to the opening shot.
    static let back = 18.0
    static let home = 19.5
}

/// The cat as a 32 by 32 grid, and when each cell fills. The sound uses the timing too.
enum PixelsGrid {
    static let size = 32
    /// The pixel left alone: the middle of his forehead, in his orange.
    static let start = (column: 15, row: 9)
    /// His nose, which the heart fills.
    static let nose = [(18, 16), (19, 16)]

    /// Video pixels per desktop point at zoom 1: the frame's height over desktop.webp's, 842 points.
    static let baseScale = 1920.0 / 842
    static let openingScale = 2.3 * baseScale
    /// One sprite pixel nearly fills the frame's width.
    static let pixelScale = 52 * baseScale
    /// The whole grid is 840 video pixels wide.
    static let gridScale = 840 / (32 * 4.0)

    /// The rows after the first, in the order they fill: one up and one down, then the rest downwards.
    static let rowOrder: [Int] = {
        var order: [Int] = []
        var (up, down) = (start.row - 1, start.row + 1)
        while up >= 0 || down < size {
            if up >= 0 { order.append(up) }
            if down < size { order.append(down) }
            up -= 1
            down += 1
        }
        return order
    }()

    /// When the k-th row after the first starts to fill. Slow at first, then racing in.
    static func rowStart(_ k: Int) -> Double {
        PixelsCue.rows + 4.8 * (1 - pow(1 - Double(k) / Double(size - 1), 2))
    }

    /// How long the k-th row takes, its pixels popping in at random within it.
    static func rowLength(_ k: Int) -> Double {
        max(0.12, 0.5 * (1 - Double(k) / Double(size - 1)))
    }

    /// The camera's scale, in video pixels per desktop point.
    static func scale(_ t: Double) -> Double {
        func between(_ a: Double, _ b: Double, _ e: Double) -> Double { exp(lerp(log(a), log(b), e)) }
        switch t {
        case ..<PixelsCue.alone: return between(openingScale, pixelScale, zoomIn(t))
        case ..<PixelsCue.spread: return pixelScale
        case ..<PixelsCue.rows: return between(pixelScale, gridScale, zoomOut(t))
        case ..<PixelsCue.back: return gridScale
        case ..<PixelsCue.home: return between(gridScale, openingScale, smooth((t - PixelsCue.back) / 1.5))
        default: return openingScale
        }
    }

    /// The push in: moving from frame 0, slow while the pixels fade, then fast into the last one.
    static func zoomIn(_ t: Double) -> Double {
        let u = clamp01(t / PixelsCue.alone)
        return 0.05 * u + 0.95 * pow(smooth(u), 2.5)
    }

    static func zoomOut(_ t: Double) -> Double { smooth((t - PixelsCue.spread) / (PixelsCue.rows - PixelsCue.spread)) }

    static func smooth(_ x: Double) -> Double {
        let u = clamp01(x)
        return u * u * (3 - 2 * u)
    }

    /// How many cells either side of the start pixel the first row has reached: what fits in 80% of the frame.
    static func reach(_ t: Double) -> Double {
        guard t >= PixelsCue.spread else { return 0 }
        let cells = 1080 / (4 * scale(t))
        return (0.8 * cells - 1) / 2
    }

    /// When each cell fills, by row then column. The start pixel is always there, and the nose never fills.
    static let fillTimes: [Double?] = (0..<size * size).map { i -> Double? in
        let (column, row) = (i % size, i / size)
        if (column, row) == start { return -.infinity }
        if nose.contains(where: { $0 == (column, row) }) { return nil }
        if row == start.row {
            // The first time the reach covers this cell, found by halving the spread.
            let distance = Double(abs(column - start.column))
            var (low, high) = (PixelsCue.spread, PixelsCue.rows)
            for _ in 0..<24 {
                let mid = (low + high) / 2
                if reach(mid) >= distance { high = mid } else { low = mid }
            }
            return high
        }
        let k = rowOrder.firstIndex(of: row)!
        return rowStart(k) + jitter(i) * rowLength(k)
    }

    /// A repeatable number from 0 to 1 for a cell.
    static func jitter(_ n: Int) -> Double {
        var x = UInt64(n + 1) &* 0x9e37_79b9_7f4a_7c15
        x ^= x >> 29
        x = x &* 0xbf58_476d_1ce4_e5b9
        x ^= x >> 32
        return Double(x % 10_000) / 10_000
    }
}

// MARK: - Picture

#if PICTURE

/// The sitting ginger with open eyes, as the grid's cells: a colour, or nil where it is clear.
let pixelsCat: [CGColor?] = {
    let size = PixelsGrid.size
    var cells = [CGColor?](repeating: nil, count: size * size)
    for p in opaquePixels("cat-ginger-sit-0") { cells[p.y * size + p.x] = p.colour }
    let eyes = opaquePixels(Coat.ginger.face("eyes-open-middle-middle"))
    for left in [9, 18] {
        for p in eyes { cells[(10 + p.y) * size + left + p.x] = p.colour }
    }
    return cells
}()

/// His orange, the start pixel's colour, as its red, green and blue levels.
let pixelsOrange = (red: 241.0 / 255, green: 158.0 / 255, blue: 84.0 / 255)
let pixelsVoid = CGColor(srgbRed: 0.08, green: 0.06, blue: 0.1, alpha: 1)
let pixelsHeart = [
    ".oo...oo.", "o##o.o##o", "o#h#o###o", "o#######o", ".o#####o.", "..o###o..", "...o#o...", "....o....",
]

/// A cell of the grid on the desktop, in points.
func pixelsCell(_ column: Int, _ row: Int) -> CGRect {
    CGRect(
        x: home + Double(column) * spritePixel, y: ground - 32 * spritePixel + Double(row) * spritePixel,
        width: spritePixel, height: spritePixel)
}

func pixelsCentre(_ rect: CGRect) -> CGPoint { CGPoint(x: rect.midX, y: rect.midY) }

/// The camera at `t`. Zooms keep the pixel they head for steady on screen, so it slides smoothly to the middle.
func pixelsCamera(_ t: Double) -> Camera {
    let s = PixelsGrid.scale(t)
    let target = pixelsCentre(pixelsCell(PixelsGrid.start.column, PixelsGrid.start.row))
    let openingCentre = CGPoint(x: opening.x, y: ground - (opening.feet - height / 2) / PixelsGrid.openingScale)
    // The grid sits a little low, under a 3-line caption.
    let gridCentre = CGPoint(x: home + 64, y: ground - 74)
    let centre: CGPoint
    switch t {
    case ..<PixelsCue.alone:
        let away = 1 - PixelsGrid.zoomIn(t)
        centre = CGPoint(
            x: target.x - (target.x - openingCentre.x) * PixelsGrid.openingScale * away / s,
            y: target.y - (target.y - openingCentre.y) * PixelsGrid.openingScale * away / s)
    case ..<PixelsCue.spread:
        centre = target
    case ..<PixelsCue.rows:
        let away = PixelsGrid.zoomOut(t)
        centre = CGPoint(
            x: target.x - (target.x - gridCentre.x) * PixelsGrid.gridScale * away / s,
            y: target.y - (target.y - gridCentre.y) * PixelsGrid.gridScale * away / s)
    case ..<PixelsCue.back:
        centre = gridCentre
    default:
        centre = lerp(gridCentre, openingCentre, PixelsGrid.smooth((t - PixelsCue.back) / 1.5))
    }
    return Camera(x: centre.x, zoom: s / PixelsGrid.baseScale, below: opening.below, middle: centre.y)
}

/// How dark the void over the desktop is.
func pixelsVoidLevel(_ t: Double) -> Double {
    t < PixelsCue.back ? ramp(t, PixelsCue.fade, 2.5, 0, 1) : ramp(t, PixelsCue.back, PixelsCue.home - 0.2, 1, 0)
}

/// How strong the grid lines are: on the cat from frame 0, gone once he is whole, and back for the loop.
func pixelsGridLevel(_ t: Double) -> Double {
    t < PixelsCue.home
        ? ramp(t, PixelsCue.nose, PixelsCue.nose + 0.5, 0.3, 0) : ramp(t, PixelsCue.home, duration, 0, 0.3)
}

func pixelsDrawGrid(level: Double, scale: Double, ctx: CGContext) {
    guard level > 0 else { return }
    let all = pixelsCell(0, 0).union(pixelsCell(PixelsGrid.size - 1, PixelsGrid.size - 1))
    ctx.saveGState()
    ctx.setStrokeColor(CGColor(gray: 1, alpha: level))
    ctx.setLineWidth(2 / scale)
    for i in 0...PixelsGrid.size {
        let offset = Double(i) * spritePixel
        ctx.move(to: CGPoint(x: all.minX + offset, y: all.minY))
        ctx.addLine(to: CGPoint(x: all.minX + offset, y: all.maxY))
        ctx.move(to: CGPoint(x: all.minX, y: all.minY + offset))
        ctx.addLine(to: CGPoint(x: all.maxX, y: all.minY + offset))
    }
    ctx.strokePath()
    ctx.restoreGState()
}

/// The pixels fading out from the edge in, all but the start pixel.
func pixelsDrawFading(_ t: Double, ctx: CGContext) {
    let (start, size) = (PixelsGrid.start, PixelsGrid.size)
    // About as far as any of his pixels is from the start pixel.
    let furthest = 22.0
    // The ground shadow goes first.
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.22 * (1 - clamp01((t - PixelsCue.fade) / 0.6))))
    ctx.fill(pixelsCell(6, 31).union(pixelsCell(29, 31)))
    for (i, colour) in pixelsCat.enumerated() {
        guard let colour else { continue }
        let (column, row) = (i % size, i / size)
        let distance = hypot(Double(column - start.column), Double(row - start.row))
        let fadeAt = PixelsCue.fade + 1.6 * max(0, 1 - distance / furthest)
        let level = (column, row) == start ? 1 : 1 - clamp01((t - fadeAt) / 0.3)
        guard level > 0 else { continue }
        ctx.setFillColor(colour.copy(alpha: level)!)
        ctx.fill(pixelsCell(column, row))
    }
}

/// The start pixel, alone: split into its red, green and blue strips, lit one at a time, then merged.
func pixelsDrawSubpixels(_ t: Double, ctx: CGContext) {
    let cell = pixelsCell(PixelsGrid.start.column, PixelsGrid.start.row)
    let split =
        t < PixelsCue.merge
        ? ramp(t, PixelsCue.split, PixelsCue.split + 0.15, 0, 1) : ramp(t, PixelsCue.merge, PixelsCue.merge + 0.2, 1, 0)
    let orange = [pixelsOrange.red, pixelsOrange.green, pixelsOrange.blue]
    // Each strip flares full as it lights, then settles to its share of the orange.
    let levels = zip(orange, PixelsCue.lights).map { level, lit in
        t < lit ? 0 : level + (1 - level) * exp(-(t - lit) * 6)
    }
    if split < 1 {
        ctx.setFillColor(CGColor(srgbRed: orange[0], green: orange[1], blue: orange[2], alpha: 1 - split))
        ctx.fill(cell)
    }
    guard split > 0 else { return }
    let gap = cell.width * 0.05 * split
    let stripWidth = (cell.width - 2 * gap) / 3
    for (i, level) in levels.enumerated() {
        let strip = CGRect(
            x: cell.minX + Double(i) * (stripWidth + gap), y: cell.minY, width: stripWidth, height: cell.height)
        var channel = [0.0, 0.0, 0.0]
        // Each slot shows dimly even when it is off, so you can see 3 lights.
        channel[i] = 0.16
        ctx.setFillColor(CGColor(srgbRed: channel[0], green: channel[1], blue: channel[2], alpha: split))
        ctx.fill(strip)
        channel[i] = max(0.16, level)
        ctx.setFillColor(CGColor(srgbRed: channel[0], green: channel[1], blue: channel[2], alpha: split))
        ctx.fill(strip)
    }
}

/// The rows filling in: each cell pops in with a flash as it fills, clear ones only flashing.
func pixelsDrawFilling(_ t: Double, ctx: CGContext) {
    let size = PixelsGrid.size
    for (i, fill) in PixelsGrid.fillTimes.enumerated() {
        guard let fill, t >= fill else { continue }
        let (column, row) = (i % size, i / size)
        let cell = pixelsCell(column, row)
        let age = t - fill
        if (column, row) == PixelsGrid.start {
            pixelsDrawSubpixels(t, ctx: ctx)
            continue
        }
        if let colour = pixelsCat[i] {
            let grow = age < 0.1 ? lerp(0.2, 1.3, age / 0.1) : lerp(1.3, 1, clamp01((age - 0.1) / 0.12))
            ctx.setFillColor(colour)
            ctx.fill(cell.insetBy(dx: cell.width * (1 - grow) / 2, dy: cell.height * (1 - grow) / 2))
        }
        if age < 0.4 {
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.4 * exp(-age * 10)))
            ctx.fill(cell)
        }
    }
}

/// The pixel heart: over his head from the breakdown, beating, then dropping and shrinking into his nose.
func pixelsDrawHeart(_ t: Double, ctx: CGContext) {
    guard t >= PixelsCue.heart, t < PixelsCue.nose else { return }
    let nose = pixelsCell(18, 16).union(pixelsCell(19, 16))
    let hover = CGPoint(x: nose.midX, y: pixelsCell(0, 0).minY + 2)
    let fall = easeIn(clamp01((t - PixelsCue.heartDrop) / (PixelsCue.nose - PixelsCue.heartDrop)))
    let centre = lerp(hover, CGPoint(x: nose.midX, y: nose.midY), fall)
    let arrive = easeOutBack(clamp01((t - PixelsCue.heart) / 0.15))
    let beat = PixelsCue.heartbeats.reduce(1.0) { t >= $1 ? $0 + 0.15 * exp(-(t - $1) * 10) : $0 }
    let px = lerp(spritePixel * 0.8, nose.width / 9, fall) * arrive * (fall > 0 ? 1 : beat)
    let colours: [Character: CGColor] = [
        "o": pixelPlum, "#": CGColor(srgbRed: 0.94, green: 0.29, blue: 0.4, alpha: 1),
        "h": CGColor(srgbRed: 1, green: 0.75, blue: 0.8, alpha: 1),
    ]
    let w = Double(pixelsHeart[0].count) * px
    let h = Double(pixelsHeart.count) * px
    for (row, line) in pixelsHeart.enumerated() {
        for (column, pixel) in line.enumerated() {
            guard let colour = colours[pixel] else { continue }
            ctx.setFillColor(colour)
            ctx.fill(
                CGRect(
                    x: centre.x - w / 2 + Double(column) * px, y: centre.y - h / 2 + Double(row) * px, width: px,
                    height: px))
        }
    }
}

/// His eyes once he is whole: a blink, fed up at "zero thoughts", then open again for the loop.
func pixelsEyes(_ t: Double) -> Eyes {
    let blinks = [PixelsCue.blink, PixelsCue.back]
    if blinks.contains(where: { t >= $0 && t < $0 + 0.15 }) { return .named("closed") }
    if t >= PixelsCue.fedUp && t < PixelsCue.back { return .named("fed-up") }
    return .gaze(0, 0)
}

func pixelsScene(_ t: Double) -> Shot {
    var shot = Shot()
    shot.camera = pixelsCamera(t)
    let scale = PixelsGrid.scale(t)
    let void = pixelsVoidLevel(t)
    if void > 0 {
        shot.draw(.desktop) { ctx in
            ctx.setFillColor(pixelsVoid.copy(alpha: void)!)
            ctx.fill(CGRect(x: -2000, y: -2000, width: 6000, height: 6000))
        }
    }
    // The real cat before he comes apart and once he is whole, so he can blink. The cells match his sprite.
    let whole = t < PixelsCue.fade || t >= PixelsCue.nose
    shot.catHidden = !whole
    shot.pose = Pose(eyes: pixelsEyes(t))
    switch t {
    case ..<PixelsCue.fade: break
    case ..<PixelsCue.alone: shot.draw(.front) { ctx in pixelsDrawFading(t, ctx: ctx) }
    case ..<PixelsCue.spread: shot.draw(.front) { ctx in pixelsDrawSubpixels(t, ctx: ctx) }
    case ..<PixelsCue.nose:
        shot.draw(.front) { ctx in
            pixelsDrawFilling(t, ctx: ctx)
            pixelsDrawHeart(t, ctx: ctx)
        }
    default: break
    }
    shot.draw(.front) { ctx in pixelsDrawGrid(level: pixelsGridLevel(t), scale: scale, ctx: ctx) }

    // Hits on the crash at frame 0, each step of the pixel, and the drop.
    shot.camera.zoom += punch(t, 0, 0.03) * shot.camera.zoom
    for at in [PixelsCue.zoom, PixelsCue.enhance, PixelsCue.alone, PixelsCue.merge] + PixelsCue.lights {
        shot.camera.zoom += punch(t, at, 0.04) * shot.camera.zoom
    }
    if t >= PixelsCue.heart && t < PixelsCue.nose {
        // A slow push in through the hush.
        shot.camera.zoom *= 1 + 0.05 * easeIn(clamp01((t - PixelsCue.heart) / 1))
    }
    if t >= PixelsCue.nose {
        let since = t - PixelsCue.nose
        shot.flash = 0.6 * exp(-since * 8)
        shot.shake = shake(t, PixelsCue.nose, 24)
        shot.camera.zoom += punch(t, PixelsCue.nose, 0.12) * shot.camera.zoom
        let nose = pixelsCentre(pixelsCell(18, 16).union(pixelsCell(19, 16)))
        shot.add(Confetti(at: nose, age: since, seed: 18))
    }
    return shot
}

// One caption at a time, each held 2 seconds or more.
let pixelsCaptions: [(Double, String)] = [
    (0.0, "what is my cat\n*really* made of?"),
    (PixelsCue.zoom, "zoom. *enhance.*"),
    (PixelsCue.alone, "one *pixel*"),
    (PixelsCue.split, "*red*, *green*\nand *blue*"),
    (PixelsCue.rows, "drop a *\u{2665}* if you\nlike this stuff\n~I'll love you forever"),
    (PixelsCue.grid, "*32 x 32*"),
    (PixelsCue.nose, "*464 squares*"),
    (PixelsCue.fedUp, "1 *brain cell*"),
    (PixelsCue.back, "my *Benjie*"),
]

let pixelsPixelCaptions = PixelCaptions(
    pixelsCaptions,
    hits: [(PixelsCue.nose, true)]
        + ([PixelsCue.zoom, PixelsCue.enhance, PixelsCue.alone, PixelsCue.merge, PixelsCue.heart] + PixelsCue.lights)
        .map { ($0, false) },
    impacts: [PixelsCue.nose],
    colours: [
        "red": CGColor(srgbRed: 0.86, green: 0.15, blue: 0.17, alpha: 1),
        "green": CGColor(srgbRed: 0.12, green: 0.6, blue: 0.23, alpha: 1),
        "blue": CGColor(srgbRed: 0.17, green: 0.36, blue: 0.9, alpha: 1),
        "\u{2665}": CGColor(srgbRed: 0.94, green: 0.29, blue: 0.4, alpha: 1),
    ], style: .box)

#endif

// MARK: - Sound

#if SOUND

extension Effects {
    /// The pixels video's sound effects.
    func pixels() {
        // The push in, and the pixels winking out.
        whoosh(0, length: PixelsCue.alone, gain: 0.18)
        for i in 0..<14 { tick(PixelsCue.fade + 2.2 * Double(i) / 14, gain: 0.05 + 0.006 * Double(i)) }
        blip(PixelsCue.alone, 84, gain: 0.14)
        pop(PixelsCue.alone, 1.1)
        // Zoom, enhance: 2 quick clicks.
        click(PixelsCue.zoom)
        click(PixelsCue.enhance)
        // Red, green, blue: a note for each strip as it lights.
        for (at, note) in zip(PixelsCue.lights, [72, 76, 79]) { blip(at, note, gain: 0.13) }
        pop(PixelsCue.merge, 1.2)
        // A tick for each cell of the first row, then a rising note for each row after it.
        let size = PixelsGrid.size
        for column in 0..<size where column != PixelsGrid.start.column {
            if let at = PixelsGrid.fillTimes[PixelsGrid.start.row * size + column] { tick(at, gain: 0.09) }
        }
        let scale = [65, 67, 69, 72, 74]
        for k in PixelsGrid.rowOrder.indices {
            let note = scale[k % 5] + 12 * min(2, k / 10)
            blip(PixelsGrid.rowStart(k), note, gain: 0.05)
        }
        // The heart: a pop, 2 beats, the drop, and the landing.
        pop(PixelsCue.heart, 1.4)
        for at in PixelsCue.heartbeats {
            track.add(at: at, length: 0.18, gain: 0.4, glide(from: 110, to: 55, over: 0.15) >>> { $0 * exp(-$1 * 18) })
        }
        whoosh(PixelsCue.heartDrop, length: PixelsCue.nose - PixelsCue.heartDrop, gain: 0.25)
        thud(PixelsCue.nose)
        sparkle(PixelsCue.nose + 0.05)
        // Zero thoughts: a sigh.
        sigh(PixelsCue.fedUp + 0.1)
        // The desktop coming back, and the grid for the loop.
        whoosh(PixelsCue.back, length: 1.5, gain: 0.15)
        for i in 0..<3 { tick(PixelsCue.home + Double(i) * 0.12, gain: 0.08) }
    }
}

#endif
