// Let Me Out: Benjie yowls to go outside, in permission dialogs, until the cursor opens the door for him. He walks up
// to it, looks at it, and leaves. The door shuts, and he runs back to ask again on frame 0.

import Foundation

/// Benjie asks to go out, and does not go.
struct LetMeOutVideo: Video {
    let name = "letmeout"
    #if PICTURE
    var captions: [(Double, String)] { [] }
    var pixelCaptions: PixelCaptions? { nil }
    func scene(_ t: Double) -> Shot { letMeOutScene(t) }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.letMeOut() }
    func soundtrack() -> Track { letMeOutScore() }
    #endif
}

enum LetMeOutCue {
    /// Each dialog, and its bonk: one a second, then 2, 4 and 8 a second.
    static let asks: [Double] =
        [0, 1, 2, 3, 3.5, 4, 4.5, 5] + (1...8).map { 5 + 0.25 * Double($0) } + (1...7).map { 7 + 0.125 * Double($0) }
    /// The first 3 are turned down. After that the cursor cannot keep up.
    static let refusals = [0.7, 1.7, 2.7]
    static let allow = 8.0
    static let slide = 9.0
    static let shove = 9.12
    static let walk = 10.0
    static let threshold = 12.0
    static let leave = 14.15
    static let look = 17.0
    static let close = 17.9
    static let shut = 18.5
    static let back = 19.3
}

#if PICTURE
import CoreGraphics

let outsideWindow = MacWindow(frame: CGRect(x: 192, y: ground - 146, width: 114, height: 146), title: "Outside")
/// How far the pane slides left when the door is wide open.
let outsideTravel = 82.0

/// The garden, a letter for each pixel.
let gardenRows = [
    "..........................",
    "....................r.....",
    ".................r.....r..",
    "....ww.............yyy....",
    "...wwwww..........yyyyy...",
    "..wwwwwwww......r.yyyyy.r.",
    "...wwwwww.........yyyyy...",
    "...................yyy....",
    ".................r.....r..",
    "....................r.....",
    "..........................",
    "...........www............",
    "..........wwwwww..........",
    "..........................",
    "..........................",
    ".....hhhh.................",
    "...hhhhhhhh...............",
    ".hhhhhhhhhhhh.........hh..",
    "hhhhhhhhhhhhhhh....hhhhhhh",
    "hhhhhhhhhhhhhhhhhhhhhhhhhh",
    "gggghhhhhhhhhhhggghhhhhhhh",
    "gggggggghhggggggggggghhhgg",
    "gggggggggggggpgggggggggggg",
    "gggggggggggggGggggggcggggg",
    "ggggggggggggggggggggGggggg",
    "gggggggggggggggpgggggggggg",
    "gggggggggggcgggGgggggggpgg",
    "gggggggggggGgggggggggggGgg",
    "ggggggggggggggggggcggggggg",
    "ggggggggggggggggggGggggggg",
    "gggggggggggggggggggggggggg",
]
let gardenColours: [Character: Int] = [
    ".": 0x86CEF8, "w": 0xFFFFFF, "y": 0xFFE04D, "r": 0xFFE04D, "h": 0x8FCB63, "g": 0x5DB54A, "G": 0x3E8F34,
    "p": 0xFF7FA8, "c": 0xFFF3C4,
]

/// The garden, in pixels the size of the cat's.
func drawGarden(in r: CGRect, ctx: CGContext) {
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    for (row, line) in gardenRows.enumerated() {
        for (c, pixel) in line.enumerated() {
            ctx.setFillColor(hexColour(gardenColours[pixel]!))
            ctx.fill(
                CGRect(
                    x: r.minX + Double(c) * spritePixel, y: r.minY + Double(row) * spritePixel, width: spritePixel,
                    height: spritePixel))
        }
    }
    ctx.restoreGState()
}

/// The middle of the door's handle, with the door `open` from 0 to 1.
func outsideHandle(_ open: Double) -> CGPoint {
    CGPoint(x: outsideWindow.inside.maxX - 9 - outsideTravel * open, y: outsideWindow.inside.midY)
}

