// The tuneup video, made 2026-12-19. Benjie jams in headphones to the new theme, then the video rewinds to this
// morning, when the old theme blared and he hated it. He hisses, the music dies, and the theme mixer rebuilds it a part
// at a time until the drop brings him back to jamming, which loops into frame 0.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// Benjie hated the old theme, so the theme got rebuilt.
struct TuneupVideo: Video {
    let name = "tuneup"
    #if PICTURE
    func scene(_ t: Double) -> Shot { tuneupScene(t) }
    var captions: [(Double, String)] { tuneupCaptionLines }
    var pixelCaptions: PixelCaptions? { tuneupPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.tuneup() }
    func musicParts(_ parts: Set<Part>) -> Track { tuneupMusic(parts) }
    #endif
}

/// Every moment the picture and the sound share.
enum TuneupCue {
    /// A record scratch and a freeze on a bop, then the rewind.
    static let scratch = 3.5
    static let rewind = 3.65
    /// How many seconds of the jam each second of the rewind runs back through.
    static let rewindSpeed = 6.0
    /// This morning: the old theme, then worse from bar 4.
    static let past = 4.0
    static let wince = 4.5
    static let worse = 6.0
    /// He hisses, and the music stops dead.
    static let hiss = 8.0
    /// The mixer window springs open, and each click brings back one part: drums, bass, chords, melody.
    static let window = 8.2
    static let picks = [8.5, 10.0, 11.0, 12.0]
    static let close = Music.breakdown
    /// The headphones fall onto his head on the drop.
    static let headphones = Music.breakdown
    static let drop = Music.drop
    static let end = duration
}

/// The part each click in the mixer brings back, before and after, as the mixer names them.
let tuneupRows = [
    ("Drums", "four on the floor", "disco"), ("Bass", "octave bounce", "syncopated"),
    ("Chords", "up-down", "gallop"), ("Melody", "pulse blips", "NES triangle"),
]

#if PICTURE

// MARK: - Places

/// Benjie sits at the app's home spot. The cups of his headphones sit on his cheeks.
let tuneupCatX = home
let tuneupFace = CGPoint(x: home + faceOffset.x, y: ground + faceOffset.y)
let tuneupCups = [
    CGPoint(x: home + 6 * spritePixel, y: ground - 74), CGPoint(x: home + 26 * spritePixel, y: ground - 74),
]

/// Benjie on the Dock, high enough that the Dock shows above TikTok's caption.
let tuneupMedium = Camera(x: tuneupFace.x, zoom: 2.3, feet: 1350, below: 30)
/// This morning, wider, so the volume overlay fits at his left, then a push in for the worst of the old theme.
let tuneupPastWide = Camera(x: tuneupFace.x - 8, zoom: 1.5, feet: 1350, below: 30)
let tuneupClose = Camera(x: tuneupFace.x - 18, zoom: 1.95, feet: 1440, below: 30)
/// Benjie under the mixer window, which sits clear of the captions.
let tuneupWide = Camera(x: tuneupFace.x, zoom: 1.4, feet: 1450, below: 60)

/// The macOS volume overlay, left of Benjie, and the mixer window above him.
let tuneupVolume = CGRect(x: home - 66, y: ground - 162, width: 64, height: 64)
let tuneupWindow = CGRect(x: tuneupFace.x - 128, y: ground - 286, width: 256, height: 162)

// MARK: - Benjie

/// The time of the last beat at or before `t`.
func tuneupBeat(_ t: Double) -> Double { (t / Score.beat).rounded(.down) * Score.beat }

/// Jamming: a bob on every off-beat and the tail swishing up and down every 2 beats.
func tuneupJam(_ t: Double) -> Pose {
    let frame = Int(t / (2 * Score.beat)) % 2
    return Pose(animation: "sit", frame: frame, eyes: .named("happy"), lift: 2 * bop(t))
}

