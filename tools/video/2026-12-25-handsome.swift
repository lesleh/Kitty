// The handsome video, made 2026-12-25. Benjie answers an advert for someone tall, dark and handsome. He is under 40
// pixels tall, he is extremely ginger, and Catman turns up for "dark" and gets shoved out of the shot. It is cut to a
// TikTok sound that is added in TikTok's editor at post time, so its own audio is only our sound effects. Every cue
// is measured from that sound, and the video is as long as one pass of it.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
import CoreText
#endif

/// Benjie, who is not tall or dark.
struct HandsomeVideo: Video {
    let name = "handsome"
    let length = HandsomeCue.length
    #if PICTURE
    func scene(_ t: Double) -> Shot { handsomeScene(t) }
    var captions: [(Double, String)] { handsomeCaptionLines }
    var pixelCaptions: PixelCaptions? { handsomePixelCaptions }
    #endif
    #if SOUND
    /// No music: the TikTok sound is added in TikTok's editor, and these play under it.
    func addEffects(to effects: Effects) { effects.handsomeEffects() }
    #endif
}

/// Every cue, in seconds: where each phrase of the sound starts, and what happens in the gaps between them.
enum HandsomeCue {
    /// A little over the sound's 502 frames at 30 fps, so the frame count rounds down to them.
    static let length = 16.7343

    static let cameIn = 2.24
    static let under = 3.04
    static let pixels = 3.44
    static let asked = 4.10
    static let lands = 4.36
    static let dark = 5.10
    static let runIn = 5.50
    static let shove = 5.90
    static let tend = 6.52
    static let sunburn = 7.20
    static let aLot = 7.82
    static let asFor = 8.40
    static let handsome = 8.84
    static let well = 9.26
    static let blink = 10.2
    static let cantHelp = 10.83
    static let tips = 11.95
    static let hitsFloor = 12.62
    static let makeOfIt = 12.95
    static let plop = 13.40
    static let knead = 14.10
    static let whatYou = 15.33
    static let will = 15.81
}

#if PICTURE

// MARK: - Cameras

let handsomeFace = home + faceOffset.x
/// A frame full of cat, pushing in a little.
func handsomeHero(_ t: Double) -> Camera {
    Camera(x: handsomeFace + 4, zoom: ramp(t, 0, HandsomeCue.under, 3.3, 3.75, { $0 }), middle: ground - 66)
}

// MARK: - The whole desktop

/// The display, in screen points: the 9:16 screenshot widened to a real desktop's shape.
let handsomeDisplay = CGRect(x: -600, y: 0, width: 1440, height: 842)

/// The wallpaper across the whole display. The screenshot is only its bottom-left corner, so copies of it, mirrored
/// where they meet, fill the rest. The mirrored Dock is painted out, and the real one gets a left end.
let handsomeWallpaper: CGImage = {
    let s = pixelsPerPoint
    let c = CGContext(
        data: nil, width: Int(handsomeDisplay.width * s), height: Int(handsomeDisplay.height * s), bitsPerComponent: 8,
        bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x: 0, y: handsomeDisplay.height * s)
    c.scaleBy(x: s, y: -s)
    c.translateBy(x: -handsomeDisplay.minX, y: 0)
    let w = Double(desktop.width) / s
    let h = Double(desktop.height) / s
    for tile in -2...1 {
        drawImage(
            desktop, in: CGRect(x: Double(tile) * w, y: 0, width: w, height: h), flipped: tile % 2 != 0, ctx: c)
    }
    // Water from just above the mirrored Dock, flipped down over it so the edge matches.
    let dockTop = ground - 6
    let depth = h - dockTop
    if let water = desktop.cropping(to: CGRect(x: 0, y: (dockTop - depth) * s, width: w * s, height: depth * s)) {
        c.saveGState()
        c.translateBy(x: 0, y: dockTop + depth)
        c.scaleBy(x: 1, y: -1)
        drawImage(water, in: CGRect(x: -w, y: 0, width: w, height: depth), flipped: true, ctx: c)
        c.restoreGState()
    }
    // The Dock's right end, mirrored onto its left.
    let cap = 18.0
    let right = Double(dockFrame.maxX)
    if let end = desktop.cropping(
        to: CGRect(x: (right - cap) * s, y: ground * s, width: cap * s, height: dockFrame.height * s))
    {
        let glass = CGRect(x: -cap, y: ground, width: right + cap, height: dockFrame.height)
        c.saveGState()
        c.addPath(CGPath(roundedRect: glass, cornerWidth: 20, cornerHeight: 20, transform: nil))
        c.clip()
        drawImage(end, in: CGRect(x: -cap, y: ground, width: cap + 1, height: dockFrame.height), flipped: true, ctx: c)
        c.restoreGState()
    }
    // A menu bar.
    c.setFillColor(CGColor(gray: 1, alpha: 0.28))
    c.fill(CGRect(x: handsomeDisplay.minX, y: 0, width: handsomeDisplay.width, height: 25))
    c.setFillColor(CGColor(gray: 0.1, alpha: 0.75))
    var x = handsomeDisplay.minX + 18
    for word in [12.0, 44, 26, 28, 32, 48, 30] {
        c.fill(CGRect(x: x, y: 9, width: word, height: 7))
        x += word + 18
    }
    x = handsomeDisplay.maxX - 18
    for word in [74.0, 16, 18, 22] {
        x -= word
        c.fill(CGRect(x: x, y: 9, width: word, height: 7))
        x -= 16
    }
    return c.makeImage()!
}()

