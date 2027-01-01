// Dinner: Benjie reaches for a drumstick, and the cursor moves him away. He drops in on a wire, as in a heist film, and is
// seen. So he goes to war for it: a gallop, a falling window and a boulder of a beach ball, to end 1 pixel short, where
// the cursor swats him and he bursts into pixels. Then he looks sad, and he gets it.

import Foundation

struct DinnerVideo: Video {
    let name = "dinner"
    var length: Double { DinnerCue.end }
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { dinnerLines }
    func scene(_ t: Double) -> Shot { dinnerScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.dinner() }
    func musicParts(_ parts: Set<Part>) -> Track { dinnerScore(parts) }
    #endif
}

enum DinnerCue {
    /// The first try: 1 plain shot, with no music and no cuts.
    static let arrives = 0.5
    static let reaches = 0.6
    static let nudge = 1.5
    static let sits = 2.3
    /// The second try, on a wire, with the lights off. He comes down in jerks, over 3 bars of the theme.
    static let jerks = [3.0, 3.75, 4.25]
    static let sweats = 5.0
    static let drips = 6.0
    static let catches = 6.7
    static let lowers = 7.0
    static let seen = 9.0
    static let line = 9.5
    static let turns = 9.8
    /// Back up, without a word.
    static let winched = [11.25, 11.65, 12.05]
    static let war = 12.5
    /// The third try. Its times are counted from `third`, and its bars start at 4, 6, 8, 10 and 12.
    static let third = 9.5
    static let eyes = third + 3.0
    static let decides = third + 3.5
    static let pawCut = third + 3.9
    static let slam = third + 4.0
    static let run = third + 4.5
    static let runEyes = third + 5.25
    static let window = third + 6.0
    static let ducks = third + 6.35
    static let windowLands = third + 7.0
    static let ball = third + 7.5
    /// The ball again: his face, then how big it is, then over the top.
    static let ballFace = third + 8.5
    static let ballHuge = third + 9.0
    static let jumps = third + 9.5
    /// 3 panels slam in: dinner, his eyes, the cursor.
    static let panels = [10.0, 10.5, 11.0].map { third + $0 }
    /// Dinner, then his eyes, a quarter of a second each.
    static let flashes = [11.5, 11.75].map { third + $0 }
    static let leap = third + 12.0
    /// 1 pixel away, and silence, with the theme 1 note short too.
    static let close = third + 13.5
    static let strike = third + 14.35
    static let hit = third + 14.5
    /// 2 frames of black and white, and he bursts.
    static let burst = third + 14.62
    /// Back on the Dock, raining cat.
    static let rain = third + 15.75
    static let asks = rain + 1.5
    /// Even as a heap, he is after the drumstick.
    static let crawls = [2.2, 2.5, 2.8].map { rain + $0 }
    static let forms = rain + 3.4
    static let formed = rain + 3.7
    /// The saddest face there is, until the cursor gives in. The sad theme's bars are 3 seconds.
    static let sad = rain + 4.4
    /// He is told not to, and then he does it.
    static let warns = sad + 0.2
    static let droops = [sad + 1.6, sad + 2.1]
    static let wavers = sad + 3.75
    static let gives = sad + 4.75
    static let given = gives + 0.7
    static let happy = sad + 6.0
    /// Nothing left but the bone. He is very pleased with himself.
    static let eaten = happy + 2.0
    static let tag = eaten + 1.0
    /// The cursor goes for the bone, and this time he does the pushing.
    static let drifts = eaten + 3.0
    static let paw = eaten + 3.9
    static let shoos = eaten + 4.1
    static let end = eaten + 5.0
}

#if PICTURE
import CoreGraphics

/// What the owner says, who only wants to eat. Benjie never answers. They sit under the Dock, but over his sad face.
let dinnerLines: PixelCaptions = {
    typealias Cue = DinnerCue
    let lines = [
        (0, "my cat wants\n*my dinner*"), (Cue.nudge, "*no*"), (Cue.jerks[0], ""),
        (Cue.line, "mate, I can\n*still see you*"), (Cue.war, ""),
        (Cue.decides, "don't you *dare*"), (Cue.runEyes, ""),
        (Cue.ball + 0.25, "it's\n*one drumstick*"), (Cue.panels[0] - 0.1, ""),
        (Cue.burst + 0.1, "I said *no*"), (Cue.rain, ""),
        (Cue.asks, "...you alright?"), (Cue.forms, ""),
        (Cue.warns, "don't do *the face*"), (Cue.wavers, ""),
        (Cue.gives - 0.4, "fine."), (Cue.happy, ""),
        (Cue.eaten + 0.5, "that was\n*my dinner*"), (Cue.drifts + 0.2, ""),
    ]
    let places = lines.map { ($0.0, (top: $0.0 == Cue.warns ? 170.0 : 1290, shift: 0.0)) }
    return PixelCaptions(
        lines, hits: [], impacts: [Cue.nudge, Cue.burst + 0.1], pulseFrom: .infinity,
        places: Dictionary(uniqueKeysWithValues: places),
        cuts: lines.filter { $0.1.isEmpty }.map(\.0) + [Cue.nudge], slam: 1.25)
}()

/// How a shot is framed: video pixels to a sprite pixel, where sprite column 0 is, and how far down the ground is.
struct DinnerFrame {
    let pixel: Double
    let x: Double
    let ground: Double

    /// A frame with a sprite column and a height above the ground in the middle of the part of the screen TikTok leaves clear.
    static func on(_ column: Double, up: Double, pixel: Double, y: Double = 860) -> DinnerFrame {
        DinnerFrame(pixel: pixel, x: 520 - column * pixel, ground: y + up * pixel)
    }

    /// Draws one of the sprites from stages/dinner.py, moved right and up by sprite pixels.
    func draw(_ name: String, x dx: Double = 0, up: Double = 0, ctx: CGContext) {
        let image = sprite("dinner-\(name)")
        let corner = CGPoint(x: (x + (dx - 25) * pixel).rounded(), y: (ground - (60 + up) * pixel).rounded())
        ctx.saveGState()
        ctx.interpolationQuality = .none
        ctx.setShouldAntialias(false)
        drawImage(
            image,
            in: CGRect(
                origin: corner, size: CGSize(width: Double(image.width) * pixel, height: Double(image.height) * pixel)),
            ctx: ctx)
        ctx.restoreGState()
    }

    /// The Mac's own cursor, by where its tip is. It is the only thing here that is not made of pixels.
    func drawMouse(x: Double, up: Double, ctx: CGContext) {
        ctx.saveGState()
        ctx.setShouldAntialias(true)
        drawCursor(at: at(x, up: up), press: 0, scale: pixel * 0.72, ctx: ctx)
        ctx.restoreGState()
    }

    /// Where a sprite column and a height above the ground are in the frame.
    func at(_ column: Double, up: Double = 0) -> CGPoint { CGPoint(x: x + column * pixel, y: ground - up * pixel) }
}

/// 2 flat colours, the second for the lines.
typealias DinnerColours = (Int, Int)

