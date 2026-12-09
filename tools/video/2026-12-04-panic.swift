// The panic video, made 2026-12-04: how to make music panic, in 4 steps. The theme turns into the mouse chase's
// music one change at a time while the cat reacts to each: the same notes with a new home, one sneaky note, a
// speed-up, and a dead stop as the mouse escapes on the drop. A row of pixel keys lights up with every note of
// the tune, so the notes that stay the same, and the one that doesn't, show on screen.
//
// The cues and the score are for the picture and the sound. The rest is built into one of them: the picture
// with -D PICTURE and the sound with -D SOUND. 2026-12-04-panic.sh builds them. The mouse, its hole and their
// sounds come from 2026-12-04-mouse.swift.

import Foundation

#if PICTURE
import CoreGraphics
#endif

/// How to make music panic, in 4 steps: the theme turns into the chase music one change at a time, and the
/// cat reacts to each.
struct PanicVideo: Video {
    let name = "panic"
    #if PICTURE
    func scene(_ t: Double) -> Shot { panicScene(t) }
    var captions: [(Double, String)] { panicCaptions }
    var pixelCaptions: PixelCaptions? { panicPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.panic() }
    func musicParts(_ parts: Set<Part>) -> Track { panicSoundtrack(parts) }
    var barLines: [Double] { PanicCue.barLines }
    #endif
}

/// When things happen in the panic video. Steps 1 and 2 play at the theme's 120 bpm. Step 3 speeds up to
/// 200 bpm over 16 beats, so the beats from there come closer together.
enum PanicCue {
    static let step1 = 2.0
    static let crownHop = 2.5
    static let step2 = 5.0
    static let step3 = 8.0
    static let holeOpens = 12.5
    static let mouseRuns = 13.0
    static let leap = 13.45
    /// The mouse is in its hole and the music stops dead.
    static let step4 = Music.drop
    static let holeCloses = 14.3
    static let hiss = 15.0
    static let resume = 16.0
    static let walkHome = 16.5
    static let knead = 17.5

    /// The music's beats from step 1 to the stop, 0 to 28: 12 at 120 bpm, then 16 that speed up to 200 bpm,
    /// where the u-th second of the speed-up has had 2u + u² / 9 beats.
    static let beats = 28
    static func beat(_ n: Double) -> Double { n <= 12 ? step1 + n / 2 : step3 - 9 + (81 + 9 * (n - 12)).squareRoot() }
    /// The beats the cat swats at nothing on, in step 3.
    static let swats = stride(from: 12.0, through: 22, by: 2).map { beat($0) }
    /// Where the music changes, for cutting it into clips in the Audacity project.
    static let barLines = [0.0, 2, 4, 6] + (0...4).map { beat(12 + Double($0) * 4) } + [16, 18]
}

/// The panic video's notes: the mouse chase's chords and tune in D minor.
enum PanicScore {
    /// Dm, Bb, C, A major, and A minor, which has no C sharp.
    static let chords = [[62, 65, 69], [58, 62, 65], [60, 64, 67], [57, 61, 64]]
    static let roots = [50, 46, 48, 45]
    /// The chase's tune, a note on each half-beat of a 4-beat bar for each chord. The C bar's B is a C here,
    /// so every note has a key on screen.
    static let melody = [
        [74, 74, 77, 74, 76, 74, 73, 74], [74, 74, 77, 74, 76, 74, 72, 70],
        [72, 72, 76, 72, 74, 72, 70, 72], [73, 76, 73, 76, 79, 76, 73, 69],
    ]
    /// Steps 1 and 2: a chord every 2 beats, with the half of its bar of tune to play. Step 1 is Dm, Bb and C,
    /// none with a C sharp. Step 2 brings it in on the A, and in the Dm's second half.
    static let slowChords: [(chord: Int, half: Int)] = [(0, 0), (1, 0), (2, 0), (3, 0), (0, 1), (3, 1)]

    /// The chord on beat `n`.
    static func chord(_ n: Int) -> Int { n < 12 ? slowChords[n / 2].chord : ((n - 12) / 4) % 4 }

