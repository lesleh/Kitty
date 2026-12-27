// Huss: a man tries to give Benjie away while a voice rants about him. The cursor is the man, filling in a "Free cat"
// listing, and Benjie does everything the voice complains about until he bites through the charger and the Mac dies
// before the listing is posted. It is cut to a TikTok sound that is added in TikTok's editor at post time, so its own
// audio is only quiet sound effects. Every cue is a frame at 30 fps, measured from the sound.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Benjie wrecks the listing that gives him away.
struct HussVideo: Video {
    let name = "huss"
    let length = HussCue.length
    #if PICTURE
    func scene(_ t: Double) -> Shot { hussScene(t) }
    /// None: the listing's title is the hook, and the voice has the words.
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { nil }
    #endif
    #if SOUND
    /// No music: the TikTok sound is added in TikTok's editor, and these play under it.
    func addEffects(to effects: Effects) { effects.huss() }
    #endif
}

/// Every cue, as a frame at 30 fps, measured from PlayThisAnimation's "What if you had this cat as a pet?" from 0:00.
/// The husses come from its waveform and the words from its burned-in captions.
enum HussCue {
    static func f(_ n: Int) -> Double { Double(n) / 30 }
    /// 441 frames: the next line of the rant starts just after. A little over, so the frame count rounds down to 441.
    static let length = f(441) + 0.001
    static let husses = [0, 76, 166, 237, 249, 261, 402, 414, 426]

    // The photo: each time the cursor draws a frame round him, and each time he hops out of it.
    static let framings = [7, 33, 54]
    static let hops = [22, 45, 69]
    /// "Pet".
    static let shutter = 64
    static let photo = 76
    // On top of the listing.
    static let jump = 120
    static let overshot = 131
    static let settled = 142
    /// "Hate" is the first of 3 shoves.
    static let shoves = [143, 150, 157]
    static let drop = 166
    static let landed = 171
    // The walk.
    static let walk = 177
    static let bonk = 220
    static let faces = 237
    // The bowl: "it", "cat" and "food".
    static let bowl = 276
    static let bowlSlide = 279
    static let trot = 294
    static let cable = 324
    /// "Cables".
    static let chew = 333
    static let post = 364
    static let posted = 377
    static let bite = 402
    static let onePercent = 414
    static let dead = 426
}

#if PICTURE

// MARK: - Benjie

/// How far his mouth is open: it snaps open on each huss, and is shut before the next.
func hussMouth(_ n: Int) -> String? {
    HussCue.husses.contains { n >= $0 && n < $0 + 7 } ? "yawn" : nil
}

/// Benjie with the left edge of his frame at `x`, his feet at `y`, turned by `angle` about his feet.
func drawBenjie(x: Double, y: Double, angle: Double = 0, pose: Pose, t: Double, ctx: CGContext) {
    ctx.saveGState()
    ctx.translateBy(x: x + 64, y: y)
    ctx.rotate(by: angle)
    ctx.translateBy(x: -64, y: -ground)
    drawCat(coat: .ginger, catX: 0, pose: pose, t: t, ctx: ctx)
    ctx.restoreGState()
}

let hussStare = Eyes.gaze(0, 0)
/// Where he sits in the middle of the Dock, under the listing.
let hussHome = 172.0

// MARK: - The listing

/// The window the cursor is filling in, drawn in its own units and scaled up, so its title bar is not too thin.
struct HussListing {
    static let size = CGSize(width: 172, height: 134)
    static let scale = 1.35
    static let slot = CGRect(x: 12, y: 50, width: 72, height: 72)
    static let button = CGRect(x: 94, y: 91, width: 66, height: 30)

    /// The window's top left corner on the desktop.
    var origin = CGPoint(x: 120, y: 438)
    var hasPhoto = false
    var posting: Double? = nil

    /// A point in the window's own units, on the desktop.
    func place(_ x: Double, _ y: Double) -> CGPoint {
        CGPoint(x: origin.x + x * Self.scale, y: origin.y + y * Self.scale)
    }