/// The display on a desk in a dark room, with Benjie on its Dock at his real size, and a ruler to prove it.
func drawHandsomeRoom(_ t: Double, ctx: CGContext) {
    let cue = HandsomeCue.self
    let u = easeOut(clamp01((t - cue.under) / 0.34))
    let near = width / screen.width * 3.75
    let far = ramp(t, cue.under + 0.34, cue.asked, 0.69, 0.71, { $0 })
    // Even steps of zoom, not of size, so the pull back is steady.
    let scale = near * pow(far / near, u)
    let centre = lerp(
        CGPoint(x: handsomeFace + 4, y: ground - 66), CGPoint(x: handsomeDisplay.midX, y: handsomeDisplay.midY - 40),
        (1 / scale - 1 / near) / (1 / far - 1 / near))
    let full = CGRect(x: 0, y: 0, width: width, height: height)
    ctx.setFillColor(CGColor(srgbRed: 0.13, green: 0.12, blue: 0.17, alpha: 1))
    ctx.fill(full)
    ctx.saveGState()
    applyCamera((scale, centre), ctx: ctx)
    let d = handsomeDisplay
    // The light off the screen on the wall, then the desk.
    let glow = CGGradient(
        colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
        colors: [
            CGColor(srgbRed: 0.35, green: 0.55, blue: 0.62, alpha: 0.55),
            CGColor(srgbRed: 0.35, green: 0.55, blue: 0.62, alpha: 0),
        ] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(
        glow, startCenter: CGPoint(x: d.midX, y: d.midY), startRadius: 200,
        endCenter: CGPoint(x: d.midX, y: d.midY), endRadius: 1300, options: [])
    let desk = d.maxY + 290
    ctx.setFillColor(CGColor(srgbRed: 0.36, green: 0.24, blue: 0.19, alpha: 1))
    ctx.fill(CGRect(x: -2500, y: desk, width: 5500, height: 2500))
    ctx.setFillColor(CGColor(srgbRed: 0.48, green: 0.33, blue: 0.25, alpha: 1))
    ctx.fill(CGRect(x: -2500, y: desk, width: 5500, height: 14))
    // The stand, the case and the screen.
    ctx.setFillColor(CGColor(gray: 0.62, alpha: 1))
    ctx.fill(CGRect(x: d.midX - 120, y: d.maxY, width: 240, height: 280))
    ctx.setFillColor(CGColor(gray: 0.74, alpha: 1))
    ctx.fill(CGRect(x: d.midX - 210, y: desk - 14, width: 420, height: 24))
    ctx.setFillColor(CGColor(gray: 0.05, alpha: 1))
    ctx.addPath(CGPath(roundedRect: d.insetBy(dx: -24, dy: -24), cornerWidth: 26, cornerHeight: 26, transform: nil))
    ctx.fillPath()
    ctx.interpolationQuality = .high
    drawImage(handsomeWallpaper, in: d, ctx: ctx)
    drawCat(coat: .ginger, catX: home, pose: handsomeProud(t), t: t, ctx: ctx)
    if t >= cue.pixels { drawHandsomeRuler(age: t - cue.pixels, ctx: ctx) }
    ctx.restoreGState()
}

/// A ruler 40 sprite pixels tall beside him, with a mark every 5. He does not reach the top of it.
func drawHandsomeRuler(age: Double, ctx: CGContext) {
    let p = spritePixel
    let grown = easeOutBack(clamp01(age / 0.18))
    let x = home + 33 * p
    let tall = 40 * p * grown
    for (colour, grow) in [(pixelPlum, 4.0), (pixelCream, 0.0)] {
        ctx.setFillColor(colour)
        ctx.fill(CGRect(x: x, y: ground - tall, width: 8, height: tall).insetBy(dx: -grow, dy: -grow))
        for mark in 0...8 where Double(mark) * 5 * p <= tall + 0.01 {
            let long = mark % 2 == 0 ? 34.0 : 20.0
            ctx.fill(
                CGRect(x: x, y: ground - Double(mark) * 5 * p, width: long, height: 6).insetBy(dx: -grow, dy: -grow))
        }
    }
    guard age > 0.1 else { return }
    let at = CGPoint(x: x + 52, y: ground - 40 * p - 18)
    for dx in [-1.0, 0, 1] {
        for dy in [-1.0, 0, 1] {
            drawPixelText(
                "40", at: CGPoint(x: at.x + dx * 8, y: at.y + dy * 8), px: 8, colour: pixelPlum, ctx: ctx)
        }
    }
    drawPixelText("40", at: at, px: 8, colour: pixelCream, ctx: ctx)
}

// MARK: - Catman

/// Catman in his cape, with his cat frame's left edge at `x` and his feet `lift` points up, turned by `turn`.
func drawHandsomeCatman(x: Double, lift: Double, turn: Double, t: Double, ctx: CGContext) {
    let p = spritePixel
    let left = x - 16 * p
    let top = ground - 44 * p - lift
    ctx.saveGState()
    if lift < 1 {
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.25))
        ctx.fill(CGRect(x: x + 4 * p, y: ground - p, width: 25 * p, height: p))
    }
    ctx.translateBy(x: x + 16 * p, y: ground - lift - 14 * p)
    ctx.rotate(by: turn)
    ctx.translateBy(x: -(x + 16 * p), y: -(ground - lift - 14 * p))
    drawSprite("catman-cape-front-\(Int(t * 7) % 4)", x: left, y: top, ctx: ctx)
    drawSprite("catman-sit-lit", x: left, y: top, ctx: ctx)
    ctx.restoreGState()
}