    /// The tune's note on half-beat `h` of the 56, from step 1 to the stop.
    static func note(_ h: Int) -> Int {
        let n = h / 2
        if n < 12 {
            let (chord, half) = slowChords[n / 2]
            return melody[chord][half * 4 + h % 4]
        }
        let bar = (n - 12) / 4
        return melody[bar % 4][(n % 4) * 2 + h % 2]
    }
}

// MARK: - Picture

#if PICTURE

/// Where the cat sits, and where it lands after the mouse.
let panicHome = 60.0
let panicLanding = 125.0

func panicCat(_ t: Double) -> (x: Double, pose: Pose) {
    let cue = PanicCue.self
    // Kneading frames have no eyes of their own: the app draws happy ones and a purr over them.
    let knead = Pose(animation: "knead", frame: Int(t * 4) % 2, eyes: .named("happy"), effects: ["purr"])
    if t < cue.step1 { return (panicHome, knead) }
    // Step 1: it looks up at the keys, following the crown.
    if t < cue.step2 { return (panicHome, Pose(eyes: .gaze(t < cue.crownHop + 0.15 ? -1 : 1, -1))) }
    // Step 2: a crouch, shifting on each beat.
    if t < cue.step3 { return (panicHome, Pose(animation: "crouch", frame: Int(t * 2) % 2)) }
    // Step 3: swats at nothing, left and right, closer together as the music speeds up.
    if t < cue.holeOpens {
        for (i, swat) in cue.swats.enumerated() {
            if let frame = clipFrame(swatClip.0, swatClip.1, t - swat + swatHitsAfter) {
                return (panicHome, Pose(animation: i % 2 == 0 ? "swat-left" : "swat-right", frame: frame))
            }
        }
        return (panicHome, Pose(eyes: .named("hunting")))
    }
    // The hole, the mouse, and the leap after it.
    if t < cue.mouseRuns + 0.2 { return (panicHome, Pose(eyes: .gaze(1, 0))) }
    if t < cue.leap { return (panicHome, Pose(animation: "crouch")) }
    if t < cue.step4 {
        let u = (t - cue.leap) / (cue.step4 - cue.leap)
        return (lerp(panicHome, panicLanding, u), Pose(animation: "leap", lift: arc(u, height: 14)))
    }
    // The sulk, then back to kneading as if nothing happened.
    if t < cue.step4 + 0.5 { return (panicLanding, Pose(animation: "crouch")) }
    if t >= cue.hiss && t < cue.hiss + 0.6 { return (panicLanding, Pose(eyes: .named("hunting"), mouth: "open")) }
    if t < cue.resume { return (panicLanding, Pose(animation: "crouch", frame: Int(t / 0.3) % 2)) }
    if t < cue.walkHome { return (panicLanding, Pose(eyes: .named("closed"))) }
    if t < cue.knead {
        let x = lerp(panicLanding, panicHome, (t - cue.walkHome) / (cue.knead - cue.walkHome))
        return (x, Pose(animation: "walk", frame: Int(t / 0.15) % 4, flipped: true))
    }
    return (panicHome, knead)
}

/// The mouse zipping past the cat into its hole, hidden once it is inside.
func panicMouse(_ t: Double) -> MouseDrawing? {
    guard t >= PanicCue.mouseRuns && t < PanicCue.step4 else { return nil }
    let x = lerp(-80, MouseSpot.holeMiddle, (t - PanicCue.mouseRuns) / (PanicCue.step4 - PanicCue.mouseRuns))
    var drawing = running(t, x: x, flipped: false)
    drawing.hiddenFrom = MouseSpot.holeMiddle
    return drawing
}

func panicHole(_ t: Double, ctx: CGContext) {
    let cue = PanicCue.self
    let frame: Int
    switch t {
    case cue.holeOpens..<(cue.holeOpens + 0.2): frame = min(3, Int((t - cue.holeOpens) / 0.05))
    case (cue.holeOpens + 0.2)..<cue.holeCloses: frame = 3
    case cue.holeCloses..<(cue.holeCloses + 0.2): frame = 3 - min(3, Int((t - cue.holeCloses) / 0.05))
    default: return
    }
    drawSprite("mouse-hole-\(frame)", x: MouseSpot.hole, y: ground - 11 * spritePixel, ctx: ctx)
}