enum DinnerLook {
    static let plum: DinnerColours = (0x3E2040, 0x6E3860)
    static let teal: DinnerColours = (0x12464F, 0x1F7476)
    static let blue: DinnerColours = (0x22306E, 0x3B56A6)
    static let red: DinnerColours = (0x7E1F38, 0xB03045)
    static let glory: DinnerColours = (0xFFF3CF, 0xFFDF94)
    /// The gallop's colours change on the beat.
    static func chase(_ t: Double) -> DinnerColours { [plum, teal, blue][Int(t * 2 + 0.001) % 3] }
}

/// Chunky rays turning about a place.
func drawDinnerRays(_ t: Double, at: CGPoint, _ colours: DinnerColours, turn: Double = 0.25, ctx: CGContext) {
    let block = 20.0
    ctx.setFillColor(hexColour(colours.0))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    ctx.setFillColor(hexColour(colours.1))
    for row in -5..<101 {
        for column in -5..<59 {
            let x = (Double(column) + 0.5) * block - at.x
            let y = (Double(row) + 0.5) * block - at.y
            let ray = (atan2(y, x) + .pi) / (2 * .pi) * 24 + t * turn * 4
            if Int(ray.rounded(.down)) % 2 == 0 {
                ctx.fill(CGRect(x: Double(column) * block, y: Double(row) * block, width: block, height: block))
            }
        }
    }
}

/// Nothing but speed: flat colour, and bars tearing past to the left.
func drawDinnerSpeed(_ t: Double, _ colours: DinnerColours, floor: Double?, speed: Double = 1, ctx: CGContext) {
    ctx.setFillColor(hexColour(colours.0))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    ctx.setFillColor(hexColour(colours.1))
    for i in 0..<30 {
        let long = 260 + 620 * hash(i * 3 + 1)
        let span = 1400 + long
        let past = (t * speed * (3200 + 2600 * hash(i * 5 + 2)) + 1900 * hash(i * 7 + 3))
            .truncatingRemainder(dividingBy: span)
        let y = (Double(i) * 64 + 20 * hash(i * 11 + 4)).rounded()
        if let floor, y > floor - 30 { continue }
        ctx.fill(CGRect(x: 1180 - past, y: y, width: long, height: hash(i * 13 + 5) > 0.6 ? 30 : 15))
    }
    guard let floor else { return }
    ctx.fill(CGRect(x: -100, y: floor, width: 1280, height: 1000))
    ctx.setFillColor(hexColour(colours.0))
    for i in 0..<14 {
        let past = (t * speed * 4200 + 420 * Double(i) + 300 * hash(i)).truncatingRemainder(dividingBy: 2000)
        ctx.fill(CGRect(x: 1300 - past, y: floor + 45 + Double(i % 5) * 105, width: 340, height: 30))
    }
}

/// A cloud of square dust that bursts from a point, hangs, and thins out over `life` seconds.
func drawDinnerDust(_ age: Double, at: CGPoint, size: Double, count: Int, life: Double, pixel: Double, ctx: CGContext) {
    guard age >= 0, age < life else { return }
    for i in 0..<count {
        let angle = .pi * (1.02 + 0.96 * hash(i * 3 + 1))
        let far = size * (0.25 + 0.75 * hash(i * 5 + 2)) * easeOut(clamp01(age / (life * 0.55)))
        let block = pixel * (1 + (3 * hash(i * 7 + 3)).rounded()) * (1 - 0.6 * age / life)
        let centre = CGPoint(x: at.x + cos(angle) * far * 1.3, y: at.y + sin(angle) * far * 0.6)
        ctx.setFillColor(hexColour([0xFFF6E6, 0xE8D8BE, 0xCDB797][i % 3]))
        ctx.fill(CGRect(x: centre.x - block / 2, y: centre.y - block / 2, width: block, height: block))
    }
}

// MARK: The plain shot

/// The Dock, with dinner on it. Both tries end up here, and it never changes.
enum DinnerTable {
    static let frame = DinnerFrame(pixel: 11, x: 0, ground: 1150)
    static let wallpaper: CGImage = desktop.cropping(
        to: CGRect(x: 0, y: 0, width: Double(desktop.width), height: ground * pixelsPerPoint))!

    /// `dark` is how far the lights are down, and `slid` how far dinner has come to him. It can be down to the bone.
    static func draw(dark: Double = 0, slid: Double = 0, eaten: Bool = false, ctx: CGContext) {
        let wide = Double(desktop.width) / pixelsPerPoint
        ctx.saveGState()
        ctx.translateBy(x: frame.x, y: frame.ground)
        ctx.scaleBy(x: frame.pixel / spritePixel, y: frame.pixel / spritePixel)
        ctx.translateBy(x: -150, y: -ground)
        ctx.interpolationQuality = .high
        drawImage(wallpaper, in: CGRect(x: 0, y: 0, width: wide, height: ground), ctx: ctx)
        ctx.saveGState()
        ctx.translateBy(x: 0, y: 2 * ground)
        ctx.scaleBy(x: 1, y: -1)
        drawImage(wallpaper, in: CGRect(x: 0, y: 0, width: wide, height: ground), ctx: ctx)
        ctx.restoreGState()
        ctx.translateBy(x: 20 - MacDock.layout([:]).left, y: 0)
        MacDock.draw(lift: [:], ctx: ctx)
        ctx.restoreGState()
        if dark > 0 {
            ctx.setFillColor(hexColour(0x0A0618, alpha: dark))
            ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
        }
        frame.draw("plate", x: 50 - slid, ctx: ctx)
        frame.draw(eaten ? "bone" : "drumstick", x: (eaten ? 59 : 55) - slid, up: 3, ctx: ctx)
    }
}

/// He walks up and reaches for it, and the cursor slides him back to where he came from.
func drawDinnerTry(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    DinnerTable.draw(ctx: ctx)
    let frame = DinnerTable.frame
    let pushed = 22 * easeInOut(clamp01((t - Cue.nudge) / 0.6))
    let x = t < Cue.arrives ? 5 + 13 * t / Cue.arrives : 18 - pushed
    if t < Cue.arrives {
        frame.draw("walk-\(Int(t * 21) % 8)", x: x, ctx: ctx)
    } else if t < Cue.reaches {
        frame.draw("stand", x: x, ctx: ctx)
    } else if t < Cue.nudge + 0.05 {
        frame.draw("reach", x: x, ctx: ctx)
    } else if t < Cue.sits {
        frame.draw("stand", x: x, ctx: ctx)
    } else {
        frame.draw("sit-lidded", x: 4, ctx: ctx)
    }
    let comes = easeOut(clamp01((t - Cue.nudge + 0.25) / 0.25))
    let goes = easeIn(clamp01((t - Cue.nudge - 0.75) / 0.4))
    if comes > 0 { frame.drawMouse(x: 50 - pushed + 52 * (1 - comes) + 80 * goes, up: 15 - 8 * (1 - comes), ctx: ctx) }
}

