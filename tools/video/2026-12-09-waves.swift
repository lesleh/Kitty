// The waves video, made 2026-12-09: how notes become waves. Ginger bops along in a person's headphones, then the
// camera dives into them. Each note of the melody is named, given its frequency and shown as its wave, slowly and then
// at full speed. Then the bass gets the same, and the parts are added up into one wave.
//
// It runs 40 seconds, the theme twice. Every wave is drawn over the same 10 milliseconds, so a higher note is a tighter
// wave. The waves on screen are read from the sound the sound program wrote, and the code from the source files.

import Foundation

#if PICTURE
import AppKit
import CoreGraphics
#endif

/// How a note becomes a sound, with ginger in headphones around it.
struct WavesVideo: Video {
    let name = "waves"
    /// The theme twice.
    let length = 2 * duration
    #if PICTURE
    func scene(_ t: Double) -> Shot { wavesScene(t) }
    var captions: [(Double, String)] { wavesCaptions }
    var pixelCaptions: PixelCaptions? { wavesPixelCaptions }
    #endif
    #if SOUND
    func addEffects(to effects: Effects) { effects.waves() }
    func musicParts(_ parts: Set<Part>) -> Track { wavesSoundtrack(parts) }
    /// A clip for each bar of both times through the theme, and the hush cut off on its own each time.
    var barLines: [Double] {
        Array(stride(from: 0, to: length, by: 2)) + [Music.breakdown, Music.breakdown + duration]
    }
    #endif
}

enum WavesCue {
    // Ginger in headphones, then into them.
    static let dive = 3.0
    // The melody's half: its first notes slowly, then at full speed, then the same notes as a square and a triangle.
    static let slow = 4.0
    static let tighter = 6.0
    static let melody = 8.0
    static let square = 10.0
    static let triangle = 12.0
    static let drop = Music.drop
    // The bass's half: the bass alone, its octaves, then the bass under the melody, then every part added up.
    static let bassNext = 17.0
    static let diveAgain = 19.0
    static let bass = duration
    static let octave = 23.0
    static let stacked = 26.0
    static let sum = 30.0
    static let shapeAgain = Music.breakdown + duration
    static let dropAgain = Music.drop + duration
    static let love = 37.0
}

/// A note's frequency in hertz from its MIDI number, as the sound program's `midi` works it out.
func noteHz(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }

/// A note's letter, in flats as the theme's key of F has them. Every octave of a note has the same letter.
func noteName(_ note: Int) -> String {
    ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"][note % 12]
}

/// A note of the theme: its MIDI number and when it starts, in seconds of the theme.
struct ThemeNote {
    let note: Int
    let start: Double
}

/// The bass note sounding `at` seconds into the theme: the bar's root, then an octave up, a note every half-beat.
func bassNote(_ at: Double) -> ThemeNote? {
    guard !(Music.breakdown..<Music.drop).contains(at) else { return nil }
    let bar = Int(at / 2)
    let step = Int((at - Double(bar) * 2) / 0.25)
    return ThemeNote(note: Score.roots[Score.form[bar]] + (step % 2) * 12, start: Double(bar) * 2 + Double(step) * 0.25)
}

/// The melody note last started by `at` seconds into the theme, an octave up as the theme plays it.
func melodyNote(_ at: Double) -> ThemeNote? {
    let bar = Int(at / 2)
    let step = Int((at - Double(bar) * 2) / 0.25)
    for back in stride(from: step, through: 0, by: -1) {
        if let note = Score.melody[Score.form[bar]][back] {
            return ThemeNote(note: note + 12, start: Double(bar) * 2 + Double(back) * 0.25)
        }
    }
    return nil
}

/// Every melody note of the theme, an octave up as the theme plays it, in seconds of the theme.
let themeMelody: [ThemeNote] = Score.form.indices.flatMap { bar in
    Score.melody[Score.form[bar]].enumerated().compactMap { step, note in
        let start = Double(bar) * 2 + Double(step) * 0.25
        guard let note, !(Music.breakdown..<Music.drop).contains(start) else { return nil }
        return ThemeNote(note: note + 12, start: start)
    }
}

