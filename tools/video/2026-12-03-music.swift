// The music video, made 2026-12-03. How the theme is built: the tempo, the chords, the arpeggio, the drums,
// the bass and the tune, each played alone, then all of them together through the drop. A piano roll over
// the cat lights up each note as it plays.
//
// The cues are for the picture and the sound. The rest is built into one of them: the picture with
// -D PICTURE and the sound with -D SOUND. 2026-12-03-music.sh builds them.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
import CoreText
#endif

/// How the theme is built: each part alone, then all of them together through the drop.
struct MusicVideo: Video {
    let name = "music"
    let length = 46.0
    #if PICTURE
    func scene(_ t: Double) -> Shot { musicScene(t) }
    var captions: [(Double, String)] { musicCaptions }
    #endif
    #if SOUND
    /// Every sound in the music video is music.
    func addEffects(to effects: Effects) {}
    func soundtrack() -> Track { musicVideoSoundtrack() }
    #endif
}

/// The parts of the music video, in the order they play.
enum MusicPart: CaseIterable {
    /// The theme's first bar, everything playing, with the crash on frame 0.
    case hook
    /// A click on every beat.
    case tempo
    /// The 4 chords, each held for a bar.
    case chords
    /// The theme's own chords part: the same chords, one note at a time.
    case arpeggio
    case drums, bass, tune
    /// Everything, from the theme's fifth bar to its end, through the breakdown and the drop.
    case together
}

/// When things happen in the music video. Every part starts on a bar line.
enum MusicCue {
    static let starts: [MusicPart: Double] = [
        .hook: 0, .tempo: 2, .chords: 6, .arpeggio: 14, .drums: 18, .bass: 22, .tune: 26, .together: 34,
    ]
    /// Where in the theme the together part starts.
    static let togetherFrom = 8.0
    static let breakdown = starts[.together]! + Music.breakdown - togetherFrom
    static let drop = starts[.together]! + Music.drop - togetherFrom
    static let outro = 43.0

    /// The part playing at `t`, and how far into the theme its notes are.
    static func part(_ t: Double) -> (part: MusicPart, theme: Double) {
        let part = MusicPart.allCases.last { starts[$0]! <= t } ?? .hook
        return (part, t - starts[part]! + (part == .together ? togetherFrom : 0))
    }
}

// MARK: - Picture

#if PICTURE

/// The camera for the whole video: far enough out for the piano roll to fit over the cat, and the Dock to
/// show above TikTok's caption.
let musicCamera = Camera(x: home + faceOffset.x, zoom: 1.7, feet: 1300, below: 90)

/// The piano roll's panel, in video pixels.
let rollPanel = CGRect(x: 70, y: 490, width: 940, height: 280)
let rollHeaderHeight = 70.0
let rollPad = 26.0
/// A bar of the roll is 16 columns, a quarter-beat each.
let rollColumns = 16

/// One instrument's notes in the roll.
enum RollLane: CaseIterable {
    case tune, arpeggio, bass, drums
    /// The 4 chords, held, for the chords part.
    case held

    var name: String {
        switch self {
        case .tune: "tune"
        case .arpeggio: "arpeggio"
        case .bass: "bass"
        case .drums: "drums"
        case .held: "chords"
        }
    }

    var colour: CGColor {
        switch self {
        case .tune: accent
        case .arpeggio, .held: CGColor(srgbRed: 0.5, green: 0.84, blue: 0.75, alpha: 1)
        case .bass: CGColor(srgbRed: 0.97, green: 0.63, blue: 0.69, alpha: 1)
        case .drums: CGColor(srgbRed: 0.93, green: 0.75, blue: 0.67, alpha: 1)
        }
    }

    /// The lowest and highest pitch in the whole theme, so a lane does not jump between bars. The drums
    /// use 0 for the kick, 1 for the clap and 2 for the hi-hat.
    var range: ClosedRange<Int> {
        let chordNotes = Score.chords.flatMap { $0 }
        switch self {
        case .tune:
            let notes = Score.melody.flatMap { $0 }.compactMap { $0 }
            return notes.min()!...notes.max()!
        case .arpeggio: return chordNotes.min()!...(chordNotes.max()! + 12)
        case .held: return chordNotes.min()!...chordNotes.max()!
        case .bass: return Score.roots.min()!...(Score.roots.max()! + 12)
        case .drums: return 0...2
        }
    }

    /// Whether the lane goes quiet in the breakdown, as the music does.
    var restsInBreakdown: Bool { self != .arpeggio && self != .held }
}

struct RollNote {
    let column: Int
    let length: Int
    let pitch: Int
}