/// The pixels a sprite is made of, by where they are on its canvas.
enum DinnerPixels {
    struct Dot {
        let column: Double
        let up: Double
        let colour: CGColor
    }
    static let leap = read("leap")
    static let sitting = read("sit-sad-0")

    private static func read(_ name: String) -> [Dot] {
        let image = sprite("dinner-\(name)")
        let wide = image.width
        let high = image.height
        var bytes = [UInt8](repeating: 0, count: wide * high * 4)
        bytes.withUnsafeMutableBytes { buffer in
            let ctx = CGContext(
                data: buffer.baseAddress, width: wide, height: high, bitsPerComponent: 8, bytesPerRow: wide * 4,
                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: wide, height: high))
        }
        return (0..<wide * high).compactMap { i in
            guard bytes[i * 4 + 3] > 127 else { return nil }
            let rgb = Int(bytes[i * 4]) << 16 | Int(bytes[i * 4 + 1]) << 8 | Int(bytes[i * 4 + 2])
            return Dot(column: Double(i % wide - 25), up: Double(60 - i / wide), colour: hexColour(rgb))
        }
    }
}

/// The same shot after all that. He rains down in a heap, and then he pulls himself together.
func drawDinnerRain(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    DinnerTable.draw(ctx: ctx)
    let frame = DinnerTable.frame
    frame.drawMouse(x: 84, up: 42, ctx: ctx)
    if t >= Cue.formed {
        let pop = 1 + 0.2 * exp(-(t - Cue.formed) * 18)
        let middle = frame.at(16)
        DinnerFrame(pixel: frame.pixel * pop, x: middle.x - 12 * frame.pixel * pop, ground: middle.y)
            .draw("sit-sad-0", ctx: ctx)
        return
    }
    var crawl = 0.0
    var hump = 0.0
    for at in Cue.crawls {
        let u = clamp01((t - at) / 0.22)
        crawl += 3 * easeInOut(u)
        hump += sin(.pi * u)
    }
    for (i, dot) in DinnerPixels.sitting.enumerated() {
        let lands = 0.06 + 0.62 * hash(i * 3 + 1)
        let age = t - Cue.rain - lands
        // A heap is highest in the middle.
        let out = (hash(i * 5 + 2) + hash(i * 7 + 3) + hash(i * 11 + 4)) / 1.5 - 1
        let heapX = 12 + 19 * out + crawl
        let heapUp = 1 + ((9 + 4 * hump) * (1 - abs(out)) * hash(i * 13 + 5)).rounded()
        let bounce = age > 0 ? 7 * hash(i * 17) * abs(sin(age * 14)) * exp(-age * 9) : -age * 190
        let u = easeInOut(clamp01((t - Cue.forms) / (Cue.formed - Cue.forms)))
        let column = heapX + (dot.column - heapX) * u
        let up = heapUp + bounce + (dot.up - heapUp) * u + 9 * sin(.pi * u) * hash(i * 19)
        let corner = frame.at(column + 4, up: up)
        ctx.setFillColor(dot.colour)
        ctx.fill(CGRect(x: corner.x.rounded(), y: corner.y.rounded(), width: frame.pixel, height: frame.pixel))
    }
}

/// Enormous eyes. His ears go, and then his head.
func drawDinnerSad(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    ctx.setFillColor(hexColour(0x22306E))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    let face = t < Cue.droops[0] ? "close-0" : t < Cue.droops[1] ? "close-1" : "close-2"
    DinnerFrame.on(12, up: 19, pixel: 36 + 1.3 * (t - Cue.sad)).draw(face, ctx: ctx)
}

/// The cursor wavers, and pushes the whole plate over to him.
func drawDinnerGives(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let slid = 17 * easeInOut(clamp01((t - Cue.gives) / (Cue.given - Cue.gives)))
    let eaten = t >= Cue.eaten
    DinnerTable.draw(slid: slid, eaten: eaten, ctx: ctx)
    let frame = DinnerTable.frame
    if t >= Cue.drifts {
        // Over to the bone, and off again a good deal faster.
        let comes = easeInOut(clamp01((t - Cue.drifts) / (Cue.paw - Cue.drifts)))
        let goes = easeOut(clamp01((t - Cue.shoos) / 0.6))
        frame.draw(t < Cue.paw ? "sit-content" : t < Cue.shoos ? "shoo-0" : "shoo-1", x: 4, ctx: ctx)
        frame.drawMouse(x: 84 - 45 * comes + 42 * goes, up: 42 - 27 * comes + 6 * goes, ctx: ctx)
        return
    }
    frame.draw(t < Cue.given ? "sit-sad-2" : eaten ? "sit-content" : "sit-looking", x: 4, ctx: ctx)
    // To the far edge of the plate, and then it pushes.
    let goes = easeInOut(clamp01((t - Cue.gives + 0.4) / 0.4))
    let wavers = t < Cue.gives - 0.4 ? 3 * sin((t - Cue.wavers) * 11) : 0
    let back = easeInOut(clamp01((t - Cue.given - 0.1) / 0.4))
    let x = 84 + wavers + goes * (82 - 84) - slid * (1 - back)
    frame.drawMouse(x: x, up: 42 - 28 * goes * (1 - back), ctx: ctx)
}

/// It is his. Nobody has ever been this happy.
func drawDinnerHappy(_ t: Double, ctx: CGContext) {
    let u = t - DinnerCue.happy
    let frame = DinnerFrame.on(28, up: 16, pixel: 16 + 0.4 * u)
    drawDinnerRays(t, at: frame.at(28, up: 16), DinnerLook.glory, turn: 0.6, ctx: ctx)
    let hop = (2.4 * abs(sin(u * 2 * .pi))).rounded()
    frame.draw("sit-happy", x: -2, up: hop, ctx: ctx)
    frame.draw("drumstick", x: 32, up: 3 - hop, ctx: ctx)
}

// MARK: The wire

/// How high he hangs: down in jerks, a last slow inch, and back up when he is seen.
func dinnerWire(_ t: Double) -> Double {
    typealias Cue = DinnerCue
    var up = 106.0
    for (at, far) in zip(Cue.jerks, [30.0, 22, 8]) { up -= far * easeOutBack(clamp01((t - at) / 0.35)) }
    if t >= Cue.lowers { up = 46 - 15 * easeInOut(clamp01((t - Cue.lowers) / 1.7)) }
    for at in Cue.winched { up += 30 * easeOut(clamp01((t - at) / 0.3)) }
    return up
}

func drawDinnerWire(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let seen = t >= Cue.seen
    DinnerTable.draw(dark: seen ? 0 : 0.72, ctx: ctx)
    let frame = DinnerTable.frame
    let up = dinnerWire(t)
    let sway = seen && t < Cue.winched[0] ? 0 : (1.2 * sin(t * 4)).rounded()
    let x = 42 + sway
    let hook = frame.at(x + 12, up: up + 13)
    ctx.setFillColor(hexColour(seen ? 0x2A1A2C : 0xB8B4D8))
    ctx.fill(CGRect(x: hook.x, y: -100, width: frame.pixel, height: hook.y + 100))
    frame.draw(t >= Cue.turns ? "hang-caught" : t >= Cue.lowers ? "hang-reach" : "hang", x: x, up: up, ctx: ctx)
    if seen {
        // In no hurry at all.
        let comes = easeOut(clamp01((t - Cue.seen) / 0.35))
        frame.drawMouse(x: 84 + 20 * (1 - comes), up: 36 - 10 * (1 - comes), ctx: ctx)
    }
}

