// Tag, a remake of the mouse video: a mouse nibbles a crumb at night, and only we can see what is behind him. Benjie
// leaps and misses, then looms over him, and a giant paw comes down to boop him on the head. He only wants to play.

import Foundation

struct TagVideo: Video {
    let name = "tag"
    var length: Double { TagCue.end }
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { tagLines }
    func scene(_ t: Double) -> Shot { tagScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.tag() }
    func musicParts(_ parts: Set<Part>) -> Track { tagScore(parts) }
    #endif
}

enum TagCue {
    static let eyes = 0.4
    static let crouch = 2.0
    static let wide = 3.2
    static let leap = 3.55
    static let over = 4.35
    static let crash = 5.05
    static let crunch = 5.45
    static let shadow = 7.0
    static let loom = 8.1
    static let paw = 9.4
    static let boop = 11.0
    static let light = 11.6
    static let proud = 12.4
    static let turns = 13.7
    static let end = 18.2
}

#if PICTURE
import CoreGraphics
import CoreImage

/// The user shouts at the mouse as if it were a horror film. Nothing is said over the boop.
let tagLines: PixelCaptions = {
    typealias Cue = TagCue
    let lines = [
        (0, "watch out,\n*mouse*"), (Cue.crouch, "mouse.\n*MOVE*"), (Cue.wide, ""),
        (Cue.crash + 0.15, "oh\n*thank god*"), (Cue.shadow, ""),
        (Cue.shadow + 0.3, "no no no.\n*BEHIND YOU*"), (Cue.paw, ""),
        (Cue.paw + 0.15, "I can't *look*"), (Cue.boop - 0.3, ""),
        (Cue.proud + 0.55, "oh. he just\n*wants to play*"),
    ]
    return PixelCaptions(
        lines, hits: [], impacts: [Cue.crouch, Cue.shadow + 0.3], pulseFrom: .infinity,
        places: Dictionary(
            uniqueKeysWithValues: lines.map {
                ($0.0, (top: $0.0 == Cue.crash + 0.15 ? 560.0 : $0.0 == Cue.proud + 0.55 ? 480 : 1290, shift: 0.0))
            }),
        cuts: lines.filter { $0.1.isEmpty }.map(\.0) + [Cue.crouch], slam: 1.2)
}()

/// Draws in Dock points, with 1 sprite pixel to a point and the Dock's top at y = 0.
private struct TagCamera {
    var x: Double
    /// The height in the middle of the frame.
    var up: Double
    var scale: Double
    func apply(_ ctx: CGContext) {
        ctx.translateBy(x: width / 2, y: height / 2)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -x, y: up)
    }
    func at(_ px: Double, _ high: Double) -> CGPoint {
        CGPoint(x: width / 2 + (px - x) * scale, y: height / 2 + (up - high) * scale)
    }
}

private func put(
    _ name: String, _ x: Double, _ up: Double = 0, size: Double = 1, flip: Bool = false, squash: Double = 1,
    _ ctx: CGContext
) {
    let image = sprite(name)
    ctx.saveGState()
    ctx.interpolationQuality = .none
    ctx.setShouldAntialias(false)
    ctx.translateBy(x: x, y: -up)
    ctx.scaleBy(x: flip ? -size : size, y: size * squash)
    drawImage(image, in: CGRect(x: flip ? -39 : -25, y: -60, width: 110, height: 80), ctx: ctx)
    ctx.restoreGState()
}

private func tagMouse(
    _ x: Double, _ up: Double = 0, walking: Double? = nil, flip: Bool = false, squash: Double = 1, _ ctx: CGContext
) {
    if let walking {
        put("tag-mouse-run-\(Int(walking * 9) % 2)", x, up, flip: flip, ctx)
    } else {
        put("tag-mouse", x, up, flip: flip, squash: squash, ctx)
    }
}

private func crumb(_ x: Double, _ up: Double, _ ctx: CGContext) {
    ctx.setShouldAntialias(false)
    for (dx, dy, w, h, hex) in [
        (0.0, 0.0, 4.0, 3.0, 0x6B4420), (1, 1, 3, 3, 0x6B4420), (1, 0, 2, 3, 0xF2C66B), (0.0, 1, 3, 1, 0xFFE3A0),
    ] {
        ctx.setFillColor(hexColour(hex))
        ctx.fill(CGRect(x: x + dx, y: -up - dy - h + 1, width: w, height: h))
    }
}