// MARK: - The window he sits on

let handsomeWindow = CGRect(x: 82, y: 424, width: 460, height: 322)
/// Where he lands, in points down the desktop: on the line being typed.
let handsomeSeat = 690.0
let handsomeLetter = [
    "Hi all,", "", "The report is nearly finished.", "I just need to write one more",
]
let handsomeTyped = "line, which is that we sho"

/// A line of the letter, with its baseline at `y`.
func drawHandsomeText(_ text: String, x: Double, y: Double, ctx: CGContext) -> Double {
    let line = CTLineCreateWithAttributedString(
        NSAttributedString(
            string: text,
            attributes: [
                .font: NSFont.systemFont(ofSize: 19),
                NSAttributedString.Key(kCTForegroundColorAttributeName as String): CGColor(gray: 0.15, alpha: 1),
            ]))
    drawLine(line, at: CGPoint(x: x, y: y), ctx: ctx)
    return CTLineGetTypographicBounds(line, nil, nil, nil)
}

/// A document being typed into, until a cat lands on it. Then the typing is his.
func drawHandsomeWindow(_ t: Double, ctx: CGContext) {
    let cue = HandsomeCue.self
    let r = handsomeWindow
    let body = CGPath(roundedRect: r, cornerWidth: 11, cornerHeight: 11, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: 30), blur: 60, color: CGColor(gray: 0, alpha: 0.5))
    ctx.addPath(body)
    ctx.setFillColor(CGColor(gray: 0.99, alpha: 1))
    ctx.fillPath()
    ctx.restoreGState()
    ctx.saveGState()
    ctx.addPath(body)
    ctx.clip()
    ctx.setFillColor(CGColor(gray: 0.91, alpha: 1))
    ctx.fill(CGRect(x: r.minX, y: r.minY, width: r.width, height: 30))
    for (i, (red, green, blue)) in [(1.0, 0.37, 0.34), (1.0, 0.74, 0.18), (0.16, 0.79, 0.25)].enumerated() {
        ctx.setFillColor(CGColor(srgbRed: red, green: green, blue: blue, alpha: 1))
        ctx.fillEllipse(in: CGRect(x: r.minX + 13 + Double(i) * 19, y: r.minY + 9, width: 12, height: 12))
    }
    let left = r.minX + 18
    var y = r.minY + 58
    for text in handsomeLetter {
        _ = drawHandsomeText(text, x: left, y: y, ctx: ctx)
        y += text.isEmpty ? 12 : 25
    }
    let typing = Int(clamp01((t - cue.makeOfIt + 0.9) / (cue.plop - cue.makeOfIt + 0.9)) * Double(handsomeTyped.count))
    var text = String(handsomeTyped.prefix(typing))
    if t >= cue.plop { text += String(repeating: "g", count: min(9, Int((t - cue.plop) * 14))) }
    // Two more lines of it once he starts on the keys.
    let extra = max(0, Int((t - cue.knead) * 22))
    let end = drawHandsomeText(text, x: left, y: y, ctx: ctx)
    if extra > 0 {
        _ = drawHandsomeText(String(repeating: "g", count: min(24, extra)), x: left, y: y + 25, ctx: ctx)
    } else if t < cue.plop || Int(t * 2.5) % 2 == 0 {
        ctx.setFillColor(CGColor(srgbRed: 0.1, green: 0.45, blue: 1, alpha: 1))
        ctx.fill(CGRect(x: left + end + 2, y: y - 17, width: 2.5, height: 22))
    }
    ctx.restoreGState()
}