/// The melody's first 8 notes, a beat each, from 4 seconds.
let slowNotes: [ThemeNote] = themeMelody.prefix(8).enumerated().map { i, note in
    ThemeNote(note: note.note, start: WavesCue.slow + Double(i) * Score.beat)
}

/// How long each slow note sounds.
let slowLength = 0.45

/// The melody's first bar twice, as a square from 10 seconds and then as a triangle from 12, each note held until the
/// next.
let shapeNotes: [(note: ThemeNote, length: Double)] = [WavesCue.square, WavesCue.triangle].flatMap { from in
    let bar = themeMelody.filter { $0.start < 2 }
    return bar.indices.map { i in
        let next = i + 1 < bar.count ? bar[i + 1].start : 2
        return (ThemeNote(note: bar[i].note, start: from + bar[i].start), min(0.45, next - bar[i].start - 0.02))
    }
}

// MARK: - Picture

#if PICTURE

// MARK: Ginger

/// Places on the Dock, in screen points.
enum WavesSpot {
    /// The left edge of ginger's frame.
    static let cat = 76.0
    /// The middles of the headphones' cups, on his cheeks.
    static let leftCup = CGPoint(x: cat + 6 * spritePixel, y: ground - 74)
    static let rightCup = CGPoint(x: cat + 26 * spritePixel, y: ground - 74)
}

/// Ginger bobs up a pixel on every off-beat.
func bop(_ t: Double) -> Double { Int(t / (Score.beat / 2)) % 2 == 1 ? 1 : 0 }

/// When ginger is on screen, and notes float off his headphones.
let gingerTimes = [
    0..<WavesCue.dive + 0.5, WavesCue.drop..<WavesCue.diveAgain + 0.5, WavesCue.dropAgain..<2 * duration,
]

/// A music note floating off a cup: when, which of the 4 sprites, which cup, how hard it is thrown, and the melody
/// note it names, if any.
struct FloatingNote {
    let born: Double
    let sprite: Int
    let cup: Int
    let throwing: Double
    var name: String? = nil
}

/// A named note for every melody note while ginger is on screen, alternating cups, and a burst of unnamed ones on
/// each drop.
let floatingNotes: [FloatingNote] = {
    var notes: [FloatingNote] = []
    for time in [0, duration] {
        for note in themeMelody where gingerTimes.contains(where: { $0.contains(time + note.start) }) {
            let i = notes.count
            notes.append(
                FloatingNote(
                    born: time + note.start, sprite: (i % 2) * 2, cup: i % 2, throwing: 0, name: noteName(note.note)))
        }
    }
    for drop in [WavesCue.drop, WavesCue.dropAgain] {
        for i in 0..<8 {
            notes.append(FloatingNote(born: drop, sprite: (i + 1) % 4, cup: i % 2, throwing: 0.5 + Double(i / 2) * 0.5))
        }
    }
    return notes
}()

/// The notes in the air: rising, drifting away from the cup they left, and fading out. Notes from the end of the video
/// carry on into its start, so the loop runs straight through.
func drawNotes(_ t: Double, ctx: CGContext) {
    let life = 1.6
    for note in floatingNotes {
        for born in [note.born, note.born - 2 * duration] {
            let age = t - born
            guard age >= 0, age < life else { continue }
            let side = note.cup == 0 ? -1.0 : 1.0
            let cup = note.cup == 0 ? WavesSpot.leftCup : WavesSpot.rightCup
            let speed = 1 + note.throwing
            let scale = 0.7 * min(1, 0.4 + age / 0.15)
            let w = (note.sprite % 2 == 0 ? 8 : 12) * spritePixel * scale
            let x = cup.x + side * (10 + age * 26 * speed) + sin(age * 6 + born) * 4
            let y = cup.y - 20 - age * 70 * speed
            ctx.saveGState()
            ctx.setAlpha(clamp01((life - age) / 0.5))
            drawSprite("note-\(note.sprite)", x: x - w / 2, y: y, scale: scale, ctx: ctx)
            ctx.restoreGState()
            if let name = note.name {
                let label = CGPoint(x: x + side * (w / 2 + 8), y: y + 30 * scale)
                drawMadeTag(name, centre: label, px: 2, alpha: clamp01((life - age) / 0.5), ctx: ctx)
            }
        }
    }
}

