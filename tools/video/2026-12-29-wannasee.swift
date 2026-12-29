// Wanna see: "my cat got a makeover". The lights come up on a photo of the old Benjie. The new one runs in late, knocks
// it off the screen, gets one glorious close-up, and has a wash.
//
// WARNING: made for Benjie's body before the one he has now, so his sprites are wrong if it is rendered again. Do not copy
// from it without updating his sprites, positions and frame counts.

import Foundation

struct WannaSeeVideo: Video {
    let name = "wannasee"
    var length: Double { WannaSeeCue.end }
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { wannaSeeLines }
    func scene(_ t: Double) -> Shot { wannaSeeScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.wannaSee() }
    func musicParts(_ parts: Set<Part>) -> Track { wannaSeeScore(parts) }
    #endif
}

enum WannaSeeCue {
    /// Each spotlight, slamming on.
    static let lamps = [0.0, 1.0, 2.0, 2.5, 3.0, 3.25, 3.5, 3.75]
    static let tease = 2.0
    static let reveal = 4.0
    /// The white border snaps round him: it is a photo.
    static let frame = 4.5
    static let gallop = 5.75
    static let enters = 6.45
    /// He clips the photo, which teeters, then drops.
    static let clips = 6.75
    static let drops = 7.0
    static let sits = 7.4
    static let smash = 7.65
    static let glamour = 8.0
    static let blink = 9.25
    static let sparkle = 9.5
    static let lick = 11.5
    /// The close-up on his goofy face, and its 2 licks.
    static let goofy = 13.0
    static let goofyLicks = [13.4, 14.1]
    /// He forgets to put his tongue away.
    static let tongue = 14.6
    static let end = 17.6
}

#if PICTURE
import CoreGraphics

/// Whoever is showing him off, reacting all the way through. Each line lands whole on a hit, in one hard cut from the
/// last. "after" answers the "before" on the photo.
let wannaSeeLines: PixelCaptions = {
    typealias Cue = WannaSeeCue
    let lines = [
        (0, "my cat got a\n*makeover*"), (Cue.tease, "wanna\n*see?*"), (Cue.reveal, ""),
        (Cue.frame, "hang on\n*wrong photo*"), (Cue.clips, "*there he is*"), (Cue.glamour, "*after*"),
        (Cue.lick, "*anyway*"), (Cue.goofy, "new\n*face*"), (Cue.tongue, "same\n*brain cell*"),
    ]
    let starts = lines.map(\.0).filter { $0 > 0 }
    return PixelCaptions(
        lines, hits: Cue.lamps.map { (at: $0, big: false) }, impacts: starts, pulseFrom: .infinity,
        colours: ["after": hexColour(0xF0407A)],
        places: [Cue.goofy: (top: 250, shift: 0), Cue.tongue: (top: 250, shift: 0)], cuts: starts, slam: 1.25)
}()

/// The middle of the Dock, where the photo stands and where he sits.
let wannaSeeX = 172.0
let wannaSeeClose = Camera(x: 237, zoom: 1.75, feet: 1270, below: 40)
let wannaSeeWide = Camera(x: 237, zoom: 1.32, feet: 1270, below: 40)

/// The dark stage, and a chunky beam from above for each lamp that is on.
func drawWannaSeeLamps(_ t: Double, ctx: CGContext) {
    ctx.setFillColor(CGColor(srgbRed: 0.02, green: 0.03, blue: 0.09, alpha: 0.95))
    ctx.fill(CGRect(x: 0, y: 0, width: 620, height: 1300))
    let foot = CGPoint(x: 236, y: ground)
    let heads = [236.0, 70, 400, 150, 325, -10, 490, 236]
    let block = 6.0
    ctx.saveGState()
    ctx.setBlendMode(.screen)
    ctx.setShouldAntialias(false)
    for (i, at) in WannaSeeCue.lamps.enumerated() where t >= at {
        let path = CGMutablePath()
        let top = ground - 640
        for row in 0..<Int(640 / block) {
            let u = (Double(row) + 0.5) / (640 / block)
            let half = 10 + 78 * u
            let x0 = ((lerp(heads[i], foot.x, u) - half) / block).rounded() * block
            let x1 = ((lerp(heads[i], foot.x, u) + half) / block).rounded() * block
            path.addRect(CGRect(x: x0, y: top + Double(row) * block, width: x1 - x0, height: block))
        }
        ctx.setFillColor(hexColour(0xDCE8FF, alpha: (i == 0 ? 0.6 : 0.15) + punch(t, at, 0.3)))
        ctx.addPath(path)
        ctx.fillPath()
    }
    // The pool of light he stands in.
    ctx.setFillColor(hexColour(0xDCE8FF, alpha: 0.5))
    for (i, w) in [150.0, 186, 186, 150].enumerated() {
        ctx.fill(CGRect(x: foot.x - w / 2, y: ground + Double(i) * block, width: w, height: block))
    }
    ctx.restoreGState()
}