// MARK: The keys and the counter

/// The keys on screen: the 7 notes of the theme, and the C sharp that step 2 squeezes in.
let panicKeys: [(name: String, pitch: Int)] = [
    ("F", 5), ("G", 7), ("A", 9), ("Bb", 10), ("C", 0), ("C#", 1), ("D", 2), ("E", 4),
]
let keyColours = (
    cream: pixelCream, home: CGColor(srgbRed: 1, green: 0.85, blue: 0.66, alpha: 1),
    red: CGColor(srgbRed: 0.89, green: 0.2, blue: 0.25, alpha: 1), lit: accent,
    gold: CGColor(srgbRed: 0.96, green: 0.71, blue: 0.1, alpha: 1)
)
/// A crown in pixels, to mark the home note.
let crownPixels = ["#..#..#", "##.#.##", "#######", "#######"]

/// The tune's latest note at `t`, and how long ago it started, while it is still playing.
func panicNoteNow(_ t: Double) -> (pitch: Int, age: Double)? {
    guard t >= PanicCue.step1 && t < PanicCue.step4 else { return nil }
    for h in stride(from: PanicCue.beats * 2 - 1, through: 0, by: -1) {
        let start = PanicCue.beat(Double(h) / 2)
        if start <= t { return (PanicScore.note(h) % 12, t - start) }
    }
    return nil
}

func drawPixelBox(_ box: CGRect, fill: CGColor, ctx: CGContext) {
    ctx.setFillColor(CGColor(gray: 0, alpha: 0.35))
    ctx.addPath(pixelBoxPath(box.offsetBy(dx: 8, dy: 8), step: 8))
    ctx.fillPath()
    ctx.setFillColor(pixelPlum)
    ctx.addPath(pixelBoxPath(box, step: 8))
    ctx.fillPath()
    ctx.setFillColor(fill)
    ctx.addPath(pixelBoxPath(box.insetBy(dx: 8, dy: 8), step: 8))
    ctx.fillPath()
}

/// The row of keys for steps 1 and 2. Each lights up as its note plays. The crown sits on the home note and
/// hops from F to D, and the C sharp squeezes in, red, for step 2.
func drawKeys(_ t: Double, ctx: CGContext) {
    let cue = PanicCue.self
    guard t >= cue.step1 && t < cue.step3 else { return }
    let keyWidth = 104.0
    let keyHeight = 165.0
    let gap = 10.0
    let sharp = t < cue.step2 ? 0 : easeOutBack(clamp01((t - cue.step2) / 0.2))
    let widths = panicKeys.map { $0.name == "C#" ? keyWidth * sharp : keyWidth }
    let gaps = gap * (6 + sharp)
    let total = widths.reduce(0, +) + gaps
    let enter = easeOutBack(clamp01((t - cue.step1) / 0.2))
    let leave = clamp01((t - (cue.step3 - 0.15)) / 0.15)
    let top = 600 - 60 * (1 - enter)
    let playing = panicNoteNow(t)
    let homePitch = t < cue.crownHop ? 5 : 2

    ctx.saveGState()
    ctx.setAlpha(clamp01(enter * 2) * (1 - leave))
    var x = (Double(videoWidth) - total) / 2
    var centres: [Int: Double] = [:]
    for (key, width) in zip(panicKeys, widths) {
        defer { x += width + (key.name == "C#" ? gap * sharp : gap) }
        guard width > 1 else { continue }
        centres[key.pitch] = x + width / 2
        let red = key.name == "C#"
        let flash = playing.map { $0.pitch == key.pitch ? exp(-$0.age * 7) : 0 } ?? 0
        let base = red ? keyColours.red : key.pitch == homePitch ? keyColours.home : keyColours.cream
        let fill = flash > 0.05 ? (red ? CGColor(gray: 1, alpha: 1) : keyColours.lit) : base
        let press = 10 * flash
        drawPixelBox(CGRect(x: x, y: top + press, width: width, height: keyHeight), fill: fill, ctx: ctx)
        let px = 7.0
        let labelWidth = pixelTextWidth(key.name, px: px)
        let colour = red && flash <= 0.05 ? pixelCream : pixelPlum
        if labelWidth < width - 20 {
            drawPixelText(
                key.name, at: CGPoint(x: x + (width - labelWidth) / 2, y: top + press + keyHeight - 30 - 7 * px),
                px: px,
                colour: colour, ctx: ctx)
        }
    }

    // The crown, hopping from F to D.
    if let from = centres[5], let to = centres[2] {
        let u = clamp01((t - cue.crownHop) / 0.3)
        let cx = lerp(from, to, easeInOut(u))
        let lift = sin(.pi * u) * 70
        let px = 9.0
        ctx.setFillColor(keyColours.gold)
        for (row, line) in crownPixels.enumerated() {
            for (column, pixel) in line.enumerated() where pixel == "#" {
                ctx.fill(
                    CGRect(
                        x: cx - 3.5 * px + Double(column) * px, y: top - 52 - lift + Double(row) * px, width: px,
                        height: px))
            }
        }
    }
    ctx.restoreGState()
}