/// Ginger by the Dock, then diving into a cup of his headphones, the left one the first time and the right the second.
func wavesCamera(_ t: Double) -> Camera {
    let cue = WavesCue.self
    let side = Camera(x: WavesSpot.cat + 64, zoom: 2.1, feet: 1390, below: 30)
    let left = Camera(x: WavesSpot.leftCup.x, zoom: 11, middle: WavesSpot.leftCup.y)
    let right = Camera(x: WavesSpot.rightCup.x, zoom: 11, middle: WavesSpot.rightCup.y)
    switch t {
    case cue.dive..<cue.drop: return blendCamera(side, left, easeIn((t - cue.dive) / 0.5))
    case cue.diveAgain..<cue.dropAgain: return blendCamera(side, right, easeIn((t - cue.diveAgain) / 0.5))
    default: return side
    }
}

/// Ginger in his headphones, bopping, with notes floating off them.
func wavesGinger(_ t: Double, eyes: String = "happy", camera: Camera? = nil) -> Shot {
    var shot = Shot()
    shot.catX = WavesSpot.cat
    let lift = bop(t)
    shot.pose = Pose(eyes: .named(eyes), lift: lift)
    shot.camera = camera ?? wavesCamera(t)
    shot.draw(.front) { ctx in
        drawSprite("headphones", x: WavesSpot.cat, y: ground - 34 * spritePixel - lift * spritePixel, ctx: ctx)
        drawNotes(t, ctx: ctx)
    }
    for drop in [WavesCue.drop, WavesCue.dropAgain] where t >= drop {
        shot.camera.zoom += punch(t, drop, 0.08)
        shot.flash += 0.6 * clamp01(1 - (t - drop) / 0.25)
    }
    return shot
}

// MARK: The waves

/// One of the parts of this video's music, as the sound program wrote it before the picture: one channel, -1 to 1.
func stemSamples(_ part: String) -> [Double] {
    guard let stages,
        let data = try? Data(
            contentsOf: stages.deletingLastPathComponent().appendingPathComponent("stems/\(part).wav"))
    else { return [] }
    // A 44-byte header, then 16-bit stereo frames with the same sample on both sides.
    return stride(from: 44, to: data.count - 3, by: 4).map { (i: Int) -> Double in
        let low = UInt16(data[i])
        let high = UInt16(data[i + 1]) << 8
        return Double(Int16(bitPattern: low | high)) / 32_000
    }
}

let melodyStem = stemSamples("melody")
let chordStem = stemSamples("chords")
let bassStem = stemSamples("bass")

/// The sound program's samples per second.
let stemRate = 48_000.0
/// Every wave shows 10 milliseconds, so a higher note fits more cycles in.
let waveSamples = Int(0.01 * stemRate)

/// The note sounding at `t`, or the last one, so its wave stays up through a rest.
func currentNote(_ t: Double) -> ThemeNote? {
    let cue = WavesCue.self
    switch t {
    case cue.slow..<cue.melody: return slowNotes.last { $0.start <= t }
    case cue.melody..<cue.square: return melodyNote(t)
    case cue.square..<cue.drop: return shapeNotes.last { $0.note.start <= t }?.note
    case cue.bass..<cue.shapeAgain:
        return bassNote(t - duration).map { ThemeNote(note: $0.note, start: $0.start + duration) }
    default: return nil
    }
}

/// Where to start drawing a wave: just after its note starts, where it next crosses zero going up, so it stands still.
func waveStart(_ t: Double, samples: [Double], note: ThemeNote? = nil) -> Int {
    guard let note = note ?? currentNote(t) else { return Int(t * stemRate) }
    let from = Int((note.start + 0.02) * stemRate)
    let period = Int(stemRate / noteHz(note.note))
    let crossing = (from..<min(from + period, samples.count - 1)).first { i in
        i > 0 && samples[i - 1] < 0 && samples[i] >= 0
    }
    return crossing ?? from
}

/// 10 milliseconds of `samples` from `first`, or silence where they run out.
func waveWindow(_ samples: [Double], from first: Int) -> [Double] {
    (first..<first + waveSamples).map { $0 >= 0 && $0 < samples.count ? samples[$0] : 0 }
}