/// Benjie at `t`, from the jam through this morning, the mixer and back.
func tuneupPose(_ t: Double) -> Pose {
    let cue = TuneupCue.self
    func flat(_ eyes: String, mouth: String? = nil) -> Pose {
        Pose(animation: "sit", eyes: .named(eyes), mouth: mouth, sprite: "cat-ginger-flat-sit-0")
    }
    switch t {
    case ..<cue.past: return tuneupJam(t)
    case ..<cue.wince:
        // The first blast makes him jump.
        return Pose(animation: "sit", eyes: .gaze(0, 0), lift: hop(t - cue.past, height: 4))
    case ..<cue.worse: return flat("fed-up")
    case ..<cue.hiss:
        // His fur shivers with every frame.
        var pose = flat("fed-up")
        pose.offsetX = Int(t * fps) % 2 == 0 ? -1 : 1
        return pose
    case ..<cue.picks[0]: return flat("hunting", mouth: t < cue.hiss + 0.35 ? "open" : nil)
    case ..<cue.picks[1]:
        return Pose(animation: "sit", eyes: .gaze(0, -1), lift: hop(t - cue.picks[0], height: 3))
    case ..<cue.picks[2]:
        // An ear flick for the bass.
        return Pose(animation: "sit", frame: t < cue.picks[1] + 0.3 ? 2 : 0, eyes: .gaze(0, -1))
    case ..<cue.picks[3]: return Pose(animation: "sit", frame: 1, eyes: .gaze(0, -1))
    default: return tuneupJam(t)
    }
}

/// Whether he wears the headphones at `t`, and how far above his head they are while they fall back on.
func tuneupHeadphones(_ t: Double) -> Double? {
    let cue = TuneupCue.self
    if t < cue.past || t >= cue.drop { return 0 }
    guard t >= cue.headphones else { return nil }
    let u = (t - cue.headphones) / (cue.drop - cue.headphones)
    return 320 * (1 - u * u)
}

// MARK: - Notes

/// A note floating off a cup: when, which of the 4 sprites, which cup and how hard it is thrown.
struct TuneupNote {
    let born: Double
    let sprite: Int
    let cup: Int
    let throwing: Double
}

/// A note for every melody note while he jams, alternating cups, and a burst on the drop.
let tuneupNotes: [TuneupNote] = {
    var notes: [TuneupNote] = []
    for bar in Score.form.indices {
        for n in Score.tune(bar: bar) where n.at < TuneupCue.scratch || n.at >= TuneupCue.drop {
            let i = notes.count
            notes.append(TuneupNote(born: n.at, sprite: (i % 2) * 2, cup: i % 2, throwing: 0))
        }
    }
    for i in 0..<8 {
        notes.append(
            TuneupNote(born: TuneupCue.drop, sprite: (i + 1) % 4, cup: i % 2, throwing: 0.5 + Double(i / 2) * 0.5))
    }
    return notes
}()

/// The notes in the air at story time `s`. Notes from the end carry on into the start, so the loop runs straight
/// through.
func drawTuneupNotes(_ s: Double, lift: Double, ctx: CGContext) {
    let life = 1.6
    for note in tuneupNotes {
        for born in [note.born, note.born - duration] {
            let age = s - born
            guard age >= 0, age < life else { continue }
            let side = note.cup == 0 ? -1.0 : 1.0
            let cup = tuneupCups[note.cup]
            let speed = 1 + note.throwing
            let scale = 0.7 * min(1, 0.4 + age / 0.15)
            let w = (note.sprite % 2 == 0 ? 8 : 12) * spritePixel * scale
            let x = cup.x + side * (10 + age * 26 * speed) + sin(age * 6 + born) * 4
            let y = cup.y - 20 - age * 70 * speed - lift * spritePixel
            ctx.saveGState()
            ctx.setAlpha(clamp01((life - age) / 0.5))
            drawSprite("note-\(note.sprite)", x: x - w / 2, y: y, scale: scale, ctx: ctx)
            ctx.restoreGState()
        }
    }
}

// MARK: - The volume overlay

/// How full the volume overlay's bar is at `t`, out of 16, or nil when it is not up.
func tuneupVolumeLevel(_ t: Double) -> Double? {
    let cue = TuneupCue.self
    guard t >= cue.past, t < cue.window else { return nil }
    return 16 * (1 - clamp01((t - cue.hiss) / 0.25))
}