/// The tempo in beats a minute: the theme's 120, rising through step 3, and nothing once the music stops.
func panicTempo(_ t: Double) -> Int {
    switch t {
    case PanicCue.step3..<PanicCue.step4: Int(120 + 80 * (t - PanicCue.step3) / (PanicCue.step4 - PanicCue.step3))
    case PanicCue.step4..<PanicCue.resume: 0
    default: 120
    }
}

/// The counter for steps 3 and 4: the bpm in a pixel box, kicking on each beat, and a red 0 on the stop.
func drawCounter(_ t: Double, ctx: CGContext) {
    guard t >= PanicCue.step3 && t < PanicCue.resume else { return }
    let tempo = panicTempo(t)
    let stopped = tempo == 0
    let text = "\(tempo) bpm"
    let px = stopped ? 12.0 : 9.0
    let width = pixelTextWidth(text, px: px)
    let box = CGRect(x: -width / 2 - 34, y: -7 * px / 2 - 22, width: width + 68, height: 7 * px + 44)
    let lastBeat = (0...PanicCue.beats).map { PanicCue.beat(Double($0)) }.last { $0 <= t } ?? PanicCue.step3
    let since = stopped ? t - PanicCue.step4 : t - lastBeat
    let enter = easeOutBack(clamp01((t - PanicCue.step3) / 0.2))
    let scale = enter * (1 + (stopped ? 0.3 : 0.08) * exp(-since * (stopped ? 10 : 14)))
    ctx.saveGState()
    ctx.translateBy(x: Double(videoWidth) / 2, y: 660)
    ctx.scaleBy(x: scale, y: scale)
    drawPixelBox(box, fill: pixelCream, ctx: ctx)
    drawPixelText(
        text, at: CGPoint(x: -width / 2, y: -7 * px / 2), px: px, colour: stopped ? keyColours.red : accent, ctx: ctx)
    ctx.restoreGState()
}

// MARK: The scene

func panicScene(_ t: Double) -> Shot {
    var shot = Shot()
    let cat = panicCat(t)
    shot.catX = cat.x
    shot.pose = cat.pose
    shot.camera = Camera(x: 158, zoom: 1.6, feet: 1350, below: 70)
    shot.draw(.desktop) { ctx in panicHole(t, ctx: ctx) }
    if let mouse = panicMouse(t) { shot.draw(.front) { ctx in drawMouse(mouse, ctx: ctx) } }
    shot.draw(.screen) { ctx in
        drawKeys(t, ctx: ctx)
        drawCounter(t, ctx: ctx)
    }
    let cue = PanicCue.self
    for step in [cue.step1, cue.step2, cue.step3] where t >= step { shot.camera.zoom += punch(t, step, 0.05) }
    if t >= cue.step4 {
        shot.camera.zoom += punch(t, cue.step4, 0.14)
        shot.shake += shake(t, cue.step4, 26)
        shot.add(Dust(at: CGPoint(x: panicLanding + 64, y: ground), age: t - cue.step4, seed: 140))
        shot.night = 0.35 * (1 - clamp01((t - cue.resume) / 0.3))
    }
    return shot
}