/// A wave in a box, scaled to fill it, with an optional tag on its top edge.
func drawWave(_ wave: [Double], in box: CGRect, tag: String? = nil, ctx: CGContext) {
    let shape = CGPath(roundedRect: box, cornerWidth: 18, cornerHeight: 18, transform: nil)
    ctx.setFillColor(codeBackground.copy(alpha: 0.96)!)
    ctx.addPath(shape)
    ctx.fillPath()
    ctx.setStrokeColor(codeGreen.copy(alpha: 0.15)!)
    ctx.setLineWidth(2)
    ctx.move(to: CGPoint(x: box.minX, y: box.midY))
    ctx.addLine(to: CGPoint(x: box.maxX, y: box.midY))
    ctx.strokePath()
    let fit = box.height / 2 * 0.85 / max(0.02, wave.map(abs).max() ?? 0)
    ctx.saveGState()
    ctx.clip(to: box.insetBy(dx: 4, dy: 4))
    ctx.setStrokeColor(codeGreen)
    ctx.setLineWidth(box.height > 200 ? 6 : 4)
    ctx.setLineJoin(.round)
    for (i, sample) in wave.enumerated() {
        let point = CGPoint(
            x: box.minX + Double(i) / Double(wave.count - 1) * box.width, y: box.midY - sample * fit)
        if i == 0 { ctx.move(to: point) } else { ctx.addLine(to: point) }
    }
    ctx.strokePath()
    ctx.restoreGState()
    ctx.setStrokeColor(codeGreen.copy(alpha: 0.6)!)
    ctx.setLineWidth(4)
    ctx.addPath(shape)
    ctx.strokePath()
    if let tag { drawMadeTag(tag, centre: CGPoint(x: box.midX, y: box.minY), px: 4, ctx: ctx) }
}

let waveBox = CGRect(x: 60, y: 560, width: 960, height: 360)

/// One part's wave in the big box, with the note's letter and frequency under it.
func drawOneWave(_ t: Double, samples: [Double], ctx: CGContext) {
    let cue = WavesCue.self
    let shape = (cue.square..<cue.drop).contains(t) ? (t < cue.triangle ? "square" : "triangle") : nil
    drawWave(waveWindow(samples, from: waveStart(t, samples: samples)), in: waveBox, tag: shape, ctx: ctx)
    if let note = currentNote(t) {
        let label = "\(noteName(note.note))  \(Int(noteHz(note.note).rounded())) Hz"
        drawMadeTag(label, centre: CGPoint(x: waveBox.midX, y: waveBox.maxY + 50), px: 7, ctx: ctx)
    }
}

/// The melody over the bass, 10 milliseconds of each, the melody's held through its rests.
func drawStacked(_ t: Double, ctx: CGContext) {
    let melody = melodyNote(t - duration).map { ThemeNote(note: $0.note, start: $0.start + duration) }
    let top = waveWindow(melodyStem, from: waveStart(t, samples: melodyStem, note: melody))
    let bottom = waveWindow(bassStem, from: waveStart(t, samples: bassStem))
    drawWave(top, in: CGRect(x: 60, y: 580, width: 960, height: 260), tag: "melody", ctx: ctx)
    drawWave(bottom, in: CGRect(x: 60, y: 900, width: 960, height: 260), tag: "bass", ctx: ctx)
}

/// The melody, chords and bass, then all 3 added up, sample by sample.
func drawSum(_ t: Double, ctx: CGContext) {
    let first = waveStart(t, samples: bassStem)
    let parts = [("melody", melodyStem), ("plus chords", chordStem), ("plus bass", bassStem)]
    let waves = parts.map { waveWindow($0.1, from: first) }
    for (i, part) in parts.enumerated() {
        drawWave(
            waves[i], in: CGRect(x: 60, y: 580 + Double(i) * 180, width: 960, height: 130), tag: part.0, ctx: ctx)
    }
    let sum = waves[0].indices.map { i in waves.reduce(0) { $0 + $1[i] } }
    drawWave(sum, in: CGRect(x: 60, y: 1150, width: 960, height: 300), tag: "added up", ctx: ctx)
}

// MARK: The note lane

/// A note on the lane: its MIDI number, when it starts and how long it sounds, in seconds of the video.
struct LaneNote {
    let note: Int
    let start: Double
    let length: Double
}