    func draw(ctx: CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: Self.scale, y: Self.scale)
        func box(_ r: CGRect, _ corner: Double, _ colour: CGColor) {
            ctx.setFillColor(colour)
            ctx.addPath(CGPath(roundedRect: r, cornerWidth: corner, cornerHeight: corner, transform: nil))
            ctx.fillPath()
        }
        let window = MacWindow(frame: CGRect(origin: .zero, size: Self.size), title: "New Listing")
        window.draw(ctx: ctx) {
            ctx.setFillColor(CGColor(gray: 1, alpha: 1))
            ctx.fill(window.inside)
            SystemText("Free cat", size: 27, weight: .heavy, colour: CGColor(gray: 0.08, alpha: 1))
                .draw(at: CGPoint(x: 11, y: 42), ctx: ctx)
            if hasPhoto {
                drawImage(hussPhoto, in: Self.slot, ctx: ctx)
            } else {
                box(Self.slot, 5, CGColor(gray: 0.9, alpha: 1))
                // An empty photo: a camera.
                box(CGRect(x: 32, y: 76, width: 32, height: 22), 4, CGColor(gray: 0.68, alpha: 1))
                box(CGRect(x: 41, y: 71, width: 14, height: 8), 2, CGColor(gray: 0.68, alpha: 1))
                ctx.setFillColor(CGColor(gray: 0.9, alpha: 1))
                ctx.fillEllipse(in: CGRect(x: 41, y: 80, width: 14, height: 14))
            }
            for (i, w) in [66.0, 58, 40].enumerated() {
                box(CGRect(x: 94, y: 53 + Double(i) * 10, width: w, height: 5), 2.5, CGColor(gray: 0.86, alpha: 1))
            }
            box(Self.button, 7, posting == nil ? hexColour(0x0A7AFF) : hexColour(0x7DB6F5))
            let dots = posting.map { String(repeating: ".", count: 1 + Int($0 * 6) % 3) } ?? ""
            let label = posting == nil ? "Post" : "Posting"
            let text = SystemText(
                label, size: posting == nil ? 16 : 12, weight: .bold, colour: CGColor(gray: 1, alpha: 1))
            let left = Self.button.midX - text.width / 2 - (posting == nil ? 0 : 5)
            text.draw(at: CGPoint(x: left, y: Self.button.midY + 5.2), ctx: ctx)
            SystemText(dots, size: 12, weight: .bold, colour: CGColor(gray: 1, alpha: 1))
                .draw(at: CGPoint(x: left + text.width + 0.5, y: Self.button.midY + 5.2), ctx: ctx)
        }
    }
}

/// The photo for the listing: Benjie mid-huss and mid-hop, blurred, tipped over, half out of the frame, with each eye
/// looking somewhere else.
let hussPhoto: CGImage = {
    let side = 576
    let c = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // In desktop points, 104 across, with y going down.
    let k = Double(side) / 104
    c.translateBy(x: 0, y: Double(side))
    c.scaleBy(x: k, y: -k)
    // The same view again and again along the way his head is going, evenly mixed.
    let steps = 9
    for i in 0..<steps {
        let u = Double(i) / Double(steps - 1) - 0.5
        c.saveGState()
        c.setAlpha(1 / Double(i + 1))
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        c.interpolationQuality = .high
        drawImage(
            desktop, in: CGRect(x: -150, y: -560, width: Double(desktop.width) / 2, height: Double(desktop.height) / 2),
            ctx: c)
        c.translateBy(x: 62 + u * 5, y: 50 - u * 3)
        c.rotate(by: 0.32)
        c.scaleBy(x: 1.3, y: 1.3)
        c.translateBy(x: -64, y: -ground + 72)
        drawCat(coat: .ginger, catX: 0, pose: Pose(animation: "fall", mouth: "yawn"), t: 0, ctx: c)
        drawSprite("cat-eyes-open-left-up", x: 9 * spritePixel, y: ground - 22 * spritePixel, ctx: c)
        drawSprite("cat-eyes-open-right-down", x: 18 * spritePixel, y: ground - 22 * spritePixel, ctx: c)
        c.endTransparencyLayer()
        c.restoreGState()
    }
    // Too much flash.
    c.setFillColor(CGColor(srgbRed: 1, green: 0.98, blue: 0.9, alpha: 0.14))
    c.fill(CGRect(x: 0, y: 0, width: 104, height: 104))
    return c.makeImage()!
}()

// MARK: - The battery and its cable

/// The battery window, with the charge in big figures.
struct HussBattery {
    static let size = CGSize(width: 150, height: 92)
    var origin = CGPoint(x: 138, y: 470)
    var scale = 1.3
    let percent: Int
    let charging: Bool

    /// Where the cable plugs in: the middle of the window's bottom edge.
    var socket: CGPoint {
        CGPoint(x: origin.x + Self.size.width / 2 * scale, y: origin.y + Self.size.height * scale)
    }