/// The window called Outside, with its glass pane slid `open`, from 0 to 1.
func drawOutside(open: Double, ctx: CGContext) {
    let glass = outsideWindow.inside
    outsideWindow.draw(ctx: ctx) { drawGarden(in: glass, ctx: ctx) }
    let pane = glass.offsetBy(dx: -outsideTravel * open, dy: 0)
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.16))
    ctx.fill(pane)
    ctx.setStrokeColor(CGColor(gray: 0.99, alpha: 1))
    ctx.setLineWidth(4)
    ctx.stroke(pane.insetBy(dx: 2, dy: 2))
    ctx.setStrokeColor(CGColor(gray: 0.6, alpha: 1))
    ctx.setLineWidth(0.7)
    ctx.stroke(pane)
    let h = outsideHandle(open)
    ctx.setFillColor(CGColor(gray: 0.35, alpha: 1))
    ctx.addPath(
        CGPath(
            roundedRect: CGRect(x: h.x - 2.5, y: h.y - 16, width: 5, height: 32), cornerWidth: 2.5, cornerHeight: 2.5,
            transform: nil))
    ctx.fillPath()
}

let letMeOutDialog = PermissionDialog(
    origin: CGPoint(x: 118, y: 452), coat: .ginger, lines: ["“Benjie” wants", "to go Outside."])

let letMeOutFrame = Camera(x: 236, zoom: 1.5, feet: 1350, below: 90)
/// Where Benjie stands: at the shut door, in the open doorway, and where the door shoves him to.
let letMeOutGlass = 92.0
let letMeOutDoorway = 158.0
let letMeOutShoved = 58.0

/// Swats at the glass, one a beat, with the paw landing on the beat.
func letMeOutSwat(_ t: Double) -> Pose {
    let u = (t + swatHitsAfter).truncatingRemainder(dividingBy: 0.5)
    let frame = clipFrame(swatClip.0, swatClip.1, u) ?? 0
    // Between swats he sits, still yelling.
    if frame == 0 || frame == 4 { return Pose(eyes: .named("hunting"), mouth: "open") }
    return Pose(animation: "swat-right", frame: frame)
}

/// Keeps his mouth open as the paw goes up and comes down, where the swat's own frames shut it. The numbers are how far
/// his head has moved from where it is when he sits, in sprite pixels.
func drawSwatYell(_ pose: Pose, catX: Double, ctx: CGContext) {
    guard pose.animation == "swat-right", let (dx, dy) = [1: (-1.0, -3.0), 3: (2.0, 2.0)][pose.frame] else { return }
    ctx.interpolationQuality = .none
    drawSprite(
        Coat.ginger.face("mouth-open"), x: catX + (13 + dx) * spritePixel, y: ground + (15 + dy - 32) * spritePixel,
        ctx: ctx)
}

func letMeOutWalk(_ t: Double, every: Double = 0.07, left: Bool = false) -> Pose {
    Pose(animation: "walk", frame: Int(t / every) % 4, flipped: left)
}

/// Golden light out of `door`: flat blocks in 3 colours, in rays that jerk round on the beat. `reach` is how far they
/// go, from 0 to 1, and it grows in steps too.
func drawPixelLight(from door: CGPoint, reach: Double, t: Double, ctx: CGContext) {
    guard reach > 0 else { return }
    let block = 8.0
    let turn = (t / 0.25).rounded(.down) * 0.07
    let far = (reach * 6).rounded(.up) / 6 * 620
    // One shape for each colour, filled once, so the blocks have no seams where they meet.
    let shades = [0xFFE88A, 0xFFC61A, 0xFF9410]
    let strengths = [0.8, 0.72, 0.6]
    let shapes = shades.map { _ in CGMutablePath() }
    for row in 0..<Int(ground / block) + 1 {
        for column in 0..<60 {
            let x = (Double(column) + 0.5) * block
            let y = (Double(row) + 0.5) * block
            let distance = hypot(x - door.x, y - door.y)
            guard distance < far else { continue }
            let ray = Int(((atan2(y - door.y, x - door.x) + 4 + turn) / (.pi / 9)).rounded(.down)) % 2 == 0
            guard ray || distance < 96 else { continue }
            shapes[distance < 112 ? 0 : distance < 216 ? 1 : 2].addRect(
                CGRect(x: x - block / 2, y: y - block / 2, width: block, height: block))
        }
    }
    ctx.saveGState()
    ctx.setShouldAntialias(false)
    // Lit first, as light is, so the yellow does not turn green over the water, then tinted gold.
    for (mode, share) in [(CGBlendMode.screen, 0.8), (.normal, 0.55)] {
        ctx.setBlendMode(mode)
        for (i, shape) in shapes.enumerated() {
            ctx.setFillColor(hexColour(shades[i], alpha: strengths[i] * share))
            ctx.addPath(shape)
            ctx.fillPath()
        }
    }
    ctx.restoreGState()
}