/// The old Benjie, caught mid-blink.
func drawWannaSeeOld(ctx: CGContext) {
    let p = spritePixel
    let top = ground - 32 * p
    ctx.interpolationQuality = .none
    drawSprite("wannasee-old", x: wannaSeeX, y: top, ctx: ctx)
    drawSprite("cat-eyes-open-middle-middle", x: wannaSeeX + 9 * p, y: top + 10 * p, ctx: ctx)
    drawSprite("cat-eyes-closed", x: wannaSeeX + 18 * p, y: top + 10 * p, ctx: ctx)
}

/// The photo: the desktop behind him, him, and a white border with "before" written on it. `age` is how long the
/// border has been there, and `u` how long the photo has been falling, or nil while it stands.
func drawWannaSeePhoto(age: Double, tip: Double, fall: Double, ctx: CGContext) {
    let picture = CGRect(x: wannaSeeX - 11, y: ground - 146, width: 150, height: 154)
    let border = CGRect(x: picture.minX - 9, y: picture.minY - 9, width: 168, height: 200)
    // It turns about its bottom right corner, then comes away.
    let pivot = CGPoint(x: border.maxX, y: border.maxY)
    let snap = 1 + 0.35 * (1 - easeOutBack(clamp01(age / 0.18)))
    ctx.saveGState()
    ctx.translateBy(x: 70 * fall, y: -120 * fall + 1150 * fall * fall)
    ctx.translateBy(x: pivot.x, y: pivot.y)
    ctx.rotate(by: tip + 1.6 * fall)
    ctx.translateBy(x: -pivot.x, y: -pivot.y)
    ctx.saveGState()
    ctx.clip(to: picture)
    ctx.interpolationQuality = .high
    drawImage(
        desktop,
        in: CGRect(
            x: 0, y: 0, width: Double(desktop.width) / pixelsPerPoint, height: Double(desktop.height) / pixelsPerPoint),
        ctx: ctx)
    MacDock.drawGround(ctx: ctx)
    MacDock.draw(ctx: ctx)
    drawWannaSeeOld(ctx: ctx)
    ctx.setFillColor(hexColour(0xF0C987, alpha: 0.24 * clamp01(age / 0.1)))
    ctx.fill(picture)
    ctx.restoreGState()
    // The border comes in big and claps down round him.
    ctx.translateBy(x: picture.midX, y: picture.midY)
    ctx.scaleBy(x: snap, y: snap)
    ctx.translateBy(x: -picture.midX, y: -picture.midY)
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.25))
    ctx.addRect(border.offsetBy(dx: 4, dy: 5))
    ctx.addRect(picture)
    ctx.fillPath(using: .evenOdd)
    ctx.setFillColor(hexColour(0xFBF8F0))
    ctx.addRect(border)
    ctx.addRect(picture)
    ctx.fillPath(using: .evenOdd)
    // In the same bold letters as the on-screen lines, so "after" matches it.
    let (letters, cells) = TitleRow.cells("before")
    let px = 3.0
    ctx.setFillColor(hexColour(0x2C3A78))
    for cell in letters.joined() {
        ctx.fill(
            CGRect(
                x: picture.midX + (Double(cell.c) - Double(cells) / 2) * px, y: picture.maxY + 6 + Double(cell.r) * px,
                width: px, height: px))
    }
    ctx.restoreGState()
}