/// 1 drop of sweat on its way to dinner, and the paw that gets there first.
func drawDinnerDrip(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let frame = DinnerFrame(pixel: 34, x: 0, ground: 1900)
    ctx.setFillColor(hexColour(0x1A1030))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    drawDinnerRays(t, at: frame.at(15, up: 20), (0x1A1030, 0x271A48), ctx: ctx)
    frame.draw("drumstick", x: 3, up: -6, ctx: ctx)
    let caught = t >= Cue.catches
    let fall = clamp01((t - Cue.drips) / (Cue.catches - Cue.drips))
    let reach = easeOut(clamp01((t - Cue.catches + 0.1) / 0.1))
    frame.draw("catch", x: 15 - 46 * (1 - reach), up: 22, ctx: ctx)
    if !caught {
        frame.draw("drop", x: 11, up: 58 - 24 * fall, ctx: ctx)
    } else {
        let age = t - Cue.catches
        ctx.setFillColor(hexColour(0x78C8FF))
        for i in 0..<7 {
            let out = Double(i - 3) * 2.4 * easeOut(clamp01(age / 0.3))
            let at = frame.at(14 + out, up: 35 + 30 * age * (1.2 - 0.25 * Double(abs(i - 3))) - 70 * age * age)
            ctx.fill(CGRect(x: at.x, y: at.y, width: 34, height: 34))
        }
    }
}

// MARK: The war

/// Only his eyes, in a strip across black, `open` from 0 to 1.
func drawDinnerEyes(_ face: String, pixel: Double, open: Double, ctx: CGContext) {
    ctx.setFillColor(hexColour(0x120812))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    let tall = 470 * open
    drawDinnerPanel(top: 860 - tall / 2, bottom: 860 + tall / 2, slant: 50, ctx: ctx) {
        ctx.setFillColor(hexColour(DinnerLook.plum.0))
        ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
        DinnerFrame.on(12, up: 19, pixel: pixel).draw(face, ctx: ctx)
    }
}

/// His eyes in the dark, and 1 drop of sweat.
func drawDinnerSweat(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let u = t - Cue.sweats
    drawDinnerEyes("sit-hunting", pixel: 60 + 6 * u, open: 1.15 * easeOut(clamp01(u / 0.1)), ctx: ctx)
    DinnerFrame(pixel: 22, x: 470, ground: 800 + 330 * easeIn(clamp01((u - 0.1) / 0.65))).draw("drop", ctx: ctx)
}

/// A slanted comic panel with white edges.
func drawDinnerPanel(top: Double, bottom: Double, slant: Double, ctx: CGContext, _ body: () -> Void) {
    func shape(_ grow: Double) -> CGPath {
        let path = CGMutablePath()
        path.addLines(between: [
            CGPoint(x: -100, y: top + slant - grow), CGPoint(x: 1180, y: top - slant - grow),
            CGPoint(x: 1180, y: bottom - slant + grow), CGPoint(x: -100, y: bottom + slant + grow),
        ])
        path.closeSubpath()
        return path
    }
    ctx.addPath(shape(14))
    ctx.setFillColor(hexColour(0xFFFFFF))
    ctx.fillPath()
    ctx.saveGState()
    ctx.addPath(shape(0))
    ctx.clip()
    body()
    ctx.restoreGState()
}

func drawDinnerPaw(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let frame = DinnerFrame.on(13, up: 14, pixel: 30)
    drawDinnerRays(t, at: frame.at(13), DinnerLook.red, ctx: ctx)
    ctx.setFillColor(hexColour(0x3A0F22))
    ctx.fill(CGRect(x: -100, y: frame.ground, width: 1280, height: 1200))
    frame.draw("paw", up: 40 * (1 - easeIn(clamp01((t - Cue.pawCut) / (Cue.slam - Cue.pawCut)))), ctx: ctx)
    drawDinnerDust(t - Cue.slam, at: frame.at(13), size: 760, count: 46, life: 0.6, pixel: 30, ctx: ctx)
}

func dinnerStride(_ t: Double) -> String { "run-\(Int(t * 18) % 6)" }

func drawDinnerRun(_ t: Double, ctx: CGContext) {
    let u = t - DinnerCue.run
    let frame = DinnerFrame(pixel: 17, x: 120 + 260 * u, ground: 1120)
    drawDinnerSpeed(t, DinnerLook.chase(t), floor: frame.ground - 10, ctx: ctx)
    drawDinnerDust(
        u.truncatingRemainder(dividingBy: 0.25), at: frame.at(0), size: 260, count: 16, life: 0.25, pixel: 17, ctx: ctx)
    frame.draw(dinnerStride(t), ctx: ctx)
}

func drawDinnerRunEyes(_ t: Double, ctx: CGContext) {
    drawDinnerSpeed(t, DinnerLook.chase(t), floor: nil, speed: 1.3, ctx: ctx)
    DinnerFrame.on(23, up: 19, pixel: 38 + 10 * (t - DinnerCue.runEyes)).draw(dinnerStride(t), ctx: ctx)
}

/// A window drops like a castle gate. He goes under it on his belly.
func drawDinnerWindow(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let frame = DinnerFrame(pixel: 10, x: 600, ground: 1180)
    drawDinnerSpeed(t, DinnerLook.chase(t), floor: frame.ground - 10, ctx: ctx)
    let across = -62 - 110 * (t - Cue.windowLands)
    let up =
        24 + 70 * pow(1 - clamp01((t - Cue.window) / 0.45), 2)
        - 24 * easeIn(clamp01((t - Cue.windowLands + 0.15) / 0.15))
    let ducked = t >= Cue.ducks && t < Cue.windowLands + 0.05
    // Its shadow, so it is overhead before it lands.
    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 0.35))
    let left = frame.at(-20 + across).x
    ctx.fill(CGRect(x: left, y: frame.ground - 10, width: 70 * frame.pixel, height: 60))
    frame.draw(ducked ? "slide" : dinnerStride(t), ctx: ctx)
    if ducked {
        drawDinnerDust(
            (t - Cue.ducks).truncatingRemainder(dividingBy: 0.2), at: frame.at(-6), size: 200, count: 12, life: 0.2,
            pixel: 12, ctx: ctx)
    }
    frame.draw("window", x: across, up: up, ctx: ctx)
    drawDinnerDust(t - Cue.windowLands, at: frame.at(across + 42), size: 620, count: 50, life: 0.5, pixel: 14, ctx: ctx)
}