/// An endless Dock, from the left edge of the frame to `end`.
private func tagDock(_ camera: TagCamera, end: Double = .infinity, _ ctx: CGContext) {
    let half = width / 2 / camera.scale + 60
    let from = camera.x - half
    let to = min(end, camera.x + half)
    guard to > from else { return }
    ctx.saveGState()
    ctx.setShouldAntialias(true)
    ctx.interpolationQuality = .high
    let bar = CGPath(
        roundedRect: CGRect(x: from - 40, y: 0, width: to - from + 40, height: 46), cornerWidth: 12, cornerHeight: 12,
        transform: nil)
    ctx.addPath(bar)
    ctx.setFillColor(hexColour(0x5C7FA8, alpha: 0.55))
    ctx.fillPath()
    ctx.addPath(bar)
    ctx.setStrokeColor(hexColour(0xCFE6FF, alpha: 0.85))
    ctx.setLineWidth(0.7)
    ctx.strokePath()
    let first = Int((from / 33).rounded(.down)) - 1
    let last = Int((to / 33).rounded(.up))
    for i in first...last where Double(i) * 33 + 33 <= end {
        let x = Double(i) * 33 + 16.5
        let size = 30.0
        let rect = CGRect(x: x - size / 2, y: 38 - size, width: size, height: size)
        let app = MacDock.apps[((i % 12) + 12) % 12]
        drawImage(sprite("dock-\(app)"), in: rect, ctx: ctx)
    }
    ctx.restoreGState()
}

private let tagNight = Grade(
    gain: (0.42, 0.55, 0.92), lift: (0, 0.005, 0.03), saturation: 0.75, contrast: 1.12, exposure: -0.4)
private let tagCold = Grade(gain: (0.92, 1, 1.12), lift: (0, 0.004, 0.018), saturation: 0.95, contrast: 1.12)
private let tagWarm = Grade(
    gain: (1.1, 1.0, 0.88), lift: (0.02, 0.01, 0), saturation: 1.08, contrast: 1.04, exposure: 0.05)

/// The night behind everything, far out of focus.
private func tagBack(_ shift: Double, streak: Double = 0, warm: Double = 0) -> CIImage {
    let wide = Double(desktop.width) / pixelsPerPoint
    let high = Double(desktop.height) / pixelsPerPoint
    let plate = filmLayer { c in
        c.interpolationQuality = .high
        let k = 2450 / high
        let x = -(shift * 1.0).truncatingRemainder(dividingBy: 2 * wide * k)
        for i in -2..<4 {
            c.saveGState()
            c.translateBy(x: x + Double(i) * wide * k + (i % 2 == 0 ? 0 : wide * k), y: -150)
            c.scaleBy(x: i % 2 == 0 ? k : -k, y: k)
            drawImage(desktop, in: CGRect(x: 0, y: 0, width: wide, height: high), ctx: c)
            c.restoreGState()
        }
    }
    return graded(
        plate.blurred(34).streaked(streak),
        Grade.mix(tagNight, Grade(gain: (1, 0.86, 0.7), saturation: 0.9, contrast: 1, exposure: -0.35), warm))
}