// MARK: - The scene

/// Benjie in the first shot and on the big desktop, sitting up as tall as he goes.
func handsomeProud(_ t: Double) -> Pose {
    let cue = HandsomeCue.self
    var eyes = Eyes.gaze(1, -1)
    if t > 1.5 && t < 1.62 { eyes = .named("closed") }
    if t >= 1.62 { eyes = .gaze(0, 0) }
    if t >= cue.pixels { eyes = .named("fed-up") }
    return Pose(animation: "sit", frame: t < cue.under && Int(t * 2) % 4 == 1 ? 1 : 0, eyes: eyes)
}

/// Catman's shot: he drops in, broods, and is shoved out by a cat half his height.
func handsomeDarkShot(_ t: Double) -> Shot {
    let cue = HandsomeCue.self
    var shot = Shot()
    shot.camera = Camera(
        x: handsomeFace, zoom: ramp(t, cue.lands, cue.runIn, 1.9, 2.25, { $0 }), feet: 1240, below: 130)
    if t >= cue.runIn { shot.camera.zoom = ramp(t, cue.runIn, cue.runIn + 0.25, 2.25, 1.75) }
    shot.shake = shake(t, cue.lands, 14) + shake(t, cue.shove, 24)
    shot.flash = flash(t, cue.dark, 0.75, decay: 9)
    // The light goes as he arrives and comes back the moment he leaves. Only the desktop darkens, so he stands out.
    let dim = t < cue.shove ? ramp(t, cue.asked - 0.01, cue.asked + 0.12, 0.3, 0.78)
        : ramp(t, cue.shove, cue.shove + 0.12, 0.78, 0)
    shot.draw(.desktop) { ctx in
        ctx.setFillColor(CGColor(srgbRed: 0.03, green: 0.04, blue: 0.15, alpha: dim))
        ctx.fill(CGRect(x: -400, y: -400, width: 1600, height: 1800))
    }
    if t < cue.shove {
        let u = clamp01((t - cue.asked) / (cue.lands - cue.asked))
        shot.draw(.cats) { ctx in
            drawHandsomeCatman(x: home, lift: 420 * (1 - u * u), turn: 0, t: t, ctx: ctx)
        }
    } else {
        let u = t - cue.shove
        shot.draw(.front) { ctx in
            drawHandsomeCatman(
                x: home + 760 * u, lift: 1 + 620 * u - 700 * u * u, turn: 11 * u, t: t, ctx: ctx)
        }
    }
    for (at, x) in [(cue.lands, home + 30), (cue.lands, home + 96), (cue.shove, home + 20)] where t >= at {
        shot.add(Dust(at: CGPoint(x: x, y: ground), age: t - at, seed: Int(x)))
    }
    // Benjie, from the left at a run.
    let reach = home - 82
    if t < cue.runIn {
        shot.catHidden = true
    } else if t < cue.shove - 0.06 {
        shot.catX = ramp(t, cue.runIn, cue.shove - 0.06, -140, reach, { $0 })
        shot.pose = Pose(animation: "run", frame: Int(t * 14) % 2)
    } else if t < cue.shove + 0.22 {
        shot.catX = reach
        shot.pose = Pose(animation: "swat-right", frame: t < cue.shove ? 1 : 2)
    } else {
        shot.catX = reach
        shot.pose = Pose(animation: "sit", eyes: .named("happy"))
    }
    return shot
}