    func draw(ctx: CGContext) {
        ctx.saveGState()
        defer { ctx.restoreGState() }
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: scale, y: scale)
        let window = MacWindow(frame: CGRect(origin: .zero, size: Self.size), title: "Battery")
        window.draw(ctx: ctx) {
            ctx.setFillColor(CGColor(gray: 1, alpha: 1))
            ctx.fill(window.inside)
            let red = hexColour(0xFF3B30)
            let dark = CGColor(gray: 0.12, alpha: 1)
            // The battery, with its sliver of charge.
            let cell = CGRect(x: 15, y: 33, width: 46, height: 26)
            ctx.setStrokeColor(dark)
            ctx.setLineWidth(3)
            ctx.addPath(CGPath(roundedRect: cell, cornerWidth: 6, cornerHeight: 6, transform: nil))
            ctx.strokePath()
            ctx.setFillColor(dark)
            ctx.fill(CGRect(x: cell.maxX + 3, y: cell.midY - 5, width: 3, height: 10))
            ctx.setFillColor(red)
            ctx.fill(CGRect(x: cell.minX + 4, y: cell.minY + 4, width: charging ? 6 : 3, height: cell.height - 8))
            if charging {
                let bolt = CGMutablePath()
                bolt.addLines(between: [
                    CGPoint(x: 43, y: 31), CGPoint(x: 31, y: 48), CGPoint(x: 39, y: 48), CGPoint(x: 35, y: 61),
                    CGPoint(x: 48, y: 43), CGPoint(x: 40, y: 43),
                ])
                bolt.closeSubpath()
                ctx.addPath(bolt)
                ctx.setFillColor(hexColour(0x30B94D))
                ctx.fillPath()
            }
            SystemText("\(percent)%", size: 36, weight: .heavy, colour: red).draw(at: CGPoint(x: 74, y: 59), ctx: ctx)
            let state = SystemText(
                charging ? "Charging" : "Not charging", size: 13, weight: .bold, colour: CGColor(gray: 0.4, alpha: 1))
            state.draw(at: CGPoint(x: Self.size.width / 2 - state.width / 2, y: 78), ctx: ctx)
        }
    }
}

/// A white charging cable through `points`, in smooth curves.
func drawHussCable(_ points: [CGPoint], ctx: CGContext) {
    let path = CGMutablePath()
    path.move(to: points[0])
    // Catmull-Rom, so it goes through every point.
    for i in 0..<points.count - 1 {
        let (a, b) = (points[i], points[i + 1])
        let before = i > 0 ? points[i - 1] : a
        let after = i + 2 < points.count ? points[i + 2] : b
        path.addCurve(
            to: b, control1: CGPoint(x: a.x + (b.x - before.x) / 6, y: a.y + (b.y - before.y) / 6),
            control2: CGPoint(x: b.x - (after.x - a.x) / 6, y: b.y - (after.y - a.y) / 6))
    }
    ctx.saveGState()
    ctx.setLineCap(.round)
    ctx.setLineJoin(.round)
    for (w, colour) in [(8.0, CGColor(gray: 0.25, alpha: 1)), (5.5, CGColor(gray: 0.98, alpha: 1))] {
        ctx.setLineWidth(w)
        ctx.setStrokeColor(colour)
        ctx.addPath(path)
        ctx.strokePath()
    }
    ctx.restoreGState()
}

/// The plug at the top of the cable, in the battery window's edge.
func drawHussPlug(at p: CGPoint, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 0.25, alpha: 1))
    ctx.fill(CGRect(x: p.x - 9, y: p.y - 3, width: 18, height: 20))
    ctx.setFillColor(CGColor(gray: 0.98, alpha: 1))
    ctx.fill(CGRect(x: p.x - 7.5, y: p.y - 1.5, width: 15, height: 17))
}

/// Square sparks that fly out from `at`, `age` frames after the bite.
func drawHussSparks(at p: CGPoint, age: Double, ctx: CGContext) {
    guard age >= 0, age < 12 else { return }
    let s = age / 30
    for i in 0..<26 {
        let angle = 2 * .pi * hash(i * 7 + 3)
        let speed = 90 + 210 * hash(i * 13 + 5)
        let x = p.x + cos(angle) * speed * s
        let y = p.y + sin(angle) * speed * s + 260 * s * s
        let size = (i % 3 == 0 ? 2.0 : 1.0) * spritePixel * (age > 7 ? 0.5 : 1)
        ctx.setFillColor(hexColour([0xFFFFFF, 0xFFE04D, 0xFFB020, 0x9FE8FF][i % 4]))
        ctx.fill(CGRect(x: x - size / 2, y: y - size / 2, width: size, height: size))
    }
}

/// A red bowl of cat food, its middle at `x`, on the Dock. In the cat's pixels.
func drawHussBowl(x: Double, ctx: CGContext) {
    let rows = [
        "......ddkdddkddd......", "...kdddkddkdddkddkd...", "..dkddkddddkddkdddkd..", ".oooooooooooooooooooo.",
        "orrrrrrrrrrrrrrrrrrrro", "orRrrrwwwrrrwwwrrrrrro", ".orRrrwwwwwwwwwrrrrro.", ".orRrrrwwwwwwwrrrrrro.",
        "..orRrrrwwwwwrrrrrro..", "..orrrrrrrwrrrrrrrro..", "...oooooooooooooooo...",
    ]
    let colours: [Character: Int] = [
        "d": 0x9A5B2E, "k": 0x6E3D1C, "o": 0x5A1420, "r": 0xE0433F, "R": 0xFF8A7A, "w": 0xFFE9D6,
    ]
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    for (row, line) in rows.enumerated() {
        for (column, pixel) in line.enumerated() {
            guard let hex = colours[pixel] else { continue }
            ctx.setFillColor(hexColour(hex))
            ctx.fill(
                CGRect(
                    x: x + (Double(column) - 11) * spritePixel, y: ground + Double(row - rows.count) * spritePixel,
                    width: spritePixel, height: spritePixel))
        }
    }
    ctx.restoreGState()
}