/// The melody's notes, the slow ones and then the same ones at full speed.
let melodyLane =
    slowNotes.map { LaneNote(note: $0.note, start: $0.start, length: slowLength) }
    + themeMelody.filter { (WavesCue.melody..<WavesCue.square).contains($0.start) }
    .map { LaneNote(note: $0.note, start: $0.start, length: 0.24) }
    + shapeNotes.map { LaneNote(note: $0.note.note, start: $0.note.start, length: $0.length) }

/// The bass's notes, the root and an octave up in turn.
let bassLane = stride(from: 0.0, to: WavesCue.stacked - duration + 1, by: 0.25).compactMap { at in
    bassNote(at).map { LaneNote(note: $0.note, start: $0.start + duration, length: 0.24) }
}

let laneBox = CGRect(x: 60, y: 1060, width: 960, height: 230)

/// The notes going by like a piano roll: higher notes higher up, each named, the one playing lit.
func drawLane(_ t: Double, _ notes: [LaneNote], ctx: CGContext) {
    let shape = CGPath(roundedRect: laneBox, cornerWidth: 18, cornerHeight: 18, transform: nil)
    ctx.setFillColor(codeBackground.copy(alpha: 0.96)!)
    ctx.addPath(shape)
    ctx.fillPath()
    let playhead = laneBox.minX + 240
    let perSecond = 320.0
    let low = Double(notes.map(\.note).min()!)
    let high = Double(notes.map(\.note).max()!)
    ctx.saveGState()
    ctx.clip(to: laneBox.insetBy(dx: 4, dy: 4))
    for note in notes {
        let x = playhead + (note.start - t) * perSecond
        guard x < laneBox.maxX, x + note.length * perSecond > laneBox.minX else { continue }
        let y = laneBox.maxY - 40 - (Double(note.note) - low) / max(1, high - low) * (laneBox.height - 100)
        let block = CGRect(x: x, y: y - 13, width: note.length * perSecond - 6, height: 26)
        let playing = (note.start..<note.start + note.length).contains(t)
        let colour = playing ? accent : codeGreen.copy(alpha: note.start < t ? 0.35 : 0.8)!
        ctx.setFillColor(colour)
        ctx.addPath(CGPath(roundedRect: block, cornerWidth: 6, cornerHeight: 6, transform: nil))
        ctx.fillPath()
        drawMadeTag(noteName(note.note), centre: CGPoint(x: x + 22, y: y - 34), px: 3, ctx: ctx)
    }
    ctx.restoreGState()
    ctx.setFillColor(pixelCream.copy(alpha: 0.5)!)
    ctx.fill(CGRect(x: playhead - 2, y: laneBox.minY + 8, width: 4, height: laneBox.height - 16))
    ctx.setStrokeColor(codeGreen.copy(alpha: 0.6)!)
    ctx.setLineWidth(4)
    ctx.addPath(shape)
    ctx.strokePath()
}

// MARK: The code

let soundSource = sourceLines("tools/video/sound/main.swift")

/// The expression starting at `from` in the line of the sound program that has `prefix`, split before each top-level
/// " * ", " ? " and " : ", to fit a phone.
func splitLine(containing prefix: String, from: String) -> [String] {
    guard let line = soundSource.first(where: { $0.contains(prefix) }), let start = line.range(of: from) else {
        fatalError("No line in sound/main.swift has \(prefix)")
    }
    var parts: [String] = []
    var depth = 0
    var part = ""
    var rest = line[start.lowerBound...]
    while let c = rest.first {
        if c == "(" { depth += 1 }
        if c == ")" { depth -= 1 }
        if depth < 0 { break }
        if depth == 0, let mark = [" * ", " ? ", " : "].first(where: { rest.hasPrefix($0) }) {
            parts.append(part)
            part = String(mark.dropFirst())
            rest = rest.dropFirst(mark.count)
            continue
        }
        part.append(c)
        rest = rest.dropFirst()
    }
    parts.append(part)
    return [parts[0]] + parts.dropFirst().map { "    " + $0 }
}