/// The macOS volume overlay: a dark rounded square with a speaker and a bar of 16 steps, stuck at full. From bar 4 its
/// top steps flash red on every kick. On the hiss it drains to nothing and fades before the cut to the window.
struct TuneupVolume: Layer {
    let time: Double
    var depth: Depth { .front }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        guard let level = tuneupVolumeLevel(time) else { return }
        let cue = TuneupCue.self
        let frame = tuneupVolume
        let grow = easeOutBack(clamp01((time - cue.past) / 0.2))
        let fade = 1 - clamp01((time - cue.hiss - 0.1) / 0.1)
        ctx.saveGState()
        ctx.setAlpha(fade)
        ctx.translateBy(x: frame.midX, y: frame.midY)
        ctx.scaleBy(x: grow, y: grow)
        ctx.translateBy(x: -frame.midX, y: -frame.midY)
        ctx.setFillColor(CGColor(gray: 0.12, alpha: 0.78))
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 12, cornerHeight: 12, transform: nil))
        ctx.fillPath()

        // The speaker, with 3 sound waves while there is any volume, and a slash once it has drained.
        let white = CGColor(gray: 1, alpha: 0.92)
        let s = CGPoint(x: frame.midX - 6, y: frame.minY + 25)
        let speaker = CGMutablePath()
        speaker.move(to: CGPoint(x: s.x - 10, y: s.y - 4))
        speaker.addLine(to: CGPoint(x: s.x - 4, y: s.y - 4))
        speaker.addLine(to: CGPoint(x: s.x + 3, y: s.y - 11))
        speaker.addLine(to: CGPoint(x: s.x + 3, y: s.y + 11))
        speaker.addLine(to: CGPoint(x: s.x - 4, y: s.y + 4))
        speaker.addLine(to: CGPoint(x: s.x - 10, y: s.y + 4))
        speaker.closeSubpath()
        ctx.setFillColor(white)
        ctx.addPath(speaker)
        ctx.fillPath()
        ctx.setStrokeColor(white)
        ctx.setLineWidth(2)
        ctx.setLineCap(.round)
        if level > 0 {
            for k in 0..<3 {
                let r = 7 + Double(k) * 4.5
                ctx.addArc(
                    center: CGPoint(x: s.x + 3, y: s.y), radius: r, startAngle: -0.8, endAngle: 0.8, clockwise: false)
                ctx.strokePath()
            }
        } else {
            ctx.move(to: CGPoint(x: s.x - 12, y: s.y - 13))
            ctx.addLine(to: CGPoint(x: s.x + 16, y: s.y + 13))
            ctx.strokePath()
        }

        // The bar of 16 steps.
        let kick = time >= cue.worse && time < cue.hiss && time - tuneupBeat(time) < 0.15
        let bar = CGRect(x: frame.minX + 8, y: frame.maxY - 14, width: frame.width - 16, height: 6)
        let step = bar.width / 16
        for i in 0..<16 {
            let on = Double(i) < level.rounded(.up)
            let red = kick && i >= 13
            ctx.setFillColor(
                red ? CGColor(srgbRed: 1, green: 0.28, blue: 0.26, alpha: 1) : CGColor(gray: 1, alpha: on ? 0.92 : 0.2))
            ctx.fill(CGRect(x: bar.minX + Double(i) * step + 0.5, y: bar.minY, width: step - 1, height: bar.height))
        }
        ctx.restoreGState()
    }
}

// MARK: - The mixer window

/// The rectangle of the field showing a row's part, which the cursor clicks.
func tuneupField(_ row: Int) -> CGRect {
    CGRect(x: tuneupWindow.minX + 84, y: tuneupWindow.minY + 40 + Double(row) * 29, width: 158, height: 23)
}

/// The theme mixer as a macOS window: a row for each part, showing the old part until the cursor clicks the new one.
struct TuneupMixer: Layer {
    let time: Double
    var depth: Depth { .front }