// MARK: - Cameras

/// Him on the Dock with the listing above.
let hussMedium = Camera(x: 236, zoom: 1.5, feet: 1350, below: 90)
/// Him on top of the listing.
let hussOnTop = Camera(x: 236, zoom: 1.5, below: 90, middle: 532)

// MARK: - The scenes

func hussDesk(_ ctx: CGContext) {
    MacDock.drawGround(ctx: ctx)
    MacDock.draw(ctx: ctx)
}

func hussScene(_ t: Double) -> Shot {
    typealias Cue = HussCue
    // Whole frames of the 30 fps cues, a hair over so a frame's own time never rounds down to the one before.
    let n = Int((t * 30 + 0.001).rounded(.down))
    var shot = Shot()
    shot.camera = hussMedium
    shot.catX = hussHome
    shot.pose = Pose(eyes: hussStare, mouth: hussMouth(n))
    switch n {
    case ..<Cue.photo: hussPosing(n, into: &shot)
    case ..<Cue.jump: hussPhotoShot(n, into: &shot)
    case ..<Cue.walk: hussOnListing(n, t: t, into: &shot)
    case ..<Cue.faces: hussWalk(n, t: t, into: &shot)
    case ..<Cue.bowl: hussFaces(n, into: &shot)
    case ..<Cue.cable: hussBowl(n, into: &shot)
    case ..<Cue.post: hussCable(n, into: &shot)
    case ..<Cue.bite: hussPost(n, into: &shot)
    case ..<Cue.onePercent: hussBite(n, into: &shot)
    case ..<Cue.dead: hussOnePercent(n, into: &shot)
    default: hussDead(n, t: t, into: &shot)
    }
    return shot
}

/// How far through the frames from `a` to `b` frame `n` is, from 0 to 1.
func hussU(_ n: Int, _ a: Int, _ b: Int) -> Double { clamp01(Double(n - a) / Double(b - a)) }

/// The jolt of a window `since` frames after a huss, in points.
func hussJolt(_ n: Int, _ at: Int, _ size: Double = 9) -> Double {
    n >= at ? wobble(Double(n - at + 1) / 30, size: size, decay: 9, speed: 50) : 0
}

/// The cursor tries to line up his photo, and he keeps hopping out of it.
func hussPosing(_ n: Int, into shot: inout Shot) {
    typealias Cue = HussCue
    // Where he is after each hop. The last hop is still in the air when the photo is taken.
    let places = [hussHome, 222.0, 116, 150]
    let done = Cue.hops.lastIndex { n >= $0 }
    var x = places[0]
    if let done {
        let u = hussU(n, Cue.hops[done], Cue.hops[done] + 7)
        x = lerp(places[done], places[done + 1], u)
        shot.pose.lift = arc(u, height: done == 2 ? 12 : 7)
        if u < 1 { shot.pose.animation = "fall" }
        shot.pose.frame = u < 1 ? n / 2 % 2 : 0
    }
    shot.catX = x
    // The photo's frame, dragged out from its top left corner to its bottom right.
    let round = Cue.framings.lastIndex { n >= $0 }
    let target = round.map { places[$0] } ?? places[0]
    let left = CGPoint(x: target + 2, y: ground - 128)
    let right = CGPoint(x: target + 122, y: ground - 4)
    let start = CGPoint(x: 306, y: 700)
    if let round {
        let u = easeOut(hussU(n, Cue.framings[round], Cue.framings[round] + 9))
        let corner = lerp(left, right, u)
        shot.cursor = corner
        shot.draw(.front) { ctx in
            drawViewfinder(CGRect(x: left.x, y: left.y, width: corner.x - left.x, height: corner.y - left.y), ctx: ctx)
        }
        // Off to the next corner while he sits outside the frame.
        if round + 1 < Cue.framings.count, n >= Cue.framings[round + 1] - 5 {
            let next = CGPoint(x: places[round + 1] + 2, y: left.y)
            shot.cursor = lerp(right, next, easeInOut(hussU(n, Cue.framings[round + 1] - 5, Cue.framings[round + 1])))
        }
    } else {
        shot.cursor = lerp(start, left, easeInOut(hussU(n, 0, Cue.framings[0])))
    }
    shot.cursorPress = n >= Cue.shutter && n < Cue.shutter + 4 ? 1 : 0
    if n >= Cue.shutter { shot.add(Ripple(at: shot.cursor!, age: min(0.399, Double(n - Cue.shutter) / 30))) }
    shot.shake = shake(HussCue.f(n), 0, 14)
    var listing = HussListing()
    listing.origin.y -= hussJolt(n, 0)
    shot.draw(.desktop) { [listing] ctx in
        hussDesk(ctx)
        listing.draw(ctx: ctx)
    }
}