let wavesSource = sourceLines("tools/video/2026-12-09-waves.swift")
/// The line in this video's sound that picks a note's shape, split at its ? and :.
let shapeSwitch: [String] = {
    let line = excerpt(wavesSource, from: "let wave = buzzy", count: 1)[0].trimmingCharacters(in: .whitespaces)
    let parts = line.components(separatedBy: " ? ")
    let branches = parts[1].components(separatedBy: " : ")
    return [parts[0], "    ? " + branches[0], "    : " + branches[1]]
}()
/// The bass's note: the bar's root, or an octave up on every other half-beat.
let bassPitch: [String] = {
    let line = excerpt(soundSource, from: "let bassNote = midi(", count: 1)[0]
    let split = line.range(of: "midi(")!.upperBound
    return [String(line[..<split]), "    " + line[split...]]
}()

let codeTop = 1340.0

/// The code behind what's playing: the melody's maths, the arpeggio's 2 shapes, then the bass's pitch.
func drawWavesCode(_ t: Double, ctx: CGContext) {
    let cue = WavesCue.self
    switch t {
    case cue.melody..<cue.square: drawCodePanel(noteLines, top: codeTop, age: t - cue.melody, size: 32, ctx: ctx)
    case cue.square..<cue.drop:
        drawCodePanel(shapeSwitch, top: codeTop, age: t - cue.square, size: 40, ctx: ctx)
        // Once the panel has popped in, so the outline doesn't sit on a panel still growing.
        if t - cue.square > 0.35 { litLine(shapeSwitch, size: 40, index: t < cue.triangle ? 1 : 2, ctx: ctx) }
    case cue.octave..<cue.stacked: drawCodePanel(bassPitch, top: codeTop, age: t - cue.octave, size: 36, ctx: ctx)
    default: break
    }
}

/// An outline round line `index` of a code panel, to show which branch is playing.
func litLine(_ lines: [String], size: Double, index: Int, ctx: CGContext) {
    let row = size * 1.3
    let widest = lines.map { CTLineGetTypographicBounds(codeLine($0, size: size), nil, nil, nil) }.max() ?? 0
    let rect = CGRect(
        x: 540 - widest / 2 - 12, y: codeTop + 20 + Double(index) * row + 4, width: widest + 24, height: row)
    ctx.setStrokeColor(accent)
    ctx.setLineWidth(5)
    ctx.addPath(CGPath(roundedRect: rect, cornerWidth: 10, cornerHeight: 10, transform: nil))
    ctx.strokePath()
}

// MARK: The scene

/// How far the dark of the inside has come up: once the camera is through a cup, until the drop brings it back out.
func insideness(_ t: Double) -> Double {
    let cue = WavesCue.self
    for (into, out) in [(cue.dive, cue.drop), (cue.diveAgain, cue.dropAgain)] where t >= into && t < out {
        return clamp01((t - into - 0.5) / 0.4)
    }
    return 0
}

func wavesScene(_ t: Double) -> Shot {
    let cue = WavesCue.self
    var shot = wavesGinger(t)
    let inside = insideness(t)
    guard inside > 0 else { return shot }
    shot.draw(.screen) { ctx in
        drawRoom(t, alpha: inside, ctx: ctx)
        guard inside == 1 else { return }
        switch t {
        case cue.slow..<cue.drop:
            drawOneWave(t, samples: melodyStem, ctx: ctx)
            drawLane(t, melodyLane, ctx: ctx)
        case cue.bass..<cue.stacked:
            drawOneWave(t, samples: bassStem, ctx: ctx)
            drawLane(t, bassLane, ctx: ctx)
        case cue.stacked..<cue.sum: drawStacked(t, ctx: ctx)
        case cue.sum..<cue.dropAgain: drawSum(t, ctx: ctx)
        default: break
        }
        drawWavesCode(t, ctx: ctx)
    }
    return shot
}