/// The chord a bar of the theme plays.
func chord(bar: Int) -> Int { Score.form[bar % Score.form.count] }

/// A lane's notes in one bar of the theme, as the sound plays them.
func notes(_ lane: RollLane, bar: Int) -> [RollNote] {
    let notes = Score.chords[chord(bar: bar)]
    switch lane {
    case .held: return notes.map { RollNote(column: 0, length: rollColumns, pitch: $0) }
    case .arpeggio:
        let tones = notes + notes.map { $0 + 12 }
        return (0..<rollColumns).map { RollNote(column: $0, length: 1, pitch: tones[Score.arpeggio[$0 % 8]]) }
    case .bass:
        return (0..<8).map { RollNote(column: $0 * 2, length: 2, pitch: Score.roots[chord(bar: bar)] + $0 % 2 * 12) }
    case .tune:
        return Score.melody[chord(bar: bar)].enumerated().compactMap { step, note in
            note.map { RollNote(column: step * 2, length: 2, pitch: $0) }
        }
    case .drums:
        // A kick on every beat, a clap on the second and fourth, and a hi-hat between the beats.
        return [0, 4, 8, 12].map { RollNote(column: $0, length: 1, pitch: 0) }
            + [4, 12].map { RollNote(column: $0, length: 1, pitch: 1) }
            + [2, 6, 10, 14].map { RollNote(column: $0, length: 1, pitch: 2) }
    }
}

func drawRollText(_ text: String, size: Double, colour: CGColor, at point: CGPoint, ctx: CGContext) {
    let attributed = NSAttributedString(
        string: text,
        attributes: [
            .font: NSFont.systemFont(ofSize: size, weight: .black),
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): colour,
        ])
    let line = CTLineCreateWithAttributedString(attributed)
    ctx.saveGState()
    ctx.translateBy(x: point.x, y: point.y)
    ctx.scaleBy(x: 1, y: -1)
    ctx.textPosition = .zero
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

/// One lane of the roll for a bar, with the playhead `head` columns in. A note flashes white as it starts,
/// stays bright once played, and waits dim until the playhead reaches it.
func drawLane(_ lane: RollLane, bar: Int, head: Double, in rect: CGRect, breakdown: Bool, ctx: CGContext) {
    let columnWidth = rect.width / Double(rollColumns)
    // Faint lines on the beats.
    ctx.setFillColor(CGColor(gray: 1, alpha: 0.07))
    for beat in 0..<4 {
        ctx.fill(CGRect(x: rect.minX + Double(beat * 4) * columnWidth, y: rect.minY, width: 2, height: rect.height))
    }
    let range = lane.range
    let span = Double(range.upperBound - range.lowerBound)
    let noteHeight =
        lane == .drums ? rect.height / 3 - 6 : max(9, min(26, rect.height / (span + 1) * 1.8))
    for note in notes(lane, bar: bar) {
        let start = Double(bar * 2) + Double(note.column) / 8
        if breakdown && lane.restsInBreakdown && (Music.breakdown..<Music.drop).contains(start) { continue }
        let x = rect.minX + Double(note.column) * columnWidth + 3
        let y =
            lane == .drums
            ? rect.minY + Double(2 - note.pitch) * rect.height / 3 + 3
            : rect.minY + (1 - Double(note.pitch - range.lowerBound) / span) * (rect.height - noteHeight)
        let box = CGRect(x: x, y: y, width: Double(note.length) * columnWidth - 6, height: noteHeight)
        let since = head - Double(note.column)
        let playing = since >= 0 && since < Double(note.length)
        ctx.setFillColor(lane.colour.copy(alpha: since < 0 ? 0.22 : 1)!)
        ctx.fill(playing ? box.insetBy(dx: -3, dy: -3) : box)
        if playing {
            ctx.setFillColor(CGColor(gray: 1, alpha: 0.85 * exp(-since * 2.5)))
            ctx.fill(box.insetBy(dx: -3, dy: -3))
        }
    }
}

/// The tempo part's roll: the 4 beats of a bar as big numbered squares, the first in the highlight colour.
func drawBeats(head: Double, in rect: CGRect, ctx: CGContext) {
    let side = min(rect.height, rect.width / 4 - 40)
    for beat in 0..<4 {
        let centre = CGPoint(x: rect.minX + (Double(beat) + 0.5) * rect.width / 4, y: rect.midY)
        let since = head / 4 - Double(beat)
        let playing = since >= 0 && since < 1
        let grow = playing ? 1 + 0.15 * exp(-since * 6) : 1
        let box = CGRect(
            x: centre.x - side * grow / 2, y: centre.y - side * grow / 2, width: side * grow, height: side * grow)
        let colour = beat == 0 ? accent : CGColor(gray: 1, alpha: 1)
        ctx.setFillColor(colour.copy(alpha: since < 0 ? 0.18 : playing ? 1 : 0.45)!)
        ctx.fill(box)
        drawRollText("\(beat + 1)", size: 64, colour: ink, at: CGPoint(x: centre.x - 19, y: centre.y + 23), ctx: ctx)
    }
}