/// The corners of a camera's frame.
func drawViewfinder(_ r: CGRect, ctx: CGContext) {
    guard r.width > 4, r.height > 4 else { return }
    let arm = min(22, r.width / 3, r.height / 3)
    ctx.saveGState()
    ctx.setLineCap(.square)
    for (w, colour) in [(7.0, CGColor(gray: 0, alpha: 0.45)), (4.0, CGColor(gray: 1, alpha: 1))] {
        ctx.setLineWidth(w)
        ctx.setStrokeColor(colour)
        for (x, dx) in [(r.minX, arm), (r.maxX, -arm)] {
            for (y, dy) in [(r.minY, arm), (r.maxY, -arm)] {
                ctx.addLines(between: [CGPoint(x: x + dx, y: y), CGPoint(x: x, y: y), CGPoint(x: x, y: y + dy)])
                ctx.strokePath()
            }
        }
    }
    ctx.restoreGState()
}

/// The photo it got, in a window of its own.
func hussPhotoShot(_ n: Int, into shot: inout Shot) {
    let t = HussCue.f(n)
    let at = HussCue.f(HussCue.photo)
    // The window in its own units, drawn twice the size.
    let scale = 2.0
    let window = MacWindow(frame: CGRect(x: 0, y: 0, width: 114, height: 126), title: "Cat.jpg")
    let origin = CGPoint(x: 122, y: 400 - hussJolt(n, HussCue.photo, 12))
    shot.catHidden = true
    shot.camera = Camera(
        x: 236, zoom: 1.5 + 0.06 * hussU(n, HussCue.photo, HussCue.jump) + punch(t, at, 0.2), middle: 560)
    shot.flash = flash(t, at, 0.45, decay: 22)
    shot.shake = shake(t, at, 14)
    shot.draw(.desktop) { ctx in
        hussDesk(ctx)
        ctx.translateBy(x: origin.x, y: origin.y)
        ctx.scaleBy(x: scale, y: scale)
        window.draw(ctx: ctx) { drawImage(hussPhoto, in: window.inside, ctx: ctx) }
    }
}

/// He jumps on the listing, too far, scrabbles back and sits. The cursor shoves him and only the window moves, until
/// a huss brings it down.
func hussOnListing(_ n: Int, t: Double, into shot: inout Shot) {
    typealias Cue = HussCue
    var listing = HussListing(hasPhoto: true)
    let up = listing.origin.y
    let u = hussU(n, Cue.jump, Cue.overshot)
    var at = thrown(CGPoint(x: 20, y: 690), CGPoint(x: 268, y: up), u, height: 70)
    var pose = Pose(animation: "leap")
    if n >= Cue.overshot {
        // Over the end, legs going, making slow progress.
        at = CGPoint(x: lerp(268, hussHome, easeInOut(hussU(n, Cue.overshot + 3, Cue.settled))), y: up)
        pose = Pose(animation: "run", frame: n / 2 % 2, flipped: true)
    }
    if n >= Cue.settled { pose = Pose(eyes: hussStare, mouth: hussMouth(n)) }

    // Each shove tips the window further, and it does not come all the way back.
    var tilt = 0.0
    for (i, shove) in Cue.shoves.enumerated() where n >= shove {
        tilt = lerp([0, 0.045, 0.085][i], [0.045, 0.085, 0.13][i], easeOutBack(hussU(n, shove, shove + 5)))
    }
    let fall = hussU(n, Cue.drop, Cue.landed)
    let down = ground - HussListing.size.height * HussListing.scale
    listing.origin.y = lerp(up, down, fall * fall)
    if n >= Cue.drop { at.y = listing.origin.y }
    tilt *= 1 - fall
    if n >= Cue.landed { listing.origin.y -= abs(hussJolt(n, Cue.landed, 7)) }

    shot.catHidden = true
    shot.camera = Camera(x: 236, zoom: 1.5, below: 90, middle: lerp(hussOnTop.middle!, 640, fall * fall))
    shot.shake = shake(t, Cue.f(Cue.landed), 26) + shake(t, Cue.f(Cue.overshot), 8)
    // The window turns about its bottom left corner, and he goes with it.
    let pivot = CGPoint(x: listing.origin.x, y: listing.origin.y + HussListing.size.height * HussListing.scale)
    if n >= Cue.landed {
        for x in [140.0, 330] {
            shot.add(Puffs(at: CGPoint(x: x, y: ground), age: Cue.f(n - Cue.landed), direction: x < 200 ? -1 : 1))
        }
    }
    shot.draw(.desktop) { [listing, at, pose, tilt] ctx in
        hussDesk(ctx)
        ctx.saveGState()
        ctx.translateBy(x: pivot.x, y: pivot.y)
        ctx.rotate(by: -tilt)
        ctx.translateBy(x: -pivot.x, y: -pivot.y)
        listing.draw(ctx: ctx)
        drawBenjie(x: at.x, y: at.y, pose: pose, t: t, ctx: ctx)
        ctx.restoreGState()
    }
    // The cursor comes in from the right and shoves his side.
    if n >= Cue.shoves[0] - 8 && n < Cue.landed {
        let push = Cue.shoves.map { shove in
            n >= shove - 3 ? sin(.pi * hussU(n, shove - 3, shove + 4)) : 0
        }.max()!
        shot.cursor = CGPoint(
            x: ramp(Double(n), 135, 141, 380, 306) - 22 * push, y: up - 52 - 4 * push)
        shot.cursorPress = push > 0.5 ? 1 : 0
    }
}