let wavesCaptions: [(Double, String)] = [
    (0, "what my cat\nis *actually* hearing\n~yes, I know that's not\n~where his ears are"),
    (WavesCue.slow, "a note is\njust a *number*"),
    (WavesCue.tighter, "higher note,\n*tighter* wave"),
    (WavesCue.melody, "that's the\n*melody*, as a wave"),
    (WavesCue.square, "a *square* wave\nsounds buzzy"),
    (WavesCue.triangle, "same notes,\na *triangle* sounds soft"),
    (WavesCue.drop, "he can't get\n*enough*"),
    (WavesCue.bassNext, "now the\n*bass*"),
    (WavesCue.bass, "same idea,\n*way* lower"),
    (WavesCue.octave, "same letter,\n*double* the Hz"),
    (WavesCue.stacked, "melody on top,\n*bass* below"),
    (WavesCue.sum, "add them up,\nthat's the *song*"),
    (WavesCue.shapeAgain, ""),
    (WavesCue.dropAgain, "it's all\njust *maths*"),
    (WavesCue.love, "and my cat\n*loves* it"),
]

/// The captions in the pixel look, knocked by the drops, the switch to a triangle and the sum.
let wavesPixelCaptions = PixelCaptions(
    wavesCaptions,
    hits: [(WavesCue.drop, true), (WavesCue.dropAgain, true), (WavesCue.triangle, false), (WavesCue.sum, false)])

#endif

// MARK: - Sound

#if SOUND

/// The melody's first 8 notes, a beat each, in the melody's own square wave but held longer.
func slowMelody() -> Track {
    let track = Track(seconds: WavesCue.melody)
    for note in slowNotes {
        let f = midi(note.note)
        track.add(at: note.start, length: slowLength, gain: 0.07) { u in
            square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 3)
        }
    }
    return track
}

/// The melody's first bar as a square wave, then as a triangle. The triangle is louder, so the 2 sound as loud as
/// each other and only their shape differs.
func shapeMelody() -> Track {
    let track = Track(seconds: WavesCue.drop)
    for (note, length) in shapeNotes {
        let f = midi(note.note)
        let buzzy = note.start < WavesCue.triangle
        track.add(at: note.start, length: length, gain: buzzy ? 0.07 : 0.12) { u in
            let x = u * f
            let wave = buzzy ? square(x) : triangle(x)
            return wave * min(1, u * 200) * exp(-u * 3)
        }
    }
    return track
}

/// The waves video's music. The first time through: the theme, the melody's first notes slowly over the drums, the
/// melody and drums, the same notes as a square and then a triangle, then the theme from the drop. The second: the bass and drums, the melody back in, then the theme.
func wavesSoundtrack(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let cue = WavesCue.self
    let track = Track(seconds: 2 * duration)
    let theme = music(parts)
    track.mix(theme, from: 0, length: cue.slow, at: 0)
    track.mix(music(parts.intersection([.drums])), from: cue.slow, length: cue.melody - cue.slow, at: cue.slow)
    if parts.contains(.melody) {
        track.mix(slowMelody(), from: cue.slow, length: cue.melody - cue.slow, at: cue.slow)
    }
    let melody = music(parts.intersection([.melody, .drums]))
    track.mix(melody, from: cue.melody, length: cue.square - cue.melody, at: cue.melody)
    // The drums and the hush's riser under the 2 shapes, and nothing else.
    let backing = music(parts.intersection([.drums, .transitions]))
    track.mix(backing, from: cue.square, length: cue.drop - cue.square, at: cue.square)
    if parts.contains(.melody) {
        track.mix(shapeMelody(), from: cue.square, length: cue.drop - cue.square, at: cue.square)
    }
    track.mix(theme, from: cue.drop, length: duration - cue.drop, at: cue.drop)

    let bass = music(parts.intersection([.drums, .bass, .transitions]))
    track.mix(bass, from: 0, length: cue.stacked - cue.bass, at: cue.bass)
    let underMelody = music(parts.intersection([.drums, .bass, .melody, .transitions]))
    track.mix(underMelody, from: cue.stacked - duration, length: cue.sum - cue.stacked, at: cue.stacked)
    track.mix(theme, from: cue.sum - duration, length: 2 * duration - cue.sum, at: cue.sum)
    return track
}

extension Effects {
    /// The waves video's sound effects.
    func waves() {
        let cue = WavesCue.self
        for dive in [cue.dive, cue.diveAgain] { whoosh(dive, length: 0.5, gain: 0.45) }
        for panel in [cue.melody, cue.square, cue.octave, cue.stacked, cue.sum] { pop(panel, 0.9) }
        for drop in [cue.drop, cue.dropAgain] { sparkle(drop) }
    }
}

#endif