/// The Mac's beach ball, as the boulder, in 4 shots: behind him, over him, far bigger than him, and under him.
func drawDinnerBall(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let ball = "ball-\(Int(t * 36) % 24)"
    if t < Cue.ballFace {
        let u = (t - Cue.ball) / (Cue.ballFace - Cue.ball)
        let frame = DinnerFrame(pixel: 12, x: 400, ground: 1240)
        drawDinnerSpeed(t, DinnerLook.chase(t), floor: frame.ground - 10, ctx: ctx)
        frame.draw(ball, x: -50 + 18 * u, up: 3 * abs(sin(u * .pi * 3)), ctx: ctx)
        frame.draw(dinnerStride(t), x: 13, ctx: ctx)
    } else if t < Cue.ballHuge {
        let u = t - Cue.ballFace
        drawDinnerSpeed(t, DinnerLook.chase(t), floor: nil, speed: 1.3, ctx: ctx)
        DinnerFrame.on(5, up: 30, pixel: 30, y: 760).draw(ball, x: -14 + 12 * u, ctx: ctx)
        DinnerFrame.on(23, up: 17, pixel: 30, y: 800).draw(dinnerStride(t), ctx: ctx)
    } else if t < Cue.jumps {
        let u = (t - Cue.ballHuge) / (Cue.jumps - Cue.ballHuge)
        let ground = 1260.0
        drawDinnerSpeed(t, DinnerLook.chase(t), floor: ground - 10, ctx: ctx)
        DinnerFrame(pixel: 30, x: -150 + 200 * u, ground: ground).draw(ball, up: abs(sin(u * .pi * 2)), ctx: ctx)
        DinnerFrame(pixel: 6, x: 720, ground: ground).draw(dinnerStride(t), ctx: ctx)
    } else {
        let u = clamp01((t - Cue.jumps) / (Cue.panels[0] - Cue.jumps))
        let frame = DinnerFrame(pixel: 10, x: 330, ground: 1240)
        drawDinnerSpeed(t, DinnerLook.chase(t), floor: frame.ground - 10, ctx: ctx)
        frame.draw(ball, x: -30 + 38 * u, ctx: ctx)
        frame.draw("leap", x: -2 + 24 * u, up: 66 * easeOut(clamp01(u * 1.6)), ctx: ctx)
    }
}

/// Full screen, as fast as it goes: dinner, then his eyes.
func drawDinnerFlash(_ t: Double, ctx: CGContext) {
    if t < DinnerCue.flashes[1] {
        let frame = DinnerFrame.on(13, up: 16, pixel: 36)
        drawDinnerRays(t, at: frame.at(13, up: 16), DinnerLook.glory, ctx: ctx)
        frame.draw("drumstick", ctx: ctx)
    } else {
        drawDinnerEyes("sit-hunting", pixel: 76, open: 2.2, ctx: ctx)
    }
}

/// Dinner, his eyes and the cursor, each slamming in on the beat.
func drawDinnerPanels(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    ctx.setFillColor(hexColour(0x120812))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    let near = 1 + 0.12 * (t - Cue.panels[0])
    for (i, at) in Cue.panels.enumerated() where t >= at - 0.1 {
        let away = 1180 * (1 - easeIn(clamp01((t - at + 0.1) / 0.1))) * (i % 2 == 0 ? 1 : -1)
        let top = [-120.0, 632, 1172][i]
        let bottom = [604.0, 1144, 2040][i]
        let y = [330.0, 888, 1400][i]
        ctx.saveGState()
        ctx.translateBy(x: away, y: 0)
        drawDinnerPanel(top: top, bottom: bottom, slant: 50, ctx: ctx) {
            switch i {
            case 0:
                drawDinnerRays(t, at: CGPoint(x: 520, y: y), DinnerLook.glory, ctx: ctx)
                DinnerFrame.on(13, up: 16, pixel: 14 * near, y: y + 45).draw("drumstick", ctx: ctx)
            case 1:
                DinnerFrame.on(12, up: 19, pixel: 56 * near, y: y).draw("sit-hunting", ctx: ctx)
            default:
                drawDinnerRays(t, at: CGPoint(x: 520, y: y), DinnerLook.red, ctx: ctx)
                DinnerFrame.on(5, up: 8, pixel: 24 * near, y: y + 50).drawMouse(x: 0, up: 15, ctx: ctx)
            }
        }
        ctx.restoreGState()
    }
}

/// A chunky star with uneven points.
func drawDinnerStar(at: CGPoint, size: Double, colour: Int, ctx: CGContext) {
    let block = 20.0
    ctx.setFillColor(hexColour(colour))
    for row in 0..<96 {
        for column in 0..<54 {
            let x = (Double(column) + 0.5) * block - at.x
            let y = (Double(row) + 0.5) * block - at.y
            let turn = (atan2(y, x) + .pi) / (2 * .pi) * 14
            let point = abs(turn - turn.rounded(.down) - 0.5) * 2
            let long = size * (0.7 + 0.5 * hash(Int(turn) * 3 + 1))
            if hypot(x, y) < long * (0.3 + 0.7 * (1 - point) * (1 - point)) {
                ctx.fill(CGRect(x: Double(column) * block, y: Double(row) * block, width: block, height: block))
            }
        }
    }
}

/// Spikes pointing in from the edges at a place, as in a manga.
func drawDinnerFocus(at: CGPoint, inner: Double, colour: Int, ctx: CGContext) {
    let block = 20.0
    ctx.setFillColor(hexColour(colour))
    for row in -5..<101 {
        for column in -5..<59 {
            let x = (Double(column) + 0.5) * block - at.x
            let y = (Double(row) + 0.5) * block - at.y
            let turn = (atan2(y, x) + .pi) / (2 * .pi) * 34
            let side = abs(turn - turn.rounded(.down) - 0.5) * 2
            if hypot(x, y) > inner * (0.85 + 0.4 * hash(Int(turn) * 3 + 1)) + 1500 * side * side {
                ctx.fill(CGRect(x: Double(column) * block, y: Double(row) * block, width: block, height: block))
            }
        }
    }
}