/// The sunburn: him alone, in sunglasses, going from ginger to very ginger.
func handsomeSunShot(_ t: Double) -> Shot {
    let cue = HandsomeCue.self
    var shot = Shot()
    shot.catHidden = true
    shot.camera = Camera(
        x: handsomeFace + 8, zoom: 2.7 + punch(t, cue.sunburn, 0.18), middle: ground - 82)
    let heat = ramp(t, cue.sunburn, cue.asFor - 0.1, 0, 1, { $0 })
    let p = spritePixel
    shot.draw(.cats) { ctx in
        ctx.saveGState()
        ctx.beginTransparencyLayer(auxiliaryInfo: nil)
        drawCat(
            coat: .ginger, catX: home, pose: Pose(animation: "sit", eyes: t < cue.sunburn ? .gaze(0, -1) : .gaze(0, 0)),
            t: t, ctx: ctx)
        ctx.setBlendMode(.sourceAtop)
        ctx.setFillColor(CGColor(srgbRed: 1, green: 0.16, blue: 0.05, alpha: 0.5 * heat))
        ctx.fill(CGRect(x: home, y: ground - 32 * p, width: 32 * p, height: 31 * p))
        ctx.endTransparencyLayer()
        ctx.restoreGState()
        // The glasses fall onto his nose on the word.
        let fall = clamp01((t - cue.sunburn + 0.2) / 0.2)
        if fall > 0 {
            let up = ((1 - fall * fall) * 34).rounded() + bounce(t - cue.sunburn, size: 2, decay: 9, speed: 16).rounded()
            drawSprite("handsome-glasses", x: home + 6 * p, y: ground - (22 + up) * p, ctx: ctx)
        }
        // Steam off his ears.
        for i in 0..<10 {
            let age = (t - cue.aLot) * 1.5 - Double(i) * 0.09
            guard age > 0, age < 0.7 else { continue }
            let x = home + (i % 2 == 0 ? 8 : 23) * p + (hash(i) * 6 - 3).rounded() * p
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.85 * (1 - age / 0.7)))
            let size = p * (i % 3 == 0 ? 2 : 1)
            ctx.fill(CGRect(x: x, y: ((ground - 29 * p - age * 70) / p).rounded() * p, width: size, height: size))
        }
    }
    // Sun over everything, from the top.
    shot.draw(.screen) { ctx in
        let sun = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB),
            colors: [
                CGColor(srgbRed: 1, green: 0.85, blue: 0.45, alpha: 0.18 + 0.27 * heat),
                CGColor(srgbRed: 1, green: 0.6, blue: 0.2, alpha: 0.12 * heat),
            ] as CFArray, locations: [0, 1])!
        ctx.drawRadialGradient(
            sun, startCenter: CGPoint(x: 80, y: 0), startRadius: 0, endCenter: CGPoint(x: 80, y: 0), endRadius: 1700,
            options: [.drawsAfterEndLocation])
    }
    return shot
}