/// Puts the layers together as film: night behind, darkness with pools of light over the subject, and what glows on top.
private func tagFilm(
    _ t: Double, back: CIImage, behind: ((CGContext) -> Void)? = nil, behindBlur: Double = 0, dark: Double,
    pools: [(at: CGPoint, size: Double)], warm: Double = 0, vignette strength: Double = 1, into ctx: CGContext,
    shaft: CGPoint? = nil, front: ((CGContext) -> Void)? = nil, frontBlur: Double = 26,
    glow: ((CGContext) -> Void)? = nil, subject: (CGContext) -> Void
) {
    var frame = back
    if let behind { frame = filmLayer(behind).blurred(behindBlur).composited(over: frame) }
    frame = filmLayer(subject).composited(over: frame)
    let full = CGRect(x: 0, y: 0, width: width, height: height)
    if dark > 0 {
        frame = filmLayer { c in
            c.setFillColor(hexColour(0x03060F, alpha: dark))
            c.fill(full)
            c.setBlendMode(.destinationOut)
            for pool in pools {
                let fade = CGGradient(
                    colorsSpace: filmSpace,
                    colors: [CGColor(gray: 0, alpha: 1), CGColor(gray: 0, alpha: 0.75), CGColor(gray: 0, alpha: 0)]
                        as CFArray,
                    locations: [0, 0.45, 1])!
                c.drawRadialGradient(
                    fade, startCenter: pool.at, startRadius: 0, endCenter: pool.at, endRadius: pool.size, options: [])
            }
        }.composited(over: frame)
    }
    if let shaft {
        frame = filmLayer { c in
            // Moonlight, and the dust in it.
            let beam = CGMutablePath()
            beam.addLines(between: [
                CGPoint(x: shaft.x + 150, y: -50), CGPoint(x: shaft.x + 420, y: -50),
                CGPoint(x: shaft.x + 290, y: shaft.y), CGPoint(x: shaft.x - 290, y: shaft.y),
            ])
            beam.closeSubpath()
            c.addPath(beam)
            c.setFillColor(hexColour(0xBFD8FF, alpha: 0.13))
            c.fillPath()
        }.blurred(60).composited(over: frame)
        frame = filmLayer { c in
            for i in 0..<34 {
                let x = shaft.x - 250 + 620 * hash(i * 3 + 1) + 30 * sin(t * 0.7 + Double(i))
                let y = (1500 * hash(i * 5 + 2) + t * (14 + 22 * hash(i * 7))).truncatingRemainder(
                    dividingBy: max(200, shaft.y))
                c.setFillColor(hexColour(0xDCEBFF, alpha: 0.12 + 0.3 * hash(i * 11)))
                c.fill(CGRect(x: x, y: y, width: 7, height: 7))
            }
        }.blurred(5).composited(over: frame)
    }
    if let glow {
        let lights = filmLayer(glow)
        frame = lights.composited(over: lights.blurred(70).composited(over: frame))
    }
    if let front { frame = filmLayer(front).blurred(frontBlur).composited(over: frame) }
    frame = graded(frame, Grade.mix(tagCold, tagWarm, warm))
    let bloom = CIFilter.bloom()
    bloom.inputImage = frame.clampedToExtent()
    bloom.radius = 26
    bloom.intensity = 0.4
    frame = grained(bloom.outputImage!.cropped(to: frame.extent), amount: 0.09, t: t)
    ctx.saveGState()
    drawImage(filmContext.createCGImage(frame, from: full)!, in: full, ctx: ctx)
    let middle = CGPoint(x: width / 2, y: height / 2)
    ctx.drawRadialGradient(
        vignette, startCenter: middle, startRadius: 0, endCenter: middle, endRadius: 1150 / strength,
        options: [.drawsAfterEndLocation])
    ctx.restoreGState()
}

private func nibble(_ t: Double) -> Double { Int(t * 9) % 2 == 0 ? 1 : 0.93 }