/// He wobbles off along the Dock, looking at the viewer, into the edge of the screen, and keeps walking.
func hussWalk(_ n: Int, t: Double, into shot: inout Shot) {
    typealias Cue = HussCue
    /// How much of the Mac's bezel shows to the left of the screen.
    let bezel = 46.0
    let u = hussU(n, Cue.walk, Cue.bonk)
    let weave = u * .pi * 5
    let walking = n < Cue.bonk
    // His nose is on the edge when his frame is this far left.
    let edge = bezel - 3
    let x = lerp(230, edge, u) + (walking ? 16 * sin(weave * 1.0) * (1 - u) : 0)
    let y = ground + 14 + 20 * sin(weave) * (1 - 0.4 * u)
    let bump = n >= Cue.bonk ? 7 * exp(-Double(n - Cue.bonk) / 2.5) * (n == Cue.bonk ? 0 : 1) : 0
    let still = n >= Cue.bonk + 12
    shot.catHidden = true
    // Low feet leave the Dock in view, and his face to the left of TikTok's buttons.
    shot.camera = Camera(x: lerp(210, 100, easeInOut(u)), zoom: 1.9, feet: 1180, below: 200)
    shot.shake = shake(t, Cue.f(Cue.bonk), 22)
    shot.draw(.desktop) { ctx in
        // The screen, moved right to show its bezel.
        ctx.saveGState()
        ctx.translateBy(x: bezel, y: 0)
        ctx.interpolationQuality = .high
        drawImage(
            desktop, in: CGRect(x: 0, y: 0, width: Double(desktop.width) / 2, height: Double(desktop.height) / 2),
            ctx: ctx)
        hussDesk(ctx)
        ctx.restoreGState()
        ctx.setFillColor(CGColor(gray: 0.07, alpha: 1))
        ctx.fill(CGRect(x: -10, y: 0, width: bezel + 10, height: 1300))
        ctx.setFillColor(CGColor(gray: 0.3, alpha: 1))
        ctx.fill(CGRect(x: bezel - 1.5, y: 0, width: 1.5, height: MacDock.screenBottom))
        drawBenjie(
            x: x + bump, y: y, angle: walking ? 0.13 * cos(weave) : 0,
            pose: Pose(animation: "walk", frame: still ? 1 : n / 3 % 4, flipped: true), t: t, ctx: ctx)
    }
}

/// 3 husses, each closer.
func hussFaces(_ n: Int, into shot: inout Shot) {
    let i = HussCue.husses[3...5].lastIndex { n >= $0 }! - 3
    let hit = HussCue.f(HussCue.husses[3 + i])
    let t = HussCue.f(n)
    let zoom = [3.6, 5, 7][i]
    shot.camera = Camera(x: hussHome + 65, zoom: zoom + punch(t, hit, 0.35), middle: ground - 68)
    shot.shake = shake(t, hit, [26, 34, 44][i])
    // Up a pixel while he husses, for the effort.
    shot.pose.lift = shot.pose.mouth == nil ? 0 : 1
    var listing = HussListing(origin: CGPoint(x: 120, y: 480), hasPhoto: true)
    listing.origin.y += hussJolt(n, HussCue.husses[3 + i], 14)
    listing.origin.x += hussJolt(n, HussCue.husses[3 + i], 8)
    shot.draw(.desktop) { [listing] ctx in
        hussDesk(ctx)
        listing.draw(ctx: ctx)
    }
}

/// The cursor slides him a full bowl. He trots to it, and past it.
func hussBowl(_ n: Int, into shot: inout Shot) {
    typealias Cue = HussCue
    let slid = easeOut(hussU(n, Cue.bowlSlide, Cue.bowlSlide + 11))
    // Once he has gone, one hopeful nudge after him.
    let nudge = 12 * easeOut(hussU(n, 316, 321))
    let bowl = lerp(450, 262, slid) + nudge
    let u = hussU(n, Cue.trot, Cue.cable - 3)
    shot.catX = lerp(74, 420, u * u * 0.35 + u * 0.65)
    shot.pose = Pose(eyes: n < Cue.bowlSlide + 5 ? hussStare : .gaze(1, 1))
    if u > 0 { shot.pose = Pose(animation: "walk", frame: n / 2 % 4) }
    shot.cursor = CGPoint(x: bowl + 40, y: ground - 24)
    shot.cursorPress = 1
    let listing = HussListing(hasPhoto: true)
    shot.draw(.desktop) { ctx in
        hussDesk(ctx)
        listing.draw(ctx: ctx)
        drawHussBowl(x: bowl, ctx: ctx)
    }
}