    func draw(in shot: Shot, t: Double, ctx: CGContext) {
        let cue = TuneupCue.self
        let opening = clamp01((time - cue.window) / 0.25)
        let closing = clamp01((time - cue.close) / 0.2)
        guard time >= cue.window, closing < 1 else { return }
        let frame = tuneupWindow
        let scale = lerp(0.6, 1, easeOutBack(opening)) * lerp(1, 0.85, closing)
        ctx.saveGState()
        ctx.setAlpha(clamp01(opening * 5) * (1 - closing))
        ctx.translateBy(x: frame.midX, y: frame.midY)
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: -frame.midX, y: -frame.midY)

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: CGColor(gray: 0, alpha: 0.4))
        ctx.setFillColor(CGColor(gray: 0.95, alpha: 1))
        ctx.addPath(CGPath(roundedRect: frame, cornerWidth: 14, cornerHeight: 14, transform: nil))
        ctx.fillPath()
        ctx.restoreGState()
        let lights = [
            CGColor(srgbRed: 1, green: 0.37, blue: 0.34, alpha: 1),
            CGColor(srgbRed: 1, green: 0.74, blue: 0.18, alpha: 1),
            CGColor(srgbRed: 0.16, green: 0.78, blue: 0.25, alpha: 1),
        ]
        for (i, colour) in lights.enumerated() {
            ctx.setFillColor(colour)
            ctx.fillEllipse(in: CGRect(x: frame.minX + 12 + Double(i) * 17, y: frame.minY + 9, width: 11, height: 11))
        }
        let (title, titleWidth) = installLine(
            "Theme Mixer", size: 12, weight: .semibold, colour: CGColor(gray: 0.15, alpha: 1))
        drawInstallLine(title, at: CGPoint(x: frame.midX - titleWidth / 2, y: frame.minY + 18.5), ctx: ctx)

        let blue = CGColor(srgbRed: 0.04, green: 0.45, blue: 0.98, alpha: 1)
        for (row, (part, before, after)) in tuneupRows.enumerated() {
            let field = tuneupField(row)
            let (label, _) = installLine(part, size: 13, weight: .semibold, colour: CGColor(gray: 0.2, alpha: 1))
            drawInstallLine(label, at: CGPoint(x: frame.minX + 16, y: field.midY + 4.5), ctx: ctx)
            let picked = time >= cue.picks[row]
            let flash = picked ? clamp01(1 - (time - cue.picks[row]) / 0.3) : 0
            let outline = CGPath(roundedRect: field, cornerWidth: 6, cornerHeight: 6, transform: nil)
            ctx.setFillColor(picked ? blue.copy(alpha: 0.14 + 0.5 * flash)! : CGColor(gray: 1, alpha: 1))
            ctx.addPath(outline)
            ctx.fillPath()
            ctx.setStrokeColor(picked ? blue : CGColor(gray: 0.5, alpha: 0.35))
            ctx.setLineWidth(picked ? 1.6 : 0.8)
            ctx.addPath(outline)
            ctx.strokePath()
            let (text, _) = installLine(
                picked ? after : before, size: 12, weight: picked ? .semibold : .regular,
                colour: picked ? blue : CGColor(gray: 0.55, alpha: 1))
            drawInstallLine(text, at: CGPoint(x: field.minX + 9, y: field.midY + 4.5), ctx: ctx)
        }
        ctx.restoreGState()
    }
}

/// The cursor: in from the right, onto each row's field for its click, then away before the window closes.
func tuneupCursor(_ t: Double) -> (CGPoint, Double)? {
    let cue = TuneupCue.self
    guard t >= cue.window, t < cue.close + 0.3 else { return nil }
    var keys = [Key(cue.window, tuneupWindow.maxX + 120, tuneupWindow.maxY + 60)]
    for (row, at) in cue.picks.enumerated() {
        let field = tuneupField(row)
        keys.append(Key(at - (row == 0 ? 0.05 : 0.3), field.midX + 30, field.midY + 2, easeOut))
        keys.append(Key(at, field.midX + 30, field.midY + 2))
    }
    keys.append(Key(cue.close + 0.3, tuneupWindow.maxX + 160, tuneupWindow.maxY + 40, easeIn))
    let press = cue.picks.contains { t >= $0 && t < $0 + 0.1 } ? 1.0 : 0
    return (path(keys, t), press)
}

// MARK: - Light

/// This morning is a little washed out, so it reads as the past. The colour comes back with the drums.
let tuneupPast = Grade(gain: (1.0, 1.0, 1.02), lift: (0.025, 0.025, 0.035), saturation: 0.55, contrast: 1.06)

func tuneupColour(_ t: Double) -> Double {
    let cue = TuneupCue.self
    if t < cue.past { return 1 }
    return clamp01((t - cue.picks[0]) / 0.3)
}

// MARK: - Shots

/// Benjie jamming at story time `s`, with his headphones and notes.
func tuneupJamShot(_ s: Double, camera: Camera) -> Shot {
    var shot = Shot()
    shot.catX = tuneupCatX
    shot.pose = tuneupJam(s)
    shot.camera = camera
    let lift = shot.pose.lift
    shot.draw(.front) { ctx in
        drawSprite("headphones", x: tuneupCatX, y: ground - 34 * spritePixel - lift * spritePixel, ctx: ctx)
        drawTuneupNotes(s, lift: lift, ctx: ctx)
    }
    shot.look = Look(grade: .day, bloom: 0.15, grain: 0.04)
    return shot
}