func tagScene(_ t: Double) -> Shot {
    typealias Cue = TagCue
    var shot = Shot()
    shot.catHidden = true
    shot.draw(.screen) { ctx in
        switch t {
        case ..<Cue.crouch:
            let push = t / Cue.crouch
            let camera = TagCamera(x: 9, up: 12, scale: 21 + 2.2 * push)
            let open = easeOut(clamp01((t - Cue.eyes) / 0.18))
            let big = 33 + 3 * push
            let face = { (name: String, c: CGContext) in
                c.saveGState()
                c.translateBy(x: 500 - 12 * big, y: 1205)
                c.scaleBy(x: big, y: big)
                put(name, 0, 2, c)
                c.restoreGState()
            }
            tagFilm(
                t, back: tagBack(300), behind: { c in face("dinner-sit-hunting", c) }, behindBlur: 7, dark: 0.84,
                pools: [(camera.at(8, 6), 500)], into: ctx, shaft: camera.at(8, 0),
                glow: { c in
                    guard open > 0 else { return }
                    let eyeline = 1205 - 19.5 * big
                    c.clip(to: CGRect(x: 0, y: eyeline - 5 * big * open, width: 1080, height: 10 * big * open))
                    face("tag-eyes", c)
                }
            ) { c in
                camera.apply(c)
                tagDock(camera, c)
                tagMouse(0, squash: nibble(t), c)
                crumb(14, 1, c)
            }
        case ..<Cue.wide:
            // Low and close on a killer, wiggling his bottom.
            let u = (t - Cue.crouch) / (Cue.wide - Cue.crouch)
            let camera = TagCamera(x: 17, up: 11, scale: 24 + 3 * u)
            let wiggle = u < 0.68 ? (Int(t * 9) % 2 == 0 ? 0.0 : 1.2) : 0
            tagFilm(
                t, back: tagBack(700), dark: 0.6, pools: [(camera.at(22, 15), 700)], into: ctx,
                front: { c in
                    c.setFillColor(hexColour(0x02040A, alpha: 0.9))
                    c.fillEllipse(in: CGRect(x: -260, y: 1380, width: 900, height: 700))
                }
            ) { c in
                camera.apply(c)
                tagDock(camera, c)
                put("dinner-slide", wiggle, 0, c)
            }
        case ..<Cue.shadow:
            let u = clamp01((t - Cue.leap) / (Cue.over - Cue.leap))
            let shake = t > Cue.crash ? 1.6 * exp(-(t - Cue.crash) * 7) * sin(t * 75) : 0
            let camera = TagCamera(x: 54 + 4 * (t - Cue.wide) / 2.7, up: 20 + shake, scale: 9.4)
            let dip = sin(.pi * clamp01((t - Cue.leap - 0.1) / 0.75))
            tagFilm(
                t, back: tagBack(1000), dark: 0.55, pools: [(camera.at(66, 8), 560)], into: ctx, shaft: camera.at(66, 0)
            ) { c in
                camera.apply(c)
                tagDock(camera, end: 99, c)
                tagMouse(58, squash: t < Cue.over ? 1 - 0.34 * dip : t > Cue.crunch ? nibble(t) : 1, c)
                crumb(72, 1, c)
                if t < Cue.leap {
                    put("dinner-slide", 6, 0, c)
                } else if u < 1 {
                    put("dinner-leap", 6 + 110 * u, 42 * sin(.pi * min(1, u * 0.86)) - 40 * max(0, u - 0.72) * 3, c)
                }
            }
        case ..<Cue.loom:
            // His shadow comes over the mouse.
            let u = easeInOut(clamp01((t - Cue.shadow) / 0.95))
            let camera = TagCamera(x: 9, up: 13, scale: 20 + 2 * u)
            tagFilm(
                t, back: tagBack(1900), dark: 0.5 + 0.12 * u, pools: [(camera.at(8 + 7 * u, 8), 640 - 160 * u)],
                into: ctx
            ) { c in
                camera.apply(c)
                c.saveGState()
                // His shadow, ears first.
                c.setAlpha(0.8)
                c.beginTransparencyLayer(auxiliaryInfo: nil)
                put("dinner-sit-hunting", -112 + 92 * u, -14, size: 2.5, c)
                c.setBlendMode(.sourceAtop)
                c.setFillColor(hexColour(0x02040A))
                c.fill(CGRect(x: -400, y: -400, width: 900, height: 900))
                c.endTransparencyLayer()
                c.restoreGState()
                tagDock(camera, c)
                tagMouse(0, 0, c)
                crumb(14, 1, c)
            }
        case ..<Cue.paw:
            // From down here he is a building.
            let u = (t - Cue.loom) / (Cue.paw - Cue.loom)
            let low = TagCamera(x: 9, up: 24, scale: 11)
            let big = 31 + 3 * u
            let him = { (name: String, c: CGContext) in
                c.saveGState()
                c.translateBy(x: 500 - 12 * big, y: 1190)
                c.scaleBy(x: big, y: big)
                put(name, 0, 0, c)
                c.restoreGState()
            }
            tagFilm(
                t, back: tagBack(1900), behind: { c in him("dinner-sit-hunting", c) }, dark: 0.8,
                pools: [(low.at(8, 5), 330), (CGPoint(x: 800, y: 320), 420)], into: ctx,
                glow: { c in him("tag-eyes", c) }
            ) { c in
                low.apply(c)
                tagDock(low, c)
                tagMouse(0, 0, c)
                crumb(14, 1, c)
            }
        case ..<Cue.proud:
            // The paw.
            let down = clamp01((t - Cue.paw) / (Cue.boop - Cue.paw))
            let hang =
                down < 0.3
                ? lerp(74, 46, easeOut(down / 0.3))
                : down < 0.62 ? 46 - 2 * (down - 0.3) : lerp(45.4, 0, easeInOut((down - 0.62) / 0.38))
            let warm = easeInOut(clamp01((t - Cue.light) / 0.5))
            let touch = t >= Cue.boop ? 0.1 * exp(-(t - Cue.boop) * 9) : 0
            let camera = TagCamera(x: 9, up: 12.5, scale: 21 + 1.6 * down)
            tagFilm(
                t, back: tagBack(1900, warm: warm), dark: 0.74 * (1 - 0.95 * warm), pools: [(camera.at(8, 10), 560)],
                warm: warm, vignette: 1.15 - 0.4 * warm, into: ctx
            ) { c in
                camera.apply(c)
                tagDock(camera, c)
                tagMouse(0, squash: 1 - touch - (t >= Cue.boop ? 0.05 : 0), c)
                crumb(14, 1, c)
                put("tag-paw-1", -2, 12 + hang - 13 * touch, c)
            }
        case ..<Cue.end:
            let walk = max(0, t - Cue.turns - 0.15) * 34
            let gone = 22 + walk > 72
            let camera = TagCamera(x: 38, up: 17, scale: 11.5)
            tagFilm(
                t, back: tagBack(1900, warm: 1), dark: 0.08, pools: [], warm: 1, vignette: 0.75, into: ctx
            ) { c in
                camera.apply(c)
                tagDock(camera, c)
                put("tag-hole", 60, 0, c)
                let happy = t > Cue.proud + 0.55
                put(happy ? "dinner-sit-happy" : "tag-raise", happy ? -8 : -10, 0, c)
                if t < Cue.turns {
                    tagMouse(22, flip: true, c)
                    crumb(39, 1, c)
                } else if !gone {
                    c.saveGState()
                    c.clip(to: CGRect(x: -100, y: -100, width: 176, height: 200))
                    c.beginTransparencyLayer(auxiliaryInfo: nil)
                    tagMouse((22 + walk).rounded(), walking: t, c)
                    crumb((40 + walk).rounded(), 3, c)
                    // The further in he is, the darker he gets, a column of pixels at a time.
                    c.setBlendMode(.sourceAtop)
                    c.setShouldAntialias(false)
                    for column in 62..<76 {
                        c.setFillColor(hexColour(0x1E1624, alpha: min(1, Double(column - 61) / 9)))
                        c.fill(CGRect(x: column, y: -60, width: 1, height: 60))
                    }
                    c.endTransparencyLayer()
                    c.restoreGState()
                }
            }
        default:
            ctx.setFillColor(CGColor(gray: 0, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        }
    }
    return shot
}
#endif

#if SOUND
extension Effects {
    func tag() {
        typealias Cue = TagCue
        func nib(_ at: Double, _ gain: Double = 0.3) { tick(at, gain: gain) }
        func boop(_ at: Double, _ pitch: Double, gain: Double) {
            track.add(
                at: at, length: 0.22, gain: gain,
                glide(from: pitch, to: pitch * 1.5, over: 0.09) >>> { $0 * min(1, $1 * 300) * exp(-$1 * 17) })
        }
        func thud(_ at: Double, gain: Double) {
            track.add(at: at, length: 0.6, gain: gain, glide(from: 150, to: 40, over: 0.2) >>> { $0 * exp(-$1 * 8) })
        }
        for i in 0..<15 { nib(0.05 + 0.11 * Double(i) + (i % 4 == 3 ? 0.05 : 0)) }
        for i in 0..<7 { tick(Cue.crouch + 0.05 + 0.11 * Double(i), gain: 0.2) }
        whoosh(Cue.leap, length: 0.8, gain: 0.8)
        // Somewhere far below, a kitten meets a bin.
        thud(Cue.crash, gain: 0.5)
        for (i, pitch) in [310.0, 523, 742, 1180].enumerated() {
            track.add(at: Cue.crash + 0.03 * Double(i), length: 0.5, gain: 0.13) { u in
                sin(2 * .pi * pitch * u) * exp(-u * 11)
            }
        }
        for i in 0..<3 { nib(Cue.crunch + 0.1 * Double(i), 0.8) }
        for i in 0..<4 { nib(Cue.crunch + 0.5 + 0.12 * Double(i), 0.35) }
        thud(Cue.loom, gain: 0.8)
        boop(Cue.boop, 465.64, gain: 0.6)
        pop(Cue.proud + 0.55, 1.1)
        for i in 0..<6 { tick(Cue.turns + 0.2 + 0.18 * Double(i), gain: 0.2) }
    }
}

/// Every note is the theme's: its tune, chords and roots, in F minor for the stalk and F major once he is found out.
func tagScore(_ parts: Set<Part>) -> Track {
    typealias Cue = TagCue
    let o = Orchestra.self
    let track = Track(seconds: Cue.end)

    // Bars 1 and 2 on tiptoe, in minor. The tune's last note of bar 2 is the leap.
    for (bar, at) in [(0, 0.0), (1, Cue.crouch)] {
        let soft = bar == 0 ? 0.36 : 0.75
        for note in catmanTune(lonelyMelody[bar], at: at, step: 0.25) where note.at < 3.45 {
            o.celloPizz.play(note.note - 12, at: note.at, length: 0.45, gain: 2.2 * soft, into: track)
            o.violaPizz.play(note.note, at: note.at, length: 0.4, gain: 1.2 * soft, into: track)
        }
        for beat in 0..<(bar == 0 ? 4 : 3) {
            o.celloPizz.play(lonelyRoots[bar], at: at + 0.5 * Double(beat), length: 0.45, gain: 1.3 * soft, into: track)
        }
        for note in lonelyChords[bar] {
            o.violinTrem.play(
                note + 12, at: at, length: bar == 0 ? 2 : 1.5, gain: bar == 0 ? 0.25 : 0.45, release: 0.05, attack: 0.8,
                into: track)
        }
    }
    o.violinsLoud.play(79, at: Cue.leap, length: 0.35, gain: 1.4, release: 0.1, from: 0.1, into: track)
    o.horn.play(67, at: Cue.leap, length: 0.35, gain: 1.3, release: 0.1, from: 0.05, into: track)
    o.timpaniLoud.play(0, at: Cue.leap, length: 0.4, gain: 0.8, into: track)

    // Bar 3, slow and low, as his shadow comes up. Its second half starts as he looms.
    func low(_ bar: Int, at: Double, step: Double, until: Double, gain: Double) {
        for note in catmanTune(lonelyMelody[bar], at: at, step: step) where note.at < until - 0.05 {
            let length = min(note.length, until - note.at)
            o.cellos.play(
                note.note - 12, at: note.at, length: length + 0.05, gain: 1.8 * gain, release: 0.1, attack: 0.03,
                from: 0.1, into: track)
            o.trombones.play(
                note.note - 12, at: note.at, length: length, gain: 0.45 * gain, release: 0.1, attack: 0.03, into: track)
            o.violinTrem.play(
                note.note + 12, at: note.at, length: length, gain: 0.6 * gain, release: 0.05, attack: 0.05, into: track)
        }
        o.cellos.play(
            lonelyRoots[bar], at: at, length: until - at, gain: 0.9 * gain, release: 0.1, attack: 0.15, from: 0.1,
            into: track)
    }
    low(2, at: Cue.shadow, step: (Cue.loom - Cue.shadow) / 4, until: Cue.paw, gain: 0.9)
    o.timpaniLoud.play(0, at: Cue.loom, length: 1.0, gain: 1, into: track)
    // Bar 4 comes down with the paw. Its last note, F, is missing: the boop plays it.
    low(3, at: Cue.paw, step: 0.2, until: Cue.boop - 0.3, gain: 1.15)
    o.roll.play(0, at: Cue.paw, length: Cue.boop - Cue.paw - 0.3, gain: 0.6, attack: 1.0, into: track)

    // Bars 3 and 4 as they really go, then home to F.
    let happy = Cue.proud + 0.55
    for (bar, at) in [(2, happy), (3, happy + 2)] {
        for note in catmanTune(Score.melody[bar], at: at, step: 0.25) {
            o.violinPizz.play(note.note, at: note.at, length: 0.5, gain: 1.8, into: track)
        }
        for beat in 0..<4 {
            let start = at + 0.5 * Double(beat)
            o.celloPizz.play(Score.roots[bar], at: start, length: 0.45, gain: 1.1, into: track)
            for note in Score.chords[bar] {
                o.violaPizz.play(note - 12, at: start + 0.25, length: 0.25, gain: 0.45, into: track)
            }
        }
    }
    for note in [53, 65, 69, 72] {
        o.violaPizz.play(note, at: happy + 4, length: 1, gain: 1.1, into: track)
    }
    o.violinPizz.play(77, at: happy + 4, length: 1, gain: 1.8, into: track)
    let mixed = reverb(track, wet: 0.4, length: Cue.end)
    for i in mixed.samples.indices {
        let t = Double(i) / sampleRate
        var gate = 1.0
        for (from, to) in [(Cue.leap + 0.4, Cue.shadow), (Cue.boop - 0.25, Cue.proud + 0.54)] where t >= from && t < to
        {
            gate = max(0, 1 - (t - from) / 0.05)
        }
        mixed.samples[i] *= Float(1.6 * gate)
    }
    return mixed
}
#endif