/// Everything drawn in `body`, in 1 flat colour.
func drawDinnerSilhouette(_ colour: Int, ctx: CGContext, _ body: () -> Void) {
    ctx.saveGState()
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    body()
    ctx.setBlendMode(.sourceAtop)
    ctx.setFillColor(hexColour(colour))
    ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

/// He flies at it in slow motion, and stops 1 pixel short. Then the cursor.
func drawDinnerLeap(_ t: Double, ctx: CGContext) {
    typealias Cue = DinnerCue
    let u = clamp01((t - Cue.leap) / (Cue.close - Cue.leap))
    let macro = t >= Cue.close && t < Cue.strike
    let frame = macro ? DinnerFrame.on(47, up: 42, pixel: 46) : DinnerFrame(pixel: 13, x: 0, ground: 1440)
    let far = -26 + 37 * easeOut(u)
    let high = 31 - 14 * pow(1 - u, 2)
    let hitAt = frame.at(42, up: 44)
    // From the top right corner, like a sword.
    let comes = clamp01((t - Cue.strike) / (Cue.hit - Cue.strike))
    let after = max(0, t - Cue.burst)
    let tip = CGPoint(x: 42 + 50 * (1 - comes) + 5 * easeOut(clamp01(after * 3)), y: 44 + 62 * (1 - comes))
    func cat() { frame.draw("leap", x: far, up: high, ctx: ctx) }
    func food() { frame.draw("drumstick", x: 47, up: 30, ctx: ctx) }

    if t >= Cue.hit && t < Cue.burst {
        let first = t < Cue.hit + 0.06
        ctx.setFillColor(hexColour(first ? 0xFFFFFF : 0x120812))
        ctx.fill(CGRect(x: -100, y: -100, width: 1280, height: 2120))
        drawDinnerFocus(
            at: frame.at(30, up: 43), inner: first ? 520 : 440, colour: first ? 0x120812 : 0xFFFFFF, ctx: ctx)
        drawDinnerSilhouette(first ? 0x120812 : 0xFFFFFF, ctx: ctx) {
            cat()
            frame.drawMouse(x: 42, up: 44, ctx: ctx)
        }
        return
    }
    drawDinnerRays(
        min(t, Cue.close) + 4 * easeOut(clamp01(after)), at: after > 0 ? hitAt : frame.at(macro ? 60 : 58, up: 43),
        after > 0 ? DinnerLook.red : DinnerLook.glory, ctx: ctx)
    if t < Cue.hit {
        food()
        cat()
    } else {
        if after < 0.16 { drawDinnerStar(at: hitAt, size: 900 * (1 - after * 5), colour: 0xFFFFFF, ctx: ctx) }
        drawDinnerBurst(after, frame, x: far, up: high, ctx: ctx)
        food()
    }
    if t >= Cue.strike {
        if t < Cue.hit {
            // The slash behind it.
            let to = frame.at(tip.x + 5, up: tip.y - 6)
            ctx.setFillColor(hexColour(0xFFFFFF))
            for i in 0..<40 {
                let back = Double(i) * 26
                let thick = 90 * (1 - Double(i) / 40)
                ctx.fill(
                    CGRect(
                        x: to.x + back * 0.63 - thick / 2, y: to.y - back * 0.78 - thick / 2, width: thick,
                        height: thick))
            }
        }
        frame.drawMouse(x: tip.x, up: tip.y, ctx: ctx)
    }
}

/// Every pixel he is made of, flung away from the hit. They shoot out, hang, and drop.
func drawDinnerBurst(_ age: Double, _ frame: DinnerFrame, x: Double, up: Double, ctx: CGContext) {
    let quick = 1 - exp(-age * 7)
    for (i, dot) in DinnerPixels.leap.enumerated() {
        let from = frame.at(dot.column + x, up: dot.up + up)
        let centre = frame.at(36, up: 43)
        let angle = atan2(from.y - centre.y, from.x - centre.x) + 1.5 * (hash(i * 3 + 1) - 0.5)
        let far = 180 + 950 * hash(i * 5 + 2)
        // A few come at the camera.
        let size = frame.pixel * (1 + (hash(i * 7 + 3) > 0.9 ? 5 : 0.3 + 1.2 * hash(i * 11 + 4)) * quick)
        let at = CGPoint(
            x: from.x + cos(angle) * far * quick,
            y: from.y + sin(angle) * far * quick + 1500 * pow(max(0, age - 0.2), 2))
        ctx.setFillColor(dot.colour)
        ctx.fill(CGRect(x: at.x.rounded(), y: at.y.rounded(), width: size.rounded(), height: size.rounded()))
    }
}

/// How hard the camera is shaking, in video pixels.
func dinnerShake(_ t: Double) -> Double {
    typealias Cue = DinnerCue
    var hits: [(at: Double, size: Double)] = [
        (Cue.slam, 46), (Cue.windowLands, 60), (Cue.burst, 80), (Cue.formed, 14),
    ]
    hits += Cue.panels.map { (at: $0, size: 26) } + [(at: Cue.decides, size: 24)]
    var hit = 0.0
    for (at, size) in hits where t >= at { hit += size * exp(-(t - at) * 8) }
    return hit + (t >= Cue.run && t < Cue.panels[0] ? 7 : 0)
}

func dinnerScene(_ t: Double) -> Shot {
    typealias Cue = DinnerCue
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in
        let shake = dinnerShake(t)
        ctx.saveGState()
        ctx.setShouldAntialias(false)
        ctx.translateBy(x: shake * sin(t * 83), y: shake * cos(t * 71))
        switch t {
        case ..<Cue.jerks[0]: drawDinnerTry(t, ctx: ctx)
        case ..<Cue.sweats: drawDinnerWire(t, ctx: ctx)
        case ..<Cue.drips: drawDinnerSweat(t, ctx: ctx)
        case ..<Cue.lowers: drawDinnerDrip(t, ctx: ctx)
        case ..<Cue.war: drawDinnerWire(t, ctx: ctx)
        case ..<Cue.decides:
            drawDinnerEyes(
                "sit-lidded", pixel: 56 + 6 * (t - Cue.eyes), open: 0.75 * easeOut(clamp01((t - Cue.eyes) / 0.12)),
                ctx: ctx)
        case ..<Cue.pawCut:
            drawDinnerEyes(
                "sit-hunting", pixel: 72 + 14 * (t - Cue.decides),
                open: 0.75 + 0.75 * easeOut(clamp01((t - Cue.decides) / 0.1)), ctx: ctx)
        case ..<Cue.run: drawDinnerPaw(t, ctx: ctx)
        case ..<Cue.runEyes: drawDinnerRun(t, ctx: ctx)
        case ..<Cue.window: drawDinnerRunEyes(t, ctx: ctx)
        case ..<Cue.ball: drawDinnerWindow(t, ctx: ctx)
        case ..<Cue.panels[0]: drawDinnerBall(t, ctx: ctx)
        case ..<Cue.flashes[0]: drawDinnerPanels(t, ctx: ctx)
        case ..<Cue.leap: drawDinnerFlash(t, ctx: ctx)
        case ..<Cue.rain: drawDinnerLeap(t, ctx: ctx)
        case ..<Cue.sad: drawDinnerRain(t, ctx: ctx)
        case ..<Cue.wavers: drawDinnerSad(t, ctx: ctx)
        case Cue.happy..<Cue.eaten: drawDinnerHappy(t, ctx: ctx)
        default: drawDinnerGives(t, ctx: ctx)
        }
        ctx.restoreGState()
    }
    return shot
}
#endif

// MARK: - Sound