/// The glamour shot, over the whole frame: 2 flat colours of rays, turning, and him, zooming in.
func drawWannaSeeGlamour(_ t: Double, ctx: CGContext) {
    typealias Cue = WannaSeeCue
    let u = t - Cue.glamour
    let block = 40.0
    let centre = CGPoint(x: 540, y: 930)
    ctx.setFillColor(hexColour(0xFF8A24))
    ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
    let rays = CGMutablePath()
    for row in 0..<Int(height / block) {
        for column in 0..<Int(width / block) {
            let x = (Double(column) + 0.5) * block
            let y = (Double(row) + 0.5) * block
            let turn = (atan2(y - centre.y, x - centre.x) + u * 0.35) / (2 * .pi) * 10 + 20
            if turn - turn.rounded(.down) < 0.5 {
                rays.addRect(CGRect(x: x - block / 2, y: y - block / 2, width: block, height: block))
            }
        }
    }
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    ctx.setFillColor(hexColour(0xFFD23F))
    ctx.addPath(rays)
    ctx.fillPath()
    ctx.restoreGState()

    // A fast push in, a slow blink, then closer still as his eyes open.
    var size = lerp(17.7, 36, easeOut(clamp01(u / 0.4))) + 3 * clamp01((u - 0.4) / 0.85)
    size += 5 * easeOutBack(clamp01((t - Cue.sparkle) / 0.25)) + 1.5 * clamp01((t - Cue.sparkle) / 2)
    let sprite =
        switch t {
        case ..<Cue.blink: "wannasee-normal"
        case ..<(Cue.blink + 0.06): "wannasee-half"
        case ..<Cue.sparkle: "wannasee-blink"
        case ..<(Cue.sparkle + 0.12): "wannasee-glamour-in"
        default: "wannasee-glamour-\(Int((t - Cue.sparkle) / 0.25) % 2)"
        }
    // Held by the middle of his eyes.
    let eyes = lerp(950, 860, easeOut(clamp01(u / 0.4)))
    let middle = lerp(540, 505, easeOut(clamp01(u / 0.4)))
    ctx.saveGState()
    ctx.interpolationQuality = .none
    ctx.translateBy(x: middle - 16 * size, y: eyes - 11.5 * size)
    ctx.scaleBy(x: size / spritePixel, y: size / spritePixel)
    drawSprite(sprite, x: 0, y: 0, ctx: ctx)
    ctx.restoreGState()
    for (at, x, y) in [(Cue.sparkle + 0.1, 770.0, 690.0), (10.5, 260.0, 690.0)] {
        Glint(at: CGPoint(x: x, y: y), age: t - at, pixel: 26).draw(ctx: ctx)
    }
}

/// The blep, as `faces/faces.py` times it: cross-eyed, then tilted, 2 licks of his nose, and his tongue left out.
func wannaSeeGoofy(_ t: Double) -> String {
    typealias Cue = WannaSeeCue
    for at in Cue.goofyLicks where t >= at && t < at + 0.5 {
        return t >= at + 0.1 && t < at + 0.4 ? "tilted-lick-high" : "tilted-lick-low"
    }
    let out = t - Cue.tongue
    if out < 0 { return t < Cue.goofy + 0.25 ? "crossed" : "tilted" }
    // One more swing, halfway through the last line.
    if out >= 1.65 && out < 1.8 { return "tilted-tongue-swung" }
    return out < 0.45 ? "tilted-tongue" : out < 0.6 ? "tilted-tongue-swung" : "tilted-tongue-long"
}