/// The piano roll over the whole frame: a dark panel with the chord's name and the part's lanes.
func drawRoll(_ part: MusicPart, theme: Double, since: Double, ctx: CGContext) {
    let bar = Int(theme / 2)
    let head = theme.truncatingRemainder(dividingBy: 2) / 2 * Double(rollColumns)
    // A pop as each part starts, except the first, which is the cover, and a pulse on the drop.
    let pop = part != .hook && since < 0.2 ? lerp(0.9, 1, easeOutBack(since / 0.2)) : 1
    let pulse = part == .together && theme >= Music.drop ? 1 + 0.05 * exp(-(theme - Music.drop) * 7) : 1
    let inBreakdown = part == .together && (Music.breakdown..<Music.drop).contains(theme)

    ctx.saveGState()
    ctx.translateBy(x: rollPanel.midX, y: rollPanel.midY)
    ctx.scaleBy(x: pop * pulse, y: pop * pulse)
    ctx.translateBy(x: -rollPanel.midX, y: -rollPanel.midY)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -8), blur: 30, color: CGColor(gray: 0, alpha: 0.4))
    ctx.setFillColor(ink.copy(alpha: 0.82)!)
    ctx.addPath(CGPath(roundedRect: rollPanel, cornerWidth: 30, cornerHeight: 30, transform: nil))
    ctx.fillPath()
    ctx.restoreGState()

    let inner = rollPanel.insetBy(dx: rollPad, dy: rollPad / 2)
    if part != .tempo && part != .drums {
        // The chord's name, which pops as each bar starts.
        let barSince = theme - Double(bar * 2)
        let size = 52 * (barSince < 0.15 ? lerp(1.3, 1, easeOut(barSince / 0.15)) : 1)
        drawRollText(
            Score.chordNames[chord(bar: bar)], size: size, colour: CGColor(gray: 1, alpha: 1),
            at: CGPoint(x: inner.minX + 4, y: inner.minY + 52), ctx: ctx)
    }
    let grid = CGRect(
        x: inner.minX, y: inner.minY + rollHeaderHeight, width: inner.width,
        height: inner.height - rollHeaderHeight)

    switch part {
    case .tempo: drawBeats(head: head, in: grid, ctx: ctx)
    case .chords: drawLane(.held, bar: bar, head: head, in: grid, breakdown: false, ctx: ctx)
    case .arpeggio: drawLane(.arpeggio, bar: bar, head: head, in: grid, breakdown: false, ctx: ctx)
    case .drums: drawLane(.drums, bar: bar, head: head, in: grid, breakdown: false, ctx: ctx)
    case .bass: drawLane(.bass, bar: bar, head: head, in: grid, breakdown: false, ctx: ctx)
    case .tune: drawLane(.tune, bar: bar, head: head, in: grid, breakdown: false, ctx: ctx)
    case .hook, .together:
        // Every lane, stacked, each named on its left.
        let labelWidth = 150.0
        let heights: [(RollLane, Double)] = [(.tune, 50), (.arpeggio, 50), (.bass, 36), (.drums, 39)]
        let gap = (grid.height - heights.map(\.1).reduce(0, +)) / Double(heights.count - 1)
        var y = grid.minY
        for (lane, laneHeight) in heights {
            drawRollText(
                lane.name, size: 26, colour: lane.colour, at: CGPoint(x: grid.minX, y: y + laneHeight / 2 + 10),
                ctx: ctx)
            let rect = CGRect(x: grid.minX + labelWidth, y: y, width: grid.width - labelWidth, height: laneHeight)
            drawLane(lane, bar: bar, head: head, in: rect, breakdown: part == .together, ctx: ctx)
            y += laneHeight + gap
        }
    }

    if part != .tempo {
        // The playhead.
        let left = part == .hook || part == .together ? grid.minX + 150 : grid.minX
        let x = left + (grid.maxX - left) * head / Double(rollColumns)
        ctx.setFillColor(CGColor(gray: 1, alpha: 0.6))
        ctx.fill(CGRect(x: x - 2, y: grid.minY - 8, width: 4, height: grid.height + 16))
    }
    if inBreakdown {
        // The music goes quiet before the drop, and so does the roll.
        ctx.setFillColor(CGColor(gray: 0, alpha: 0.45 * clamp01((theme - Music.breakdown) / 0.2)))
        ctx.addPath(CGPath(roundedRect: rollPanel, cornerWidth: 30, cornerHeight: 30, transform: nil))
        ctx.fillPath()
    }
    ctx.restoreGState()
}