let panicCaptions: [(Double, String)] = [
    (0.0, "how to make\nmusic *panic*\n~in 4 steps"),
    (PanicCue.step1, "1. same notes\n~*new home*"),
    (PanicCue.step2, "2. one *sneaky* note"),
    (PanicCue.step3, "3. *speed* it up"),
    (PanicCue.step4, "4. *stop dead*"),
    (PanicCue.resume, "back to *cosy*\n~is your cat *cosy* or *villain*?"),
]

/// The captions in the pixel look, knocked by each step and swat, and hardest by the stop.
let panicPixelCaptions = PixelCaptions(
    panicCaptions,
    hits: [(PanicCue.step2, false), (PanicCue.step3, false), (PanicCue.step4, true)]
        + PanicCue.swats.map { ($0, false) },
    impacts: [PanicCue.step2, PanicCue.step4], pulseFrom: PanicCue.resume)

#endif

// MARK: - Sound

#if SOUND

/// The panic video's music: the theme's first bar, the 4 steps from 2 seconds to the stop, silence, and the
/// theme's turnaround from 16 seconds into the loop. Step 1 keeps the theme's own sounds, the arpeggio, bass and
/// tune, on the new chords with no drums. Step 2 adds a kick and hats. Step 3 is the chase.
func panicSoundtrack(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: duration)
    let theme = music(parts)
    track.mix(theme, from: 0, length: PanicCue.step1, at: 0)
    track.mix(theme, from: PanicCue.resume, length: duration - PanicCue.resume, at: PanicCue.resume)
    let beat = PanicCue.beat
    for n in 0..<PanicCue.beats {
        let t = beat(Double(n))
        let length = beat(Double(n + 1)) - t
        let step = n < 6 ? 1 : n < 12 ? 2 : 3
        let chord = PanicScore.chords[PanicScore.chord(n)]
        let root = PanicScore.roots[PanicScore.chord(n)]
        let lastBar = n >= 24

        if parts.contains(.drums) && step >= 2 {
            let kick = glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) }
            addChase(track, at: t, length: 0.2, gain: step == 2 ? 0.6 : 0.8, kick)
            if step == 3 && (n % 2 == 1 || n >= 20) {
                var noise = Noise(state: Seed.clap)
                var hp = 0.0
                addChase(track, at: t, length: 0.18, gain: 0.3) { u in
                    let n = noise.next()
                    defer { hp = n }
                    return (n - hp) * exp(-u * 22)
                }
            }
            for offset in step == 3 && n >= 20 ? [0.25, 0.5, 0.75] : [0.5] {
                var noise = Noise(state: Seed.hat)
                var hiss = 0.0
                addChase(track, at: beat(Double(n) + offset), length: 0.05, gain: 0.1) { u in
                    let n = noise.next()
                    defer { hiss = n }
                    return (n - hiss) * exp(-u * 90)
                }
            }
            for hit in 0..<4 where n >= 26 {
                var noise = Noise(state: Seed.roll)
                var hp = 0.0
                let k = Double((n - 26) * 4 + hit)
                addChase(track, at: beat(Double(n) + Double(hit) / 4), length: 0.06, gain: 0.1 + 0.025 * k) { u in
                    let n = noise.next()
                    defer { hp = n }
                    return (n - hp) * exp(-u * 40)
                }
            }
        }

        // Step 1's bass plays on the beat, like a held breath. From step 2 it drives on every half-beat.
        for half in 0..<(step == 1 ? 1 : 2) where parts.contains(.bass) {
            let at = beat(Double(n) + Double(half) / 2)
            let f = midi(root + half * 12)
            addChase(track, at: at, length: length * (step == 1 ? 0.9 : 0.47), gain: 0.24) { u in
                triangle(u * f) * min(1, u * 333) * exp(-u * (step == 1 ? 3 : 6))
            }
        }
        for half in 0..<2 where parts.contains(.melody) {
            let h = n * 2 + half
            let at = beat(Double(h) / 2)
            let f = midi(PanicScore.note(h) + (n >= 20 ? 12 : 0))
            addChase(track, at: at, length: (beat(Double(h + 1) / 2) - at) * 0.9, gain: 0.06) { u in
                square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 5)
            }
        }
        guard parts.contains(.chords) else { continue }
        if step < 3 {
            // The theme's arpeggio on the new chords: up and down 2 octaves, a note every quarter-beat.
            for q in 0..<4 {
                let at = beat(Double(n) + Double(q) / 4)
                let tones = chord + chord.map { $0 + 12 }
                let f = midi(tones[Score.arpeggio[(n % 2) * 4 + q]] + 12)
                addChase(track, at: at, length: 0.12, gain: 0.05) { u in
                    square(u * f, duty: 0.25) * min(1, u * 300) * exp(-u * 18)
                }
            }
        } else {
            // Off-beat stabs, which never land with a swat. The last bar's climb a semitone each half-beat.
            for half in lastBar ? [0.0, 0.5] : [0.5] {
                let at = beat(Double(n) + half)
                let rise = lastBar ? (n - 24) * 2 + Int(half * 2) : 0
                for note in chord {
                    let f = midi(note + 12 + rise)
                    addChase(track, at: at, length: (beat(Double(n) + half + 0.5) - at) * 0.8, gain: 0.04) { u in
                        square(u * f, duty: 0.25) * min(1, u * 300) * exp(-u * 9)
                    }
                }
            }
        }
    }
    guard parts.contains(.transitions) else { return track }
    var noise = Noise(state: Seed.crash)
    var hp = 0.0
    addChase(track, at: PanicCue.step3, length: 1.4, gain: 0.14) { u in
        let n = noise.next()
        defer { hp = n }
        return (n - hp) * exp(-u * 3)
    }
    var filter = LowPass()
    var riser = Noise(state: Seed.riser)
    let rise = PanicCue.step4 - beat(24)
    addChase(track, at: beat(24), length: rise, gain: 0.3) { u in
        filter(riser.next(), cutoff: 300 + 7000 * pow(u / rise, 2)) * (u / rise)
    }
    return track
}