func letMeOutScene(_ t: Double) -> Shot {
    typealias Cue = LetMeOutCue
    var shot = Shot()
    var open = 0.0
    var gold = 0.0
    /// Each dialog up now: its place in the pile and how long ago it popped up.
    var dialogs: [(place: Int, age: Double)] = []
    let don = CGPoint(x: 212, y: 574)
    let allow = CGPoint(x: 296, y: 562)
    func hold(_ p: Double) -> CGPoint { CGPoint(x: outsideHandle(p).x - 1, y: outsideHandle(p).y - 2) }
    shot.catX = letMeOutGlass
    shot.camera = letMeOutFrame

    switch t {
    case ..<Cue.allow:
        shot.pose = letMeOutSwat(t)
        for (i, at) in Cue.asks.enumerated() where at <= t {
            if i < Cue.refusals.count && t >= Cue.refusals[i] { continue }
            dialogs.append((max(0, i - 3), t - at))
        }
        if t < 3.2 {
            let since = Cue.refusals.map { abs(t - $0) }.min()!
            shot.cursor = CGPoint(x: don.x - 26 + 8 * sin(t * 3), y: don.y - 12 + 4 * cos(t * 4))
            shot.cursorPress = since < 0.08 ? 1 : 0
        } else {
            let panic = clamp01((t - 3.2) / 2)
            shot.cursor = CGPoint(
                x: 214 + 60 * panic * sin(t * 6.1), y: 548 + 34 * panic * cos(t * 7.7))
            if t > 7.5 { shot.cursor = lerp(shot.cursor!, allow, easeInOut((t - 7.5) / 0.42)) }
            shot.cursorPress = t > 7.95 ? 1 : 0
        }
    case ..<Cue.slide:
        // Every dialog has gone. The cursor sets off for the handle.
        shot.pose = Pose(eyes: .named("hunting"))
        shot.cursor = lerp(allow, hold(0), easeInOut(clamp01((t - 8.35) / 0.45)))
        shot.cursorPress = t < 8.1 || t > 8.85 ? 1 : 0
    case ..<Cue.threshold:
        open = ramp(t, Cue.slide, Cue.slide + 0.45, 0, 1, easeOut)
        gold = open
        shot.cursor = hold(open)
        shot.cursorPress = 1
        let since = t - Cue.shove
        shot.catX = lerp(letMeOutGlass, letMeOutShoved, easeOut(clamp01(since / 0.35)))
        shot.pose =
            since < 0.4 ? Pose(animation: "fall", eyes: .named("hunting")) : Pose(eyes: .named("hunting"))
        if t > Cue.walk {
            shot.catX = ramp(t, Cue.walk, Cue.threshold, letMeOutShoved, letMeOutDoorway) { $0 }
            shot.pose = letMeOutWalk(t, every: 0.22)
        }
    case ..<Music.drop:
        open = 1
        gold = 1
        shot.catX = letMeOutDoorway
        shot.pose = Pose(eyes: .gaze(0, 0))
        shot.camera = Camera(x: letMeOutDoorway + 62, zoom: 3.3, below: 90, middle: 690)
    case ..<Cue.shut:
        open = ramp(t, Cue.close, Cue.shut, 1, 0)
        gold = open
        shot.catX = letMeOutDoorway - 160 * max(0, t - Cue.leave)
        shot.pose = t < Cue.leave ? Pose(eyes: .gaze(-1, 0)) : letMeOutWalk(t, left: true)
        shot.catHidden = t > 16
        shot.cursor = hold(open)
        shot.cursorPress = t < Cue.look || t > Cue.close - 0.08 ? 1 : 0
        if t > Cue.look && t <= Cue.close {
            let u = t - Cue.look
            let reach = keyframes(u, [(0, 0), (0.25, -75), (0.4, -75), (0.65, 62), (0.75, 62), (0.9, 0)])
            shot.cursor = CGPoint(x: hold(1).x + reach, y: hold(1).y - abs(reach) * 0.2)
        }
    default:
        let u = clamp01((t - Cue.shut) / (Cue.back - Cue.shut))
        shot.catX = lerp(-90, letMeOutGlass, u)
        // In place, he waits a moment, then winds up for the swat that lands on frame 0.
        shot.pose =
            t < Cue.back
            ? Pose(animation: "run", frame: Int(t / 0.08) % 2)
            : t < 20 - swatHitsAfter ? Pose(eyes: .named("hunting"), mouth: t > 19.6 ? "open" : nil) : letMeOutSwat(t)
        shot.cursor = lerp(hold(0), CGPoint(x: don.x - 26, y: don.y - 8), easeInOut(clamp01((t - 18.7) / 0.9)))
    }

    var held: CGPoint?
    if open > 0.5 && !shot.catHidden && t >= Cue.slide && t < Cue.shut {
        held = shot.cursor
        shot.cursor = nil
    }
    let holding = held
    shot.draw(.desktop) { ctx in
        MacDock.drawGround(ctx: ctx)
        drawPixelLight(
            from: CGPoint(x: outsideWindow.frame.midX, y: outsideWindow.frame.midY), reach: gold, t: t, ctx: ctx)
        MacDock.draw(ctx: ctx)
        drawOutside(open: open, ctx: ctx)
        // At the open door the cursor holds the handle behind him, so it is never on his face.
        if let holding { drawCursor(at: holding, press: 1, ctx: ctx) }
    }
    let (pose, catX) = (shot.pose, shot.catX)
    shot.draw(.front) { ctx in
        drawSwatYell(pose, catX: catX, ctx: ctx)
        for (place, age) in dialogs {
            let pop = lerp(0.7, 1, easeOutBack(clamp01((age + 0.05) / 0.12)))
            if place == 0 {
                letMeOutDialog.draw(scale: pop, ctx: ctx)
            } else {
                let spread = min(1, 0.45 + Double(place) * 0.05)
                letMeOutDialog.draw(
                    offset: CGPoint(
                        x: (hash(place * 3) - 0.5) * 170 * spread, y: (hash(place * 7 + 1) - 0.62) * 170 * spread),
                    scale: 0.8 * pop, ctx: ctx)
            }
        }
    }
    return shot
}
#endif