#if SOUND
extension Effects {
    func dinner() {
        typealias Cue = DinnerCue
        // The first try is almost silent: a tap, and him sliding back.
        water(0, until: Cue.jerks[0])
        ting(Cue.reaches + 0.05, 2600, gain: 0.12)
        pop(Cue.nudge, 0.7)
        scrape(Cue.nudge + 0.05, length: 0.5, gain: 0.35)

        // The winch, a drop, and a catch. Then the lights.
        for at in Cue.jerks { strain(at, length: 0.35, gain: 0.35) }
        track.add(
            at: Cue.drips, length: 0.62, gain: 0.12,
            glide(from: 1500, to: 620, over: 0.62) >>> { $0 * min(1, $1 * 12) * min(1, (0.62 - $1) * 20) })
        swipe(Cue.catches - 0.08)
        pop(Cue.catches, 1.3)
        strain(Cue.lowers, length: 1.7, gain: 0.2)
        thump(Cue.seen, gain: 0.45)
        click(Cue.seen)
        water(Cue.seen, until: Cue.war)
        swipe(Cue.war, gain: 0.7)
        thump(Cue.decides, gain: 0.5)
        for at in Cue.winched { strain(at, length: 0.3, gain: 0.2) }

        thump(Cue.slam, gain: 0.7)
        whoosh(Cue.run - 0.1, length: 0.5, gain: 0.6)
        whoosh(Cue.window, length: 0.5, gain: 0.8)
        scrape(Cue.ducks, length: 0.6, gain: 0.5)
        thump(Cue.windowLands, gain: 0.9)
        rumble(Cue.ball, length: Cue.panels[0] - Cue.ball, gain: 1.5)
        whoosh(Cue.jumps, length: 0.35, gain: 0.7)

        for at in Cue.panels + Cue.flashes { swipe(at - 0.05, gain: 0.8) }

        swipe(Cue.strike, gain: 1.6)
        thump(Cue.hit, gain: 2.2)
        // He goes up like something in an arcade, and comes down like its coins.
        let notes = [96, 91, 88, 84, 93, 89, 86, 81, 84, 79, 76, 72]
        for (i, note) in notes.enumerated() { blip(Cue.burst + 0.045 * Double(i), note, gain: 0.2) }
        whoosh(Cue.burst, length: 0.8, gain: 0.6)
        for i in 0..<16 {
            let late = Double(i) / 16
            blip(Cue.rain + 0.08 + 0.6 * late + 0.02 * Double(i * 5 % 3), 72 + [0, 7, 4, 12, 9][i % 5], gain: 0.09)
        }
        for (i, note) in [60, 64, 67, 72, 76, 79, 84].enumerated() {
            blip(Cue.forms + 0.04 * Double(i), note, gain: 0.16)
        }
        pop(Cue.formed, 0.8)
        water(Cue.rain, until: Cue.sad)
        for at in Cue.crawls { scrape(at, length: 0.2, gain: 0.3) }
        // A plate sliding over, and no more drumstick.
        scrape(Cue.gives, length: Cue.given - Cue.gives, gain: 0.45)
        sparkle(Cue.happy)
        for late in [0.6, 0.4, 0.2] { crunch(Cue.eaten - late) }
        ting(Cue.eaten, 1900, gain: 0.2)
        ting(Cue.eaten + 0.09, 2300, gain: 0.12)
        // The very sounds of the first try, the other way round.
        water(Cue.eaten, until: Cue.end)
        pop(Cue.shoos, 0.7)
        scrape(Cue.shoos + 0.05, length: 0.45, gain: 0.35)
    }

    /// Water, barely there, so that a silence on the Dock is a place and not a fault.
    private func water(_ at: Double, until: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        let length = until - at
        track.add(at: at, length: length, gain: 0.05) { u in
            filter(noise.next(), cutoff: 520 + 180 * sin(u * 1.7)) * (0.7 + 0.3 * sin(u * 2.3)) * min(1, u * 8)
                * min(1, (length - u) * 8)
        }
    }

    /// Something small and hard on a plate.
    private func ting(_ at: Double, _ pitch: Double, gain: Double) {
        track.add(at: at, length: 0.3, gain: gain) { u in
            (sin(2 * .pi * pitch * u) + 0.5 * sin(2 * .pi * pitch * 2.7 * u)) * exp(-u * 22) * min(1, u * 800)
        }
    }

    private func crunch(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.12, gain: 1.1) { u in
            filter(noise.next(), cutoff: 2600) * (sin(u * 330) > 0 ? 1 : 0.2) * min(1, u * 400) * exp(-u * 26)
        }
    }

    private func thump(_ at: Double, gain: Double) {
        track.add(
            at: at, length: 0.6, gain: 0.6 * gain, glide(from: 210, to: 48, over: 0.2) >>> { $0 * exp(-$1 * 7) })
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.4, gain: 0.6 * gain) { u in
            filter(noise.next(), cutoff: 1900 * exp(-u * 9) + 180) * min(1, u * 500) * exp(-u * 11)
        }
    }

    private func scrape(_ at: Double, length: Double, gain: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            filter(noise.next(), cutoff: 1500) * sin(.pi * u / length) * (0.8 + 0.2 * sin(u * 190))
        }
    }

    private func rumble(_ at: Double, length: Double, gain: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            filter(noise.next(), cutoff: 240 + 260 * u / length) * (0.65 + 0.35 * sin(u * 55)) * min(1, u * 12)
                * min(1, (length - u) * 30)
        }
    }

}

/// The Critters theme throughout. It tiptoes in minor for the wire, gallops through the war, stops 1 note short when he does,
/// and is sad on a piano. He gets dinner, and the theme gets its last note.
func dinnerScore(_ parts: Set<Part>) -> Track {
    typealias Cue = DinnerCue
    let track = Track(seconds: Cue.end)
    dinnerWireScore(parts, into: track)
    dinnerWarScore(parts, into: track)
    dinnerSadScore(parts, into: track)
    let mixed = reverb(track, wet: 0.35, length: Cue.end)
    for i in mixed.samples.indices { mixed.samples[i] *= Float(1.8 * dinnerGate(Double(i) / sampleRate)) }
    return mixed
}

/// The music stops dead when he is seen, 1 pixel short of dinner, and when dinner is gone.
func dinnerGate(_ t: Double) -> Double {
    typealias Cue = DinnerCue
    let silences = [
        (Cue.seen, Cue.war), (Cue.close, Cue.hit - 0.01), (Cue.rain - 0.25, Cue.sad - 0.1),
        (Cue.eaten + 0.1, Cue.tag - 0.05),
    ]
    for (from, to) in silences where t >= from && t < to { return max(0, 1 - (t - from) / 0.03) }
    // It starts the war with something in hand, so that it can climb all the way to the swat.
    for (from, level) in [(Cue.rain, 1.0), (Cue.hit, 1.7), (Cue.leap, 1.45), (Cue.panels[0], 1.3), (Cue.ball, 1)]
    where t >= from {
        return level
    }
    return t >= Cue.windowLands ? 0.8 : t >= Cue.war ? 0.6 : 1
}