extension Effects {
    /// The panic video's sound effects. The mouse's come from the mouse video.
    func panic() {
        let cue = PanicCue.self
        purr(0)
        // Each step lands with a pop. The red key pops in lower, and the crown hops up with a blip.
        whoosh(cue.step1 - 0.1, length: 0.25, gain: 0.25)
        pop(cue.step1, 1)
        blip(cue.crownHop, 88, gain: 0.08)
        blip(cue.crownHop + 0.08, 93, gain: 0.08)
        pop(cue.step2, 0.6)
        whoosh(cue.step3 - 0.1, length: 0.25, gain: 0.3)
        for swat in cue.swats { swipe(swat) }
        // The mouse: the hole opens, it zips past, and the cat leaps after it.
        pop(cue.holeOpens, 0.7)
        squeak(cue.mouseRuns, 1.3)
        patter(cue.mouseRuns, cue.step4 - 0.05)
        whoosh(cue.leap, length: cue.step4 - cue.leap + 0.05, gain: 0.4)
        // The stop, and the sulk.
        thud(cue.step4, gain: 1.0)
        sting(cue.step4)
        track.add(
            at: cue.holeCloses, length: 0.14, gain: 0.25,
            glide(from: 1400, to: 300, over: 0.12) >>> { $0 * exp(-$1 * 18) })
        growl(cue.step4 + 0.6, length: 0.4)
        hiss(cue.hiss)
        growl(cue.hiss + 0.6, length: 0.4)
        sigh(cue.resume)
        purr(18.5)
    }
}

#endif