/// The cat sways, kneads, swats and hops along with whichever part is playing, and looks up at the roll.
func musicScene(_ t: Double) -> Shot {
    let (part, theme) = MusicCue.part(t)
    let start = MusicCue.starts[part]!
    let since = t - start
    let beat = Int(theme / Score.beat)
    let sinceBeat = theme - Double(beat) * Score.beat

    var shot = Shot()
    shot.camera = musicCamera
    shot.pose.eyes = .gaze(0, -1)
    if part != .hook { shot.camera.zoom += punch(t, start, 0.05) }

    switch part {
    case .hook:
        // The crash, then a bob on each beat.
        shot.pose = Pose(eyes: .named("happy"), lift: beat == 0 ? 0 : hop(sinceBeat, height: 2))
        loopCrash(t, shot: &shot)
    case .tempo:
        // A paw down on each beat.
        shot.pose = Pose(animation: "knead", frame: beat % 2, eyes: .gaze(0, -1))
    case .chords:
        // Eyes closed, swaying with the beat.
        shot.pose = Pose(frame: swish[beat / 2 % swish.count], eyes: .named("closed"), offsetX: beat % 2 == 0 ? -1 : 1)
    case .arpeggio:
        // The eyes follow each note: across with the playhead, and up for the higher notes.
        let column = Int(theme.truncatingRemainder(dividingBy: 2) * 8)
        let gx = column < 5 ? -1 : column < 11 ? 0 : 1
        shot.pose.eyes = .gaze(gx, Score.arpeggio[column % 8] >= 3 ? -1 : 0)
    case .drums:
        // A swat on every beat, the paw landing on the kick: left, then right on the claps.
        let next = Int((theme + swatHitsAfter) / Score.beat)
        let into = theme + swatHitsAfter - Double(next) * Score.beat
        let frame = clipFrame(swatClip.0, swatClip.1, into) ?? 0
        shot.pose = Pose(animation: next % 2 == 0 ? "swat-left" : "swat-right", frame: frame)
        let clap = Double(next) * Score.beat
        if next % 2 == 1 { shot.shake = shake(theme, clap, 6) }
    case .bass:
        // A hop on each high note, between the beats.
        let high = (floor((theme - 0.25) / Score.beat) * Score.beat) + 0.25
        shot.pose.lift = hop(theme - high, height: 3)
    case .tune:
        // Singing: the mouth opens as each note starts.
        let step = Int(theme / 0.25)
        let playing = Score.melody[chord(bar: Int(theme / 2))][step % 8] != nil
        let singing = playing && theme - Double(step) * 0.25 < 0.17
        shot.pose = Pose(eyes: singing ? .named("happy") : .gaze(0, -1), mouth: singing ? "open" : nil)
    case .together:
        together(theme, t: t, shot: &shot)
    }

    shot.draw(.screen) { ctx in drawRoll(part, theme: theme, since: since, ctx: ctx) }
    return shot
}

/// Everything together: a bob on every beat, eyes closed and still through the breakdown, the drop, and the
/// start of the loop's crash.
func together(_ theme: Double, t: Double, shot: inout Shot) {
    let beat = Int(theme / Score.beat)
    shot.pose.lift = hop(theme - Double(beat) * Score.beat, height: 2)
    if t >= MusicCue.outro { shot.pose.eyes = .gaze(0, 0) }
    if theme >= Music.breakdown && theme < Music.drop {
        let u = (theme - Music.breakdown) / (Music.drop - Music.breakdown)
        shot.pose = Pose(eyes: .named("closed"))
        shot.night = 0.35 * clamp01(u * 4)
        shot.camera.zoom += 0.3 * easeIn(u)
        shot.shake = 8 * easeIn(u)
    }
    if theme >= Music.drop {
        let since = theme - Music.drop
        if since < 1.2 {
            shot.pose = Pose(eyes: .named("happy"), mouth: since < 0.5 ? "open" : nil, lift: hop(since, height: 4))
        }
        shot.flash = 0.6 * exp(-since * 8)
        shot.shake += shake(t, MusicCue.drop, 26)
        shot.camera.zoom += punch(t, MusicCue.drop, 0.2)
        shot.add(Confetti(at: CGPoint(x: home + faceOffset.x, y: ground - 70), age: since, seed: 3))
    }
    if t >= MusicVideo().length + loopCrashLead { loopCrash(t - MusicVideo().length, shot: &shot) }
}