/// The theme's first 3 bars on tiptoe: in F minor, plucked and short.
func dinnerWireScore(_ parts: Set<Part>, into track: Track) {
    typealias Cue = DinnerCue
    let o = Orchestra.self
    for bar in 0..<3 {
        let at = Cue.jerks[0] + 2 * Double(bar)
        if parts.contains(.melody) {
            for note in catmanTune(lonelyMelody[bar], at: at, step: 0.25) {
                o.violinPizz.play(note.note, at: note.at, length: 0.3, gain: 1.6, into: track)
                o.violaPizz.play(note.note - 12, at: note.at, length: 0.3, gain: 1.2, into: track)
            }
        }
        if parts.contains(.bass) {
            for beat in 0..<4 {
                let note = lonelyRoots[bar] - (beat % 2 == 0 ? 0 : 5)
                o.celloPizz.play(note, at: at + 0.5 * Double(beat), length: 0.35, gain: 1.3, into: track)
            }
        }
    }
    if parts.contains(.chords) {
        // A shiver on C for the drop, and another that grows as his paw comes down.
        for (from, to, note) in [(Cue.sweats, Cue.catches, 84), (Cue.lowers, Cue.seen, 80)] {
            o.violinTrem.play(
                note, at: from, length: to - from, gain: 1, release: 0.05, attack: 0.6 * (to - from), into: track)
        }
    }
    if parts.contains(.drums) { o.timpani.play(0, at: Cue.catches, length: 0.6, gain: 1, into: track) }
}

/// 1 bar of the theme on the whole orchestra, with a galloping bass: long, short, short.
func dinnerThemeBar(_ bar: Int, at: Double, _ parts: Set<Part>, into track: Track) {
    let o = Orchestra.self
    let root = Score.roots[bar] - 12
    for beat in 0..<4 {
        let start = at + 0.5 * Double(beat)
        if parts.contains(.bass) {
            for late in [0.0, 0.25, 0.375] {
                o.celloSpic.play(root + 12, at: start + late, length: 0.2, gain: 1, into: track)
                if root >= 36 { o.celloSpic.play(root, at: start + late, length: 0.2, gain: 0.8, into: track) }
            }
        }
        if parts.contains(.drums) {
            o.timpaniLoud.play(0, at: start, length: 0.5, gain: beat == 0 ? 1 : 0.5, into: track)
            if beat % 2 == 0 { o.bassDrumLoud.play(0, at: start, length: 0.5, gain: 0.7, into: track) }
        }
    }
    if parts.contains(.chords) {
        for note in Score.chords[bar] {
            o.trombones.play(note - 12, at: at, length: 1.95, gain: 0.4, release: 0.1, attack: 0.03, into: track)
        }
    }
    if parts.contains(.melody) {
        for note in catmanTune(Score.melody[bar], at: at, step: 0.25) {
            o.violinsLoud.play(
                note.note + 12, at: note.at, length: note.length, gain: 1.5, release: 0.1, from: 0.1, into: track)
            o.horn.play(note.note, at: note.at, length: note.length, gain: 1.2, release: 0.1, from: 0.05, into: track)
        }
    }
}

/// The theme's F, C and D minor bars, and its turnaround for the panels. Then F again for the leap.
func dinnerWarScore(_ parts: Set<Part>, into track: Track) {
    typealias Cue = DinnerCue
    let o = Orchestra.self
    for (bar, at) in [(0, 4.0), (1, 6), (2, 8), (5, 10)] {
        dinnerThemeBar(bar, at: Cue.third + at, parts, into: track)
    }
    if parts.contains(.transitions) {
        o.roll.play(0, at: Cue.decides, length: Cue.slam - Cue.decides, gain: 0.7, attack: 0.4, into: track)
        for at in [Cue.slam, Cue.windowLands, Cue.panels[0]] {
            o.crash.play(0, at: at, length: 1.2, gain: 0.5, release: 0.4, into: track)
        }
    }
    if parts.contains(.drums) {
        o.timpaniLoud.play(0, at: Cue.decides, length: 0.5, gain: 1, into: track)
        o.timpaniLoud.play(0, at: Cue.hit, length: 1.1, gain: 1.6, into: track)
        o.bassDrumLoud.play(0, at: Cue.hit, length: 1.1, gain: 1.6, into: track)
    }
    if parts.contains(.transitions) { o.crash.play(0, at: Cue.hit, length: 1.1, gain: 0.9, into: track) }
    // C7 rises under the panels, an inversion for each.
    if parts.contains(.chords) {
        for (i, notes) in [[72, 76], [76, 79], [79, 82], [82, 84]].enumerated() {
            for note in notes {
                o.violinTrem.play(
                    note, at: Cue.panels[0] + 0.5 * Double(i), length: 0.52, gain: 0.8 + 0.3 * Double(i), release: 0.08,
                    attack: 0.02, into: track)
            }
        }
    }
    catmanHit(
        at: Cue.leap, length: Cue.close - Cue.leap, release: 0.1, parts.subtracting([.melody]), into: track)
    guard parts.contains(.melody) else { return }
    // The bar's last C never comes.
    for note in catmanTune(Score.melody[0], at: Cue.leap, step: 0.25) where note.at < Cue.close - 0.01 {
        o.violinsLoud.play(
            note.note + 12, at: note.at, length: note.length, gain: 1.6, release: 0.1, from: 0.1, into: track)
        o.flute.play(note.note + 12, at: note.at, length: note.length, gain: 0.9, release: 0.1, into: track)
        o.horn.play(note.note, at: note.at, length: note.length, gain: 1.2, release: 0.1, from: 0.05, into: track)
    }
}

/// The lonely video's sad theme on a piano, then the theme in F for dinner. Its fourth bar, plucked, walks down to F to end.
func dinnerSadScore(_ parts: Set<Part>, into track: Track) {
    typealias Cue = DinnerCue
    let o = Orchestra.self
    func sad(_ bar: Int, at: Double, until: Double, gain: Double) {
        if parts.contains(.melody) {
            for note in catmanTune(lonelyMelody[bar], at: at, step: 0.375) where note.at < until - 0.01 {
                o.piano.play(note.note, at: note.at, length: note.length, gain: 1.5 * gain, release: 0.6, into: track)
                o.violins.play(
                    note.note + 12, at: note.at, length: note.length, gain: 0.6 * gain, release: 0.25, attack: 0.08,
                    from: 0.15, into: track)
            }
        }
        if parts.contains(.bass) {
            o.cellos.play(
                lonelyRoots[bar], at: at, length: until - at, gain: 0.8 * gain, release: 0.4, attack: 0.2, from: 0.15,
                into: track)
        }
    }
    sad(0, at: Cue.sad, until: Cue.wavers, gain: 1)
    sad(1, at: Cue.wavers, until: Cue.happy, gain: 1)
    dinnerThemeBar(0, at: Cue.happy, parts, into: track)
    if parts.contains(.transitions) {
        o.crash.play(0, at: Cue.happy, length: 1.6, gain: 0.5, release: 0.4, into: track)
    }
    if parts.contains(.melody) {
        for note in catmanTune(Score.melody[3], at: Cue.tag, step: 0.25) {
            o.violinPizz.play(note.note, at: note.at, length: 0.5, gain: 2, into: track)
            o.flute.play(note.note, at: note.at, length: note.length - 0.1, gain: 0.7, release: 0.15, into: track)
        }
    }
    if parts.contains(.bass) {
        for (late, note) in [(0.0, 46), (0.5, 50), (1.0, 48), (1.5, 53)] {
            o.celloPizz.play(note, at: Cue.tag + late, length: 0.6, gain: 1.6, into: track)
        }
    }
}
#endif