/// Where the cable goes through his mouth, for a cat at `x`.
func hussBiteAt(_ x: Double, lift: Double = 0) -> CGPoint { CGPoint(x: x + 64, y: ground - 128 + 70 - lift * 4) }

/// Chewing, a bite every `every` frames from `from`: his mouth, and his head going down on each bite.
func hussChew(_ n: Int, from: Int, every: Int, into shot: inout Shot) -> Double {
    let open = n >= from && (n - from) % every < every / 2
    shot.pose.mouth = open ? "open" : nil
    shot.pose.lift = open ? 1 : 0
    return open ? 1 : 0
}

/// He has the Mac's charging cable in his mouth.
func hussCable(_ n: Int, into shot: inout Shot) {
    let lift = hussChew(n, from: HussCue.chew, every: 6, into: &shot)
    let battery = HussBattery(percent: 2, charging: true)
    let mouth = hussBiteAt(shot.catX, lift: lift)
    let tug = lift * 5
    shot.camera.zoom += 0.06 * hussU(n, HussCue.cable, HussCue.post)
    shot.draw(.desktop) { ctx in
        hussDesk(ctx)
        battery.draw(ctx: ctx)
    }
    shot.draw(.front) { ctx in
        let s = battery.socket
        drawHussCable(
            [
                CGPoint(x: s.x, y: s.y + 10), CGPoint(x: s.x + 34, y: s.y + 28),
                CGPoint(x: s.x + 72 - tug, y: s.y + 74),
                CGPoint(x: mouth.x + 30, y: mouth.y + 5), mouth, CGPoint(x: mouth.x - 30, y: mouth.y + 5),
                CGPoint(x: mouth.x - 78 + tug, y: ground - 14), CGPoint(x: mouth.x - 190, y: ground - 6),
            ], ctx: ctx)
        drawHussPlug(at: s, ctx: ctx)
    }
}

/// He chews harder while the cursor posts the listing beside him.
func hussPost(_ n: Int, into shot: inout Shot) {
    typealias Cue = HussCue
    shot.catX = 106
    let lift = hussChew(n, from: Cue.post, every: 4, into: &shot)
    var listing = HussListing(origin: CGPoint(x: 122, y: 484), hasPhoto: true)
    if n >= Cue.posted { listing.posting = Cue.f(n - Cue.posted) }
    shot.camera = Camera(x: 246, zoom: 1.7 + 0.06 * hussU(n, Cue.post, Cue.bite), feet: 1330, below: 90)
    let button = listing.place(HussListing.button.midX, HussListing.button.maxY - 5)
    let from = CGPoint(x: 330, y: 740)
    shot.cursor = lerp(from, button, easeInOut(hussU(n, Cue.post + 2, Cue.posted - 3)))
    clicks([Cue.f(Cue.posted)], at: button, Cue.f(n), into: &shot)
    let mouth = hussBiteAt(shot.catX, lift: lift)
    shot.draw(.desktop) { [listing] ctx in
        hussDesk(ctx)
        listing.draw(ctx: ctx)
    }
    shot.draw(.front) { ctx in
        drawHussCable(
            [
                CGPoint(x: 420, y: ground - 10), CGPoint(x: 290, y: ground - 8),
                CGPoint(x: mouth.x + 62, y: ground - 30),
                CGPoint(x: mouth.x + 28, y: mouth.y + 6), mouth, CGPoint(x: mouth.x - 28, y: mouth.y + 6),
                CGPoint(x: mouth.x - 60, y: ground - 20), CGPoint(x: mouth.x - 170, y: ground - 8),
            ], ctx: ctx)
    }
}

/// Through the cable, with sparks. The ends spring away from him.
func hussBite(_ n: Int, into shot: inout Shot) {
    let since = Double(n - HussCue.bite)
    let t = HussCue.f(n)
    let hit = HussCue.f(HussCue.bite)
    shot.pose.lift = shot.pose.mouth == nil ? 0 : 1
    shot.camera = Camera(x: hussHome + 66, zoom: 2.9 + punch(t, hit, 0.35), middle: ground - 66)
    shot.shake = shake(t, hit, 34)
    shot.flash = flash(t, hit, 0.55, decay: 18)
    let mouth = hussBiteAt(hussHome)
    let away = 16 + 20 * easeOut(clamp01(since / 5))
    let whip = wobble(since / 30, size: 26, decay: 5, speed: 30)
    shot.draw(.desktop) { ctx in hussDesk(ctx) }
    shot.draw(.front) { ctx in
        for side in [-1.0, 1.0] {
            let end = CGPoint(x: mouth.x + side * away * 1.4, y: mouth.y - 6 - whip * side + away * 0.4)
            drawHussCable(
                [
                    end, CGPoint(x: end.x + side * 24, y: end.y + 20), CGPoint(x: end.x + side * 60, y: ground - 16),
                    CGPoint(x: end.x + side * 160, y: ground - 8),
                ], ctx: ctx)
            // The bare copper.
            ctx.setFillColor(hexColour(0xE8893A))
            ctx.fill(CGRect(x: end.x - side * 5 - 3, y: end.y - 3, width: 6, height: 6))
            if n % 3 != 0 { drawHussSparks(at: end, age: since, ctx: ctx) }
        }
        drawHussSparks(at: mouth, age: since, ctx: ctx)
    }
}