func wannaSeeScene(_ t: Double) -> Shot {
    typealias Cue = WannaSeeCue
    var shot = Shot()
    shot.catX = wannaSeeX
    shot.catHidden = t < Cue.enters
    shot.camera = wannaSeeClose
    shot.draw(.desktop) { ctx in
        MacDock.drawGround(ctx: ctx)
        MacDock.draw(ctx: ctx)
    }

    switch t {
    case ..<Cue.reveal:
        for at in Cue.lamps {
            shot.shake += shake(t, at, at < Cue.tease ? 20 : 12)
            shot.camera.zoom += 0.05 * easeOut(clamp01((t - at) / 0.12))
        }
        shot.draw(.desktop) { drawWannaSeeLamps(t, ctx: $0) }
        // He never moves, as he is a photo.
        shot.catHidden = false
        shot.mystery = true
        shot.questionMark = false
        shot.pose = Pose(sprite: "wannasee-old")
        shot.pose.animation = "fall"
    case ..<Cue.enters:
        shot.camera = .blend(wannaSeeClose, wannaSeeWide, easeInOut(clamp01((t - 5.6) / 0.6)))
        shot.camera.zoom += punch(t, Cue.reveal, 0.25) + punch(t, Cue.frame, 0.12)
        shot.shake = shake(t, Cue.reveal, 26) + shake(t, Cue.frame, 16)
        shot.flash = flash(t, Cue.reveal, 1, decay: 7)
    case ..<Cue.glamour:
        shot.camera = .blend(wannaSeeWide, wannaSeeClose, easeInOut(clamp01((t - 7.2) / 0.7)))
        shot.shake = shake(t, Cue.clips, 24) + shake(t, Cue.smash, 7)
        if t < Cue.clips {
            shot.catX = lerp(-90, 38, (t - Cue.enters) / (Cue.clips - Cue.enters))
            shot.pose = Pose(animation: "run", frame: Int((t - Cue.enters) / 0.08) % 2)
        } else if t < Cue.sits {
            // Brakes on, too late.
            shot.catX = lerp(38, wannaSeeX, easeOut((t - Cue.clips) / (Cue.sits - Cue.clips)))
            shot.pose = Pose(animation: "pounce", frame: 0)
        } else {
            shot.pose = Pose(eyes: .gaze(0, 0))
        }
        for (i, at) in [6.8, 6.95, 7.1].enumerated() where t >= at {
            shot.add(Dust(at: CGPoint(x: [90.0, 150, 200][i], y: ground), age: t - at, seed: i + 2))
        }
    case ..<Cue.lick:
        shot.flash = flash(t, Cue.glamour, 0.8, decay: 9)
        shot.draw(.screen) { drawWannaSeeGlamour(t, ctx: $0) }
    default:
        shot.camera.zoom = 1.9
        if t < Cue.goofy {
            shot.pose = Pose(animation: "groom", frame: Int((t - Cue.lick) / 0.25) % 2)
        } else {
            shot.pose = Pose(sprite: "wannasee-" + wannaSeeGoofy(t))
            shot.camera = Camera(
                x: 239, zoom: 3.4 + 0.2 * easeOut(clamp01((t - Cue.goofy) / 1.6)), feet: 1580, below: 40)
            shot.camera.zoom += 0.25 * easeOutBack(clamp01((t - Cue.tongue) / 0.2))
        }
    }

    if t >= Cue.reveal && t < Cue.frame { shot.draw(.desktop) { drawWannaSeeOld(ctx: $0) } }
    if t >= Cue.frame && t < Cue.glamour {
        let tip = 0.3 * easeOut(clamp01((t - Cue.clips) / 0.2))
        shot.draw(.desktop) {
            drawWannaSeePhoto(age: t - Cue.frame, tip: tip, fall: max(0, t - Cue.drops), ctx: $0)
        }
    }
    if t >= Cue.reveal && t < Cue.reveal + 1.4 {
        shot.add(Confetti(at: CGPoint(x: 236, y: ground - 60), age: t - Cue.reveal, seed: 3))
    }
    return shot
}
#endif

// MARK: - Sound

#if SOUND
extension Effects {
    /// A stage lamp slamming on: a heavy switch, and a low thump.
    func lampClunk(_ at: Double, gain: Double) {
        track.add(at: at, length: 0.35, gain: gain, glide(from: 160, to: 42, over: 0.14) >>> { $0 * exp(-$1 * 11) })
        track.add(at: at, length: 0.25, gain: gain * 0.3) { u in
            (sin(2 * .pi * 830 * u) + 0.6 * sin(2 * .pi * 1370 * u)) * exp(-u * 26)
        }
        tick(at, gain: gain * 0.8)
    }
    /// A wet lick: a rasp that sweeps up.
    func slurp(_ at: Double, length: Double, gain: Double) {
        var noise = Noise(state: seed)
        var low = LowPass()
        var body = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            let v = u / length
            let rasp = 0.55 + 0.45 * square(u * 46, duty: 0.6)
            let n = noise.next()
            let wet = low(n, cutoff: 500 + 3600 * v * v) - body(n, cutoff: 260 + 900 * v)
            return wet * rasp * sin(.pi * min(1, v * 1.02)) * 2
        }
        track.add(
            at: at + length * 0.85, length: 0.05, gain: gain * 0.5,
            glide(from: 500, to: 1500, over: 0.04) >>> {
                $0 * exp(-$1 * 60)
            })
    }

    func wannaSee() {
        typealias Cue = WannaSeeCue
        for (i, at) in Cue.lamps.enumerated() { lampClunk(at, gain: i < 2 ? 0.65 : 0.45) }
        drumroll(from: Cue.tease, to: Cue.reveal)
        for i in 0..<5 { pop(Cue.reveal + 0.02 * Double(i), 0.8 + 0.1 * Double(i)) }
        // The border claps on.
        swipe(Cue.frame, gain: 1.1)
        alertBonk(Cue.frame, 60, gain: 0.5)
        // Paws, from far away to here, in the 3-beat rhythm of a gallop.
        var at = Cue.gallop
        while at < Cue.clips - 0.05 {
            let near = (at - Cue.gallop) / (Cue.clips - Cue.gallop)
            for (i, step) in [0.0, 0.055, 0.11].enumerated() {
                track.add(
                    at: at + step, length: 0.09, gain: (0.12 + 0.6 * near * near) * (i == 2 ? 1 : 0.7),
                    glide(from: 210, to: 90, over: 0.05) >>> { $0 * exp(-$1 * 45) })
                tick(at + step, gain: 0.08 + 0.3 * near * near)
            }
            at += 0.2
        }
        whoosh(Cue.enters - 0.1, length: 0.4, gain: 0.5)
        // The clip, the brakes and the drop.
        alertBonk(Cue.clips, 55, gain: 0.8)
        var phase = 0.0
        track.add(at: Cue.clips + 0.04, length: 0.5, gain: 0.13) { u in
            phase += (1250 - 700 * u + 60 * sin(2 * .pi * 37 * u)) / sampleRate
            return triangle(phase) * min(1, u * 40) * (1 - u / 0.5)
        }
        track.add(
            at: Cue.drops, length: 0.6, gain: 0.12,
            glide(from: 1500, to: 420, over: 0.6) >>> { $0 * min(1, $1 * 20) * (1 - $1 / 0.6) })
        // A small, distant smash.
        var noise = Noise(state: seed)
        var far = LowPass()
        track.add(at: Cue.smash, length: 0.35, gain: 0.4) { u in far(noise.next(), cutoff: 2600) * exp(-u * 16) }
        for (i, f) in [2093.0, 2637, 3136, 2349, 3520].enumerated() {
            track.add(at: Cue.smash + Double(i) * 0.035, length: 0.25, gain: 0.05) { u in
                sin(2 * .pi * f * u) * exp(-u * 20)
            }
        }
        sparkle(Cue.sparkle)
        sparkle(10.5)
        slurp(Cue.lick, length: 0.34, gain: 1.1)
        for at in [12.0, 12.5] { slurp(at, length: 0.2, gain: 0.55) }
        for at in Cue.goofyLicks { slurp(at + 0.05, length: 0.32, gain: 0.9) }
        pop(Cue.tongue, 0.5)
    }
}