/// How long before frame 0 the crash's hop, burst, shake and zoom start.
let loopCrashLead = -0.3

/// The crash that starts every loop, `s` seconds after it. Frame 0 is mid-hop and mid-burst, so the moves
/// start in the video's last moments, at negative `s`, and carry on over the loop without a jump.
func loopCrash(_ s: Double, shot: inout Shot) {
    let burst = s - loopCrashLead
    shot.add(Confetti(at: CGPoint(x: home + faceOffset.x, y: ground - 70), age: burst, seed: 7))
    shot.camera.zoom += punch(s + 0.05, 0, 0.12)
    shot.shake = shake(s + 0.05, 0, 22)
    guard s >= -0.12 else { return }
    shot.pose.lift = max(shot.pose.lift, hop(s + 0.12, height: 3))
    shot.pose.eyes = .named("happy")
    if s < 0.4 { shot.pose.mouth = "open" }
}

let musicCaptions: [(Double, String)] = [
    (0.0, "my cat's *theme tune*\n~here's how it's built"),
    (MusicCue.starts[.tempo]!, "*120* bpm\n~step 1: the tempo"),
    (MusicCue.starts[.chords]!, "*F C Dm Bb*\n~step 2: the chords"),
    (MusicCue.starts[.arpeggio]!, "*arpeggio*\n~step 3: one note at a time"),
    (MusicCue.starts[.drums]!, "*drums*\n~step 4: kick, clap, hi-hat"),
    (MusicCue.starts[.bass]!, "*bass*\n~step 5: root note, up and down"),
    (MusicCue.starts[.tune]!, "*the tune*\n~step 6: a chiptune square wave"),
    (MusicCue.starts[.together]!, "all *together*"),
    (MusicCue.breakdown, "all *together*\n~wait for it..."),
    (MusicCue.drop, "*the drop*"),
    (MusicCue.outro, "which part is *best*?"),
]

#endif

// MARK: - Sound

#if SOUND

extension Track {
    /// Adds a stretch of another track at `at`, with 3-millisecond fades at both cuts so neither clicks.
    func mix(_ source: Track, from: Double, length: Double, at: Double, gain: Double = 1) {
        let first = Int(from * sampleRate)
        let offset = Int(at * sampleRate)
        let count = Int(length * sampleRate)
        let fade = 0.003 * sampleRate
        for i in 0..<count where first + i < source.samples.count && offset + i < samples.count {
            let edge = min(1, Double(i) / fade, Double(count - i) / fade)
            samples[offset + i] += Float(Double(source.samples[first + i]) * gain * edge)
        }
    }
}

/// The music video's soundtrack: each part of the theme alone, then the whole theme from its fifth bar.
/// The parts alone are turned up to about 4 dB under the whole theme. The drums need no help.
func musicVideoSoundtrack() -> Track {
    let track = Track(seconds: MusicVideo().length)
    let theme = music(version: .original)
    let at = MusicCue.starts
    track.mix(theme, from: 0, length: 2, at: at[.hook]!)

    // The tempo: a click on each beat, higher on the first beat of the bar. A sine starts at zero, so it
    // needs no fade-in.
    for i in 0..<8 {
        let f = i % 4 == 0 ? 1760.0 : 1320.0
        track.add(at: at[.tempo]! + Double(i) * Score.beat, length: 0.08, gain: 0.8) { u in
            sin(2 * .pi * f * u) * exp(-u * 60)
        }
    }

    // The chords, held for a bar each, in the arpeggio's own sound.
    for bar in 0..<4 {
        for note in Score.chords[Score.form[bar]] {
            let f = midi(note + 12)
            track.add(at: at[.chords]! + Double(bar) * 2, length: 1.96, gain: 0.12) { u in
                square(u * f, duty: 0.25) * min(1, u * 200) * exp(-u * 1.2)
            }
        }
    }

    track.mix(music([.chords], version: .original), from: 0, length: 4, at: at[.arpeggio]!, gain: 3.6)
    track.mix(music([.drums], version: .original), from: 0, length: 4, at: at[.drums]!)
    track.mix(music([.bass], version: .original), from: 0, length: 4, at: at[.bass]!, gain: 1.35)
    track.mix(music([.melody], version: .original), from: 0, length: 8, at: at[.tune]!, gain: 2.6)
    track.mix(theme, from: MusicCue.togetherFrom, length: duration - MusicCue.togetherFrom, at: at[.together]!)
    return track
}

#endif