// MARK: - Sound

#if SOUND
extension Effects {
    func letMeOut() {
        typealias Cue = LetMeOutCue
        for (i, at) in Cue.asks.enumerated() {
            let u = Double(i) / Double(Cue.asks.count)
            let chord = Score.chords[Score.form[Int(at / 2)]]
            let climb = Int(u * 5)
            alertBonk(at, chord[climb % 3] + 12 * (climb / 3), gain: 0.5 + 0.3 * u)
        }
        for at in Cue.refusals + [Cue.allow] { click(at) }
        // The latch, the door and its shove.
        click(8.85)
        tick(8.87, gain: 0.5)
        whoosh(Cue.slide, length: 0.5, gain: 0.5)
        track.add(
            at: Cue.shove, length: 0.2, gain: 0.5, glide(from: 150, to: 50, over: 0.15) >>> { $0 * exp(-$1 * 18) })
        for i in 0..<9 { tick(Cue.walk + Double(i) * 0.22, gain: 0.12) }
        for i in 0..<17 { tick(Cue.leave + Double(i) * 0.08, gain: 0.3 * (1 - Double(i) / 22)) }
        whoosh(Cue.close, length: 0.6, gain: 0.4)
        click(Cue.shut)
        track.add(at: Cue.shut, length: 0.15, gain: 0.6, glide(from: 170, to: 60, over: 0.1) >>> { $0 * exp(-$1 * 24) })
        for i in 0..<10 { tick(Cue.shut + 0.08 + Double(i) * 0.075, gain: 0.2 + 0.02 * Double(i)) }
    }
}