/// This morning and the rebuild, from the old theme to the drop.
func tuneupPastShot(_ t: Double, camera: Camera) -> Shot {
    let cue = TuneupCue.self
    var shot = Shot()
    shot.catX = tuneupCatX
    shot.pose = tuneupPose(t)
    shot.camera = camera
    let lift = shot.pose.lift
    // Every kick of the old theme shakes the frame, harder from bar 4, and the hiss hardest.
    if t < cue.hiss {
        shot.shake = shake(t, tuneupBeat(t), t < cue.worse ? 6 : 10)
    } else {
        shot.shake = shake(t, cue.hiss, 16)
        shot.camera.zoom *= 1 + punch(t, cue.hiss, 0.06)
    }
    shot.add(TuneupVolume(time: t))
    shot.add(TuneupMixer(time: t))
    if let cursor = tuneupCursor(t) {
        shot.cursor = cursor.0
        shot.cursorPress = cursor.1
    }
    if let above = tuneupHeadphones(t) {
        shot.draw(.front) { ctx in
            drawSprite(
                "headphones", x: tuneupCatX, y: ground - 34 * spritePixel - lift * spritePixel - above, ctx: ctx)
        }
    }
    if t >= cue.picks[3] {
        shot.draw(.front) { ctx in drawTuneupNotes(t, lift: lift, ctx: ctx) }
    }
    var look = Look(grade: Grade.mix(tuneupPast, .day, tuneupColour(t)), bloom: 0.15, grain: 0.04)
    if t >= cue.close && t < cue.drop { look.vignette = lerp(1, 1.5, clamp01(t - cue.close)) }
    shot.look = look
    return shot
}

func tuneupScene(_ t: Double) -> Shot {
    let cue = TuneupCue.self
    switch t {
    case ..<cue.scratch: return tuneupJamShot(t, camera: tuneupMedium)
    case ..<cue.past:
        // A freeze on the scratch, then the jam runs backwards under a tracking band.
        let s = cue.scratch - max(0, t - cue.rewind) * cue.rewindSpeed
        var shot = tuneupJamShot(s, camera: tuneupMedium)
        if t >= cue.rewind {
            shot.add(DateRewind(time: t))
            shot.look?.grade = dateRewound
        } else {
            shot.flash = 0.35 * (1 - (t - cue.scratch) / (cue.rewind - cue.scratch))
        }
        return shot
    case ..<cue.worse: return tuneupPastShot(t, camera: tuneupPastWide)
    case ..<cue.hiss:
        let u = easeInOut(clamp01((t - cue.worse) / 1.5))
        return tuneupPastShot(t, camera: blendCamera(tuneupPastWide, tuneupClose, u))
    case ..<cue.window: return tuneupPastShot(t, camera: tuneupClose)
    case ..<cue.drop: return tuneupPastShot(t, camera: tuneupWide)
    default:
        var shot = tuneupJamShot(t, camera: tuneupMedium)
        shot.camera.zoom *= 1 + punch(t, cue.drop, 0.08)
        shot.flash += 0.6 * clamp01(1 - (t - cue.drop) / 0.25)
        return shot
    }
}

// MARK: - Captions

let tuneupCaptionLines: [(Double, String)] = [
    (0, "my cat is a\n*music critic*"),
    (TuneupCue.past, "*this morning*"),
    (TuneupCue.worse, "Benjie *hated*\nthe theme"),
    // Clear for the hiss, so the window opens on an empty frame.
    (TuneupCue.hiss, ""),
    (TuneupCue.picks[0], "so I *rebuilt it*"),
    (TuneupCue.close, ""),
    (TuneupCue.drop, "now it *slaps*"),
    // Nothing, so the last line squashes out before the loop back to frame 0.
    (TuneupCue.end - 0.25, ""),
]

/// The old theme's kicks knock the captions about, then the hiss, the clicks and the drop.
let tuneupHits: [(at: Double, big: Bool)] =
    stride(from: TuneupCue.past, to: TuneupCue.hiss, by: Score.beat).map { ($0, false) }
    + [(TuneupCue.hiss, true)] + TuneupCue.picks.map { ($0, false) } + [(TuneupCue.drop, true)]

let tuneupPixelCaptions = PixelCaptions(tuneupCaptionLines, hits: tuneupHits, impacts: [TuneupCue.drop])

#endif

// MARK: - Sound

#if SOUND