/// As for handsome: a slow push in, a head tilt, and nothing else at all.
func handsomeTiltShot(_ t: Double) -> Shot {
    let cue = HandsomeCue.self
    var shot = Shot()
    shot.camera = Camera(
        x: handsomeFace + 4, zoom: ramp(t, cue.asFor, cue.cantHelp, 2.5, 3.0, { $0 }), middle: ground - 80)
    shot.pose = Pose(animation: "sit", eyes: t < cue.handsome ? .gaze(1, 0) : .gaze(0, 0))
    if t >= cue.well {
        shot.catHidden = true
        let turn = 14 * easeOutBack(clamp01((t - cue.well) / 0.24)) * .pi / 180
        let squint = t >= cue.blink && t < cue.blink + 0.35
        let p = spritePixel
        let top = ground - 32 * p
        shot.draw(.cats) { ctx in
            // The whole head turns on the neck, in one piece. The body does not move.
            drawSprite("handsome-body", x: home, y: top, ctx: ctx)
            ctx.saveGState()
            ctx.translateBy(x: home + 16 * p, y: top + 18 * p)
            ctx.rotate(by: turn)
            ctx.translateBy(x: -(home + 16 * p), y: -(top + 18 * p))
            drawSprite(squint ? "handsome-head-happy" : "handsome-head-open", x: home, y: top, ctx: ctx)
            ctx.restoreGState()
        }
    }
    return shot
}

/// Can't help you there: he washes at the very end of the Dock, and goes off it.
func handsomeFallShot(_ t: Double) -> Shot {
    let cue = HandsomeCue.self
    let p = spritePixel
    let x = 306 - 27 * p
    var shot = Shot()
    shot.camera = Camera(x: 268, zoom: 1.9, feet: 1180, below: 180)
    shot.shake = shake(t, cue.hitsFloor, 26)
    if t < cue.tips {
        let frames = [0, 1, 0, 1, 2, 3, 2, 3, 2, 1]
        shot.catX = x
        shot.pose = Pose(animation: "groom", frame: frames[Int((t - cue.cantHelp) / 0.11) % frames.count])
        return shot
    }
    shot.catHidden = true
    // Over the edge about his right foot, slowly and then not.
    let since = t - cue.tips
    let over = min(since / 0.32, 1)
    let falling = max(0, since - 0.26)
    let foot = CGPoint(x: x + 27 * p, y: ground)
    shot.draw(.front) { ctx in
        ctx.saveGState()
        ctx.translateBy(x: foot.x + 60 * falling, y: foot.y + 1500 * falling * falling)
        ctx.rotate(by: easeIn(over) * .pi / 2 + falling * 3)
        ctx.translateBy(x: -foot.x, y: -foot.y)
        if since < 0.2 {
            drawSprite("cat-ginger-groom-1", x: x, y: ground - 32 * p, ctx: ctx)
        } else {
            drawCat(
                coat: .ginger, catX: x, pose: Pose(animation: "fall", frame: Int(t * 12) % 2, eyes: .named("hunting")),
                t: t, ctx: ctx)
        }
        ctx.restoreGState()
    }
    return shot
}

/// Make of it what you will: he is back, on the window, and then asleep on it.
func handsomeWindowShot(_ t: Double) -> Shot {
    let cue = HandsomeCue.self
    var shot = Shot()
    shot.catHidden = true
    shot.camera = Camera(x: 236, zoom: ramp(t, cue.plop, HandsomeCue.length, 1.3, 1.45, { $0 }), middle: 530)
    shot.shake = shake(t, cue.plop, 14)
    shot.draw(.desktop) { ctx in drawHandsomeWindow(t, ctx: ctx) }
    let u = clamp01((t - cue.makeOfIt) / (cue.plop - cue.makeOfIt))
    let sits = 180.0
    var pose = Pose(animation: "sit", eyes: .gaze(0, 0))
    var at = CGPoint(x: sits, y: handsomeSeat)
    if t < cue.plop {
        pose = Pose(animation: "leap")
        at = thrown(CGPoint(x: -120, y: 860), CGPoint(x: sits, y: handsomeSeat), u, height: 170)
    } else if t < cue.plop + 0.14 {
        pose = Pose(animation: "crouch")
    } else if t >= cue.knead && t < 14.95 {
        pose = Pose(animation: "knead", frame: Int((t - cue.knead) / 0.17) % 2, eyes: .named("happy"))
    } else if t >= 14.95 && t < cue.whatYou {
        pose.eyes = .named("closed")
        pose.mouth = "yawn"
    } else if t >= cue.whatYou {
        pose = Pose(animation: "sleep", frame: Int((t - cue.whatYou) / 0.7) % 2)
        if t >= cue.will { pose.effects = ["sleep"] }
    }
    shot.draw(.cats) { ctx in
        ctx.saveGState()
        ctx.translateBy(x: 0, y: at.y - ground)
        drawCat(coat: .ginger, catX: at.x, pose: pose, t: t, ctx: ctx)
        ctx.restoreGState()
    }
    return shot
}