/// A chip trumpet, bending from its note by `bend` semitones as it goes.
func wannaSeeTrumpet(
    _ at: Double, _ note: Int, length: Double, gain: Double, into track: Track,
    bend: @escaping (Double) -> Double = { _ in 0 }
) {
    var phase = 0.0
    var low = LowPass()
    track.add(at: at, length: length, gain: gain) { u in
        let f = midi(note) * pow(2, bend(u) / 12)
        phase += f / sampleRate
        return low(pulse(phase, freq: f, duty: 0.25), cutoff: 1200 + 3000 * min(1, u * 14))
            * min(1, u * 70) * release(u, length, 0.05) * (1 - 0.65 * clamp01((u - 0.3) / 0.75))
    }
}

func wannaSeeScore(_ parts: Set<Part>) -> Track {
    typealias Cue = WannaSeeCue
    let track = Track(seconds: Cue.end)
    // The theme from its drop, for the glamour shot. The first lick ends it.
    let theme = music(parts)
    let from = Int(Music.drop * sampleRate)
    let to = Int(Cue.glamour * sampleRate)
    for i in 0..<Int((Cue.lick - Cue.glamour) * sampleRate) {
        let left = Double(Int((Cue.lick - Cue.glamour) * sampleRate) - i) / sampleRate
        track.samples[to + i] += theme.samples[from + i] * Float(1.5 * min(1, left / 0.006))
    }
    if parts.contains(.bass) {
        // One low note, twice as often from the tease, getting louder.
        for step in 0..<16 where step >= 8 || step % 2 == 0 {
            let at = Double(step) * 0.25
            track.add(at: at, length: 0.24, gain: 0.1 + 0.2 * at / 4) { u in
                triangle(midi(36) * u) * min(1, u * 120) * exp(-u * 5)
            }
        }
    }
    if parts.contains(.melody) {
        for (i, note) in [60, 64, 67].enumerated() {
            for at in [4.0, 4.167, 4.333] {
                wannaSeeTrumpet(at, note + 12, length: 0.13, gain: i == 2 ? 0.1 : 0.07, into: track)
            }
            // The long note loses heart.
            let sag = { (u: Double) in u < 0.3 ? 0 : -7 * pow(u - 0.3, 1.7) + 0.5 * sin(u * 34) * min(1, u - 0.3) }
            wannaSeeTrumpet(
                4.5, [65, 69, 72][i] + 12, length: 1.05, gain: i == 2 ? 0.1 : 0.07, into: track, bend: sag)
        }
    }
    return track
}
#endif