/// 1%, and nothing else.
func hussOnePercent(_ n: Int, into shot: inout Shot) {
    let t = HussCue.f(n)
    let hit = HussCue.f(HussCue.onePercent)
    var battery = HussBattery(percent: 1, charging: false)
    let middle = CGPoint(
        x: battery.origin.x + HussBattery.size.width / 2 * battery.scale,
        y: battery.origin.y + HussBattery.size.height / 2 * battery.scale)
    battery.origin.y += hussJolt(n, HussCue.onePercent, 8)
    shot.catHidden = true
    shot.camera = Camera(x: middle.x + 6, zoom: 1.85 + punch(t, hit, 0.25), middle: middle.y + 42)
    shot.shake = shake(t, hit, 26)
    shot.draw(.desktop) { [battery] ctx in
        hussDesk(ctx)
        battery.draw(ctx: ctx)
    }
}

/// The Mac is dead. Only his eyes are left. They jump on the huss, then blink once.
func hussDead(_ n: Int, t: Double, into shot: inout Shot) {
    let since = n - HussCue.dead
    shot.catHidden = true
    shot.camera = Camera(x: hussHome + 66, zoom: 3.3, middle: ground - 74)
    let at = shot
    shot.draw(.screen) { ctx in
        ctx.setFillColor(CGColor(gray: 0, alpha: 1))
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        guard since != 10 && since != 11 else { return }
        let corner = onScreen(CGPoint(x: hussHome, y: ground - 128), shot: at, t: 0, screen: screen)
        let k = cameraView(at, t: 0, screen: screen).scale
        ctx.translateBy(x: corner.x, y: corner.y - (since < 5 ? spritePixel * k : 0))
        ctx.scaleBy(x: k, y: k)
        for x in [9.0, 18.0] {
            ctx.saveGState()
            ctx.setShadow(offset: .zero, blur: 70, color: hexColour(0x7CFF6B, alpha: 0.9))
            drawSprite("cat-eyes-open-middle-middle", x: x * spritePixel, y: 10 * spritePixel, ctx: ctx)
            ctx.restoreGState()
        }
    }
}

#endif

#if SOUND

extension Effects {
    /// Short, soft sounds that leave room for the voice, and nothing much on a huss, which has its own crack.
    func huss() {
        typealias Cue = HussCue
        let f = Cue.f
        for (i, at) in Cue.framings.enumerated() {
            whoosh(f(at), length: 0.28, gain: 0.12)
            tick(f(at + 9), gain: 0.2)
            if i < 2 { pop(f(Cue.hops[i]), 0.6) }
            tick(f(Cue.hops[i] + 7), gain: 0.3)
        }
        click(f(Cue.shutter))
        // The shutter.
        tick(f(Cue.photo), gain: 0.5)
        tick(f(Cue.photo + 2), gain: 0.35)
        whoosh(f(Cue.jump), length: 0.35, gain: 0.25)
        hussThump(f(Cue.overshot), 0.4)
        for n in stride(from: Cue.overshot + 2, to: Cue.settled, by: 2) { tick(f(n), gain: 0.25) }
        for shove in Cue.shoves { hussThump(f(shove), 0.35) }
        hussThump(f(Cue.landed), 1)
        for n in stride(from: Cue.walk, to: Cue.bonk + 12, by: 6) { tick(f(n), gain: 0.16) }
        alertBonk(f(Cue.bonk), 60, gain: 0.7)
        whoosh(f(Cue.bowlSlide), length: 0.36, gain: 0.25)
        blip(f(Cue.bowlSlide + 11), 91, gain: 0.08)
        for n in stride(from: Cue.trot, to: Cue.cable - 6, by: 4) { tick(f(n), gain: 0.16) }
        for n in stride(from: Cue.chew, to: Cue.post, by: 6) { tick(f(n), gain: 0.3) }
        for n in stride(from: Cue.post, to: Cue.bite, by: 4) { tick(f(n), gain: 0.42) }
        click(f(Cue.posted))
        // Sparks.
        for i in 0..<9 { tick(f(Cue.bite) + 0.02 + 0.03 * Double(i), gain: 0.5 - 0.04 * Double(i)) }
        // The Mac dying: a short fall, over before the end so nothing is cut off.
        track.add(
            at: f(Cue.dead), length: 0.35, gain: 0.35, glide(from: 420, to: 45, over: 0.3) >>> { $0 * exp(-$1 * 9) })
    }

    /// A soft body landing.
    func hussThump(_ at: Double, _ gain: Double) {
        track.add(at: at, length: 0.25, gain: gain, glide(from: 130, to: 45, over: 0.2) >>> { $0 * exp(-$1 * 15) })
    }
}

#endif