func handsomeScene(_ t: Double) -> Shot {
    let cue = HandsomeCue.self
    if t < cue.under {
        var shot = Shot()
        shot.camera = handsomeHero(t)
        shot.pose = handsomeProud(t)
        return shot
    }
    if t < cue.asked {
        var shot = Shot()
        shot.catHidden = true
        shot.draw(.screen) { ctx in drawHandsomeRoom(t, ctx: ctx) }
        return shot
    }
    if t < cue.tend { return handsomeDarkShot(t) }
    if t < cue.asFor { return handsomeSunShot(t) }
    if t < cue.cantHelp { return handsomeTiltShot(t) }
    if t < cue.makeOfIt { return handsomeFallShot(t) }
    return handsomeWindowShot(t)
}

// MARK: - Captions

/// Each phrase comes up as it is sung. The first is all there from frame 0, for the cover.
let handsomeCaptionLines: [(Double, String)] = {
    let cue = HandsomeCue.self
    return [
        (0, "you wanted *tall*"),
        (cue.cameIn, "I came in"),
        (cue.under, "I came in under"),
        (cue.pixels, "I came in under *40 pixels*"),
        (cue.asked, "then you asked for"),
        (cue.dark, "then you asked for *dark*"),
        (cue.shove, ""),
        (cue.tend, "I tend to"),
        (cue.sunburn, "I tend to *sunburn*"),
        (cue.aLot, "I tend to *sunburn*\na lot"),
        (cue.asFor, "as for"),
        (cue.handsome, "as for *handsome*"),
        (cue.well, "as for *handsome*\nwell"),
        (cue.cantHelp, "can't help\nyou there"),
        (cue.tips + 0.45, ""),
        (cue.makeOfIt, "so make of it"),
        (cue.whatYou, "what you"),
        (cue.will, "what you *will*"),
    ]
}()

/// Each lands whole on its own frame, in time with the voice. The kick pulse is for the 120 bpm theme, so it is off.
let handsomePixelCaptions = PixelCaptions(
    handsomeCaptionLines, hits: [(HandsomeCue.lands, false)], impacts: handsomeCaptionLines.map(\.0),
    pulseFrom: HandsomeCue.length + 1, fadeIn: 0)

#endif

#if SOUND

extension Effects {
    /// Low under the song: the pull back, Catman's landing and exit, the glasses, the fall, and the keyboard.
    func handsomeEffects() {
        let cue = HandsomeCue.self
        whoosh(cue.under - 0.02, length: 0.36, gain: 0.3)
        pop(cue.pixels, 1.3)
        thud(cue.lands, gain: 0.8)
        for step in 0..<4 { tick(cue.runIn + Double(step) * 0.09, gain: 0.16) }
        swipe(cue.shove - 0.06)
        thud(cue.shove, gain: 0.7)
        tick(cue.sunburn, gain: 0.5)
        sparkle(cue.sunburn + 0.05)
        hiss(cue.aLot)
        pop(cue.well, 0.8)
        fallWhistle(from: cue.tips + 0.2, to: cue.hitsFloor, start: cue.tips + 0.2, end: cue.hitsFloor)
        thud(cue.hitsFloor, gain: 1)
        for key in 0..<5 { tick(cue.makeOfIt + Double(key) * 0.08, gain: 0.14) }
        thud(cue.plop, gain: 0.6)
        for key in 0..<14 { tick(cue.knead + Double(key) * 0.085, gain: 0.12) }
        purr(cue.whatYou + 0.1)
    }
}

#endif