/// The glory coming through the open door: the theme as if you had just won the game, on 4 chip voices and some noise.
/// It belongs to the doorway, so it bursts in as the door opens, and is muffled and cut off as the door shuts.
func letMeOutGlory() -> Track {
    typealias Cue = LetMeOutCue
    let chip = Track(seconds: duration)

    func voice(_ note: Int, _ at: Double, _ length: Double, _ gain: Double, duty: Double = 0.5, wobble: Double = 0) {
        let f = midi(note)
        var phase = 0.0
        var low = LowPass()
        chip.add(at: at, length: length, gain: gain) { u in
            // The wobble steps, as an old sound chip's did.
            let bend = u > 0.15 ? wobble * (Int(u * 14) % 2 == 0 ? 1 : -1) : 0
            let freq = f * pow(2, bend / 12)
            phase += freq / sampleRate
            return low(pulse(phase, freq: freq, duty: duty), cutoff: 6500) * min(1, u * 400) * (1 - 0.35 * u / length)
        }
    }
    func crash(_ at: Double, _ gain: Double, decay: Double) {
        var noise = Noise(state: 0x1234_5678_9abc_def1)
        var held = 0.0
        var n = 0
        chip.add(at: at, length: 1.2, gain: gain) { u in
            if n % 4 == 0 { held = noise.next() }
            n += 1
            return held * exp(-u * decay)
        }
    }
    func kick(_ at: Double, _ gain: Double) {
        chip.add(at: at, length: 0.18, gain: gain, glide(from: 190, to: 45, over: 0.1) >>> { $0 * exp(-$1 * 16) })
    }
    /// The chord run up and down so fast that it blurs into one.
    func blur(_ chord: [Int], _ at: Double, _ length: Double, _ gain: Double, up: Int = 12) {
        let step = 1.0 / 32
        for i in 0..<Int(length / step) {
            voice(chord[i % 3] + up + (i / 3 % 2) * 12, at + Double(i) * step, step * 0.95, gain, duty: 0.25)
        }
    }
    func bar(_ b: Int) -> ([Int], Int) { (Score.chords[Score.form[b]], Score.roots[Score.form[b]]) }

    // You win: 3 quick notes and a long one.
    let (f, fRoot) = bar(4)
    for (i, at) in [9.0, 9.125, 9.25, 9.375].enumerated() {
        let length = i == 3 ? 0.6 : 0.11
        for (note, gain) in [(i == 3 ? 77 : 72, 0.2), (i == 3 ? 72 : 69, 0.13), (i == 3 ? 69 : 65, 0.13)] {
            voice(note, at, length, gain, wobble: i == 3 ? 0.18 : 0)
        }
        voice(fRoot - 12, at, length, 0.22)
        kick(at, 0.7)
    }
    crash(9.375, 0.35, decay: 5)
    blur(f, 9.375, 0.6, 0.09)
    // The walk: a march up to the door.
    let (_, cRoot) = bar(5)
    for i in 0..<8 {
        let at = 10 + Double(i) * 0.25
        voice(cRoot - 12 + (i % 2) * 12, at, 0.2, 0.15)
        voice([67, 72, 76, 79, 76, 79, 84, 88][i], at, 0.22, 0.09 + 0.008 * Double(i), duty: 0.25)
        if i % 2 == 0 { kick(at, 0.45) }
    }
    // The stare is one thin held note, waiting for him.
    voice(81, 12, 1.4, 0.06, duty: 0.125, wobble: 0.12)
    for i in 0..<8 { crash(13.5 + Double(i) * 0.0625, 0.03 + 0.02 * Double(i), decay: 45) }
    // The drop: the tune twice over, the blurred chords and a crash, for nobody.
    crash(Music.drop, 0.45, decay: 4)
    for b in 7...9 {
        let (chord, root) = bar(b)
        let at = Double(b) * 2
        let length = b == 9 ? Cue.shut - at + 0.1 : 2.0
        blur(chord, at, length, 0.07)
        for tone in Score.tune(bar: b) where tone.at < Cue.shut {
            voice(tone.note + 12, tone.at, tone.length * 0.95, 0.19, wobble: 0.2)
            let under = (chord + chord.map { $0 + 12 }).filter { $0 < tone.note + 10 }.max() ?? chord[0]
            voice(under, tone.at, tone.length * 0.95, 0.11, duty: 0.25)
        }
        for i in 0..<Int(length / 0.25) {
            voice(root - 12 + (i % 2) * 12, at + Double(i) * 0.25, 0.2, 0.16)
            if i % 2 == 0 { kick(at + Double(i) * 0.25, 0.55) } else { crash(at + Double(i) * 0.25, 0.07, decay: 40) }
        }
    }

    let wet = chip
    var one = LowPass()
    var two = LowPass()
    for i in wet.samples.indices {
        let t = Double(i) / sampleRate
        let shut = clamp01((t - Cue.close) / (Cue.shut - Cue.close))
        let cutoff = 12_000 * pow(200.0 / 12_000, shut)
        let muffled = two(one(Double(wet.samples[i]), cutoff: cutoff), cutoff: cutoff)
        let gate = (1 - 0.6 * shut) * (1 - clamp01((t - Cue.shut) / 0.02))
        wet.samples[i] = Float((shut > 0 ? muffled : Double(wet.samples[i])) * gate)
    }
    return wet
}

func letMeOutScore() -> Track {
    typealias Cue = LetMeOutCue
    let theme = music()
    let glory = letMeOutGlory()
    for i in theme.samples.indices {
        let t = Double(i) / sampleRate
        // The theme sits under the bonks, steps back for the light, and comes up for the drop.
        let duck =
            t < Cue.slide
            ? 0.5 : t < Music.drop ? lerp(0.5, 0.3, clamp01((t - Cue.slide) / 0.1)) : t < Cue.shut ? 0.65 : 0.5
        theme.samples[i] = theme.samples[i] * Float(duck) + glory.samples[i]
    }
    return theme
}
#endif