/// The theme as it was before 19 December 2026, made harsher still: raw square waves, unfiltered noise drums, and the
/// hats and tune louder. Only this video plays it.
func tuneupOldTheme(_ parts: Set<Part>) -> Track {
    let track = Track(seconds: duration)
    let beat = Score.beat
    let (chords, roots, melody, form) = (Score.chords, Score.roots, Score.melody, Score.form)
    for b in 0..<Int(duration / beat) where parts.contains(.drums) {
        let t = Double(b) * beat
        track.add(at: t, length: 0.2, gain: 0.8, glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) })
        if b % 2 == 1 {
            var noise = Noise(state: Seed.clap)
            var previous = 0.0
            track.add(at: t, length: 0.18, gain: 0.32) { u in
                let n = noise.next()
                defer { previous = n }
                return (n - previous) * exp(-u * 22)
            }
        }
        var noise = Noise(state: Seed.hat)
        var previous = 0.0
        track.add(at: t + beat / 2, length: 0.05, gain: 0.14) { u in
            let n = noise.next()
            defer { previous = n }
            return (n - previous) * exp(-u * 90)
        }
    }
    for bar in 0..<themeBars {
        let chord = chords[form[bar]]
        for step in 0..<8 {
            let t = Double(bar) * 2 + Double(step) * 0.25
            if parts.contains(.bass) {
                let f = midi(roots[form[bar]] + (step % 2) * 12)
                track.add(at: t, length: 0.24, gain: 0.24) { u in triangle(u * f) * min(1, u * 333) * exp(-u * 6) }
            }
            if parts.contains(.melody), let note = melody[form[bar]][step] {
                let f = midi(note + 12)
                track.add(at: t, length: 0.24, gain: 0.1) { u in
                    square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 5)
                }
            }
            for half in 0..<2 where parts.contains(.chords) {
                let s = step * 2 + half
                let tones = chord + chord.map { $0 + 12 }
                let f = midi(tones[Score.arpeggio[s % 8]] + 12)
                track.add(at: t + Double(half) * 0.125, length: 0.12, gain: 0.06) { u in
                    square(u * f, duty: 0.25) * exp(-u * 18)
                }
            }
        }
    }
    return track
}

/// Reads `source` at `position` seconds, between samples, or 0 outside it.
func tuneupRead(_ source: Track, _ position: Double) -> Double {
    let p = position * sampleRate
    let j = Int(p.rounded(.down))
    guard j >= 0 && j + 1 < source.samples.count else { return 0 }
    let f = p - Double(j)
    return Double(source.samples[j]) * (1 - f) + Double(source.samples[j + 1]) * f
}

/// The music, part by part: the new theme for the jam, silent on the freeze, the jam played backwards for the rewind,
/// the old theme this morning, silence after the hiss, then each new part from its click.
func tuneupMusic(_ parts: Set<Part>) -> Track {
    let cue = TuneupCue.self
    let out = Track(seconds: duration)
    let clicks: [Part: Double] = [
        .drums: cue.picks[0], .bass: cue.picks[1], .chords: cue.picks[2], .melody: cue.picks[3],
        .transitions: Music.breakdown,
    ]
    // The old theme is about 3 dB louder than the new, as it was before the fix.
    let loud = 1.4
    for part in parts {
        let new = music([part])
        let old = tuneupOldTheme([part])
        let back = clicks[part] ?? cue.drop
        let cuts = [cue.scratch, cue.rewind, cue.past, cue.hiss, back]
        for i in 0..<out.samples.count {
            let t = Double(i) / sampleRate
            let x: Double
            switch t {
            case ..<cue.scratch: x = tuneupRead(new, t)
            case ..<cue.rewind: x = 0
            case ..<cue.past: x = tuneupRead(new, cue.scratch - (t - cue.rewind) * cue.rewindSpeed)
            case ..<cue.hiss: x = loud * tuneupRead(old, t)
            case ..<back: x = 0
            default: x = tuneupRead(new, t)
            }
            // A few milliseconds' fade either side of each cut, so the jumps do not click.
            let edge = cuts.map { clamp01(abs(t - $0) / 0.004) }.min() ?? 1
            out.samples[i] += Float(x * edge)
        }
    }
    return out
}

extension Effects {
    /// The scratch and rewind, the hiss and the volume draining, the window, the clicks and the window closing.
    func tuneup() {
        let cue = TuneupCue.self
        dateScratch(cue.scratch)
        glitchRewind(cue.rewind, length: cue.past - cue.rewind)
        hiss(cue.hiss)
        for k in 0..<4 { tick(cue.hiss + 0.05 + Double(k) * 0.05, gain: 0.12) }
        whoosh(cue.window, length: 0.25, gain: 0.18)
        datePop(cue.window + 0.1, 1)
        for at in cue.picks { click(at) }
        whoosh(cue.close, length: 0.2, gain: 0.15)
    }
}

#endif
