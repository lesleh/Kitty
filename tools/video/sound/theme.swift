// The theme's parts, in the chiptune sounds chosen on 19 December 2026: disco drums, a syncopated bass, a
// galloping arpeggio and the tune on an NES-style triangle. The building blocks here also make every variation in
// the theme mixer (tools/video/mixer), which plays them against each other.

import Foundation

/// Which sound of the theme to play. The music and waves videos draw the parts they play, so they keep `.original`.
enum ThemeVersion {
    /// The parts before 19 December 2026: four on the floor, an octave bounce, an up-down arpeggio and a pulse tune.
    case original
    case current
}

extension Track {
    /// Adds another track of the same length, sample by sample.
    func add(_ other: Track) {
        for i in samples.indices where i < other.samples.count { samples[i] += other.samples[i] }
    }
}

/// Each bar of the theme lasts 2 seconds, so the grids below divide 2 seconds into slots.
let themeBars = Int(duration / 2)
let themeBreakdown = Music.breakdown..<Music.drop

/// 1 while `u` is under `length`, then a straight fade to 0 over `fade` seconds.
func release(_ u: Double, _ length: Double, _ fade: Double) -> Double {
    u < length ? 1 : max(0, 1 - (u - length) / fade)
}

/// A slight wobble in pitch that starts once a note has sounded for a moment, as in game music.
func delayedVibrato(_ u: Double, depth: Double = 0.004) -> Double {
    1 + depth * sin(2 * .pi * 5.5 * u) * min(1, u / 0.3)
}

/// A volume envelope stepped like a game console's: 16 levels, changed 60 times a second. It rises over `attack`,
/// falls to `sustain`, and fades out after `hold`.
func chipEnvelope(_ u: Double, hold: Double, sustain: Double = 0.6, fall: Double = 6, attack: Double = 0.004) -> Double
{
    let frame = (u * 60).rounded(.down) / 60
    let level = (sustain + (1 - sustain) * exp(-frame * fall)) * release(frame, hold, 0.05)
    return min(1, u / attack) * (max(0, min(1, level)) * 15).rounded() / 15
}

/// A triangle in 16 steps, as the NES's triangle channel plays it, so it buzzes faintly.
func steppedTriangle(_ phase: Double) -> Double {
    ((triangle(phase) + 1) / 2 * 15).rounded() / 15 * 2 - 1
}

// MARK: - Drums

/// The synth drum sounds. The kick, clap and hat are the theme's since the soft change of 19 December 2026.
/// Low-pass filters in a row. Each stage makes the cut above `cutoff` 6 dB an octave steeper.
struct LowPassChain {
    var stages: [LowPass]

    init(_ count: Int) { stages = Array(repeating: LowPass(), count: count) }

    mutating func callAsFunction(_ x: Double, cutoff: Double) -> Double {
        var y = x
        for i in stages.indices { y = stages[i](y, cutoff: cutoff) }
        return y
    }
}

enum SynthDrum {
    static func kick(_ at: Double, _ gain: Double, _ track: Track) {
        let sound = glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) }
        track.add(at: at, length: 0.2, gain: 0.55 * gain, sound)
    }

    static func clap(_ at: Double, _ gain: Double, _ track: Track) { clap(at, gain, track, cutoff: 4500, stages: 1) }

    static func clap(_ at: Double, _ gain: Double, _ track: Track, cutoff: Double, stages: Int) {
        var noise = Noise(state: Seed.clap)
        var previous = 0.0
        var filter = LowPassChain(stages)
        track.add(at: at, length: 0.18, gain: 0.2 * gain) { u in
            let n = noise.next()
            defer { previous = n }
            return filter(n - previous, cutoff: cutoff) * 1.6 * exp(-u * 22)
        }
    }

    static func hat(_ at: Double, _ gain: Double, _ track: Track) { hat(at, gain, track, cutoff: 9000, stages: 1) }

    static func hat(_ at: Double, _ gain: Double, _ track: Track, cutoff: Double, stages: Int) {
        var noise = Noise(state: Seed.hat)
        var previous = 0.0
        var filter = LowPassChain(stages)
        track.add(at: at, length: 0.05, gain: 0.04 * gain) { u in
            let n = noise.next()
            defer { previous = n }
            return filter(n - previous, cutoff: cutoff) * exp(-u * 90)
        }
    }

    static func openHat(_ at: Double, _ gain: Double, _ track: Track) {
        openHat(at, gain, track, cutoff: 8000, decay: 12, stages: 1)
    }

    static func openHat(_ at: Double, _ gain: Double, _ track: Track, cutoff: Double, decay: Double, stages: Int) {
        var noise = Noise(state: Seed.hat)
        var previous = 0.0
        var filter = LowPassChain(stages)
        track.add(at: at, length: 0.3, gain: 0.035 * gain) { u in
            let n = noise.next()
            defer { previous = n }
            return filter(n - previous, cutoff: cutoff) * min(1, u * 400) * exp(-u * decay)
        }
    }
}

typealias DrumSound = (Double, Double, Track) -> Void

/// How bright the clap and hats are: each one's low-pass cutoff, how many filter stages cut above it, how fast the
/// open hat dies away, and the hats' level. Their noise rises 6 dB an octave, so one stage only stops it rising.
struct DrumTone {
    var stages: Int
    var clap: Double
    var hat: Double
    var openHat: Double
    var openHatDecay: Double
    var hats: Double

    /// The disco drums as first chosen, which the user found a little harsh.
    static let bright = DrumTone(stages: 1, clap: 4500, hat: 9000, openHat: 8000, openHatDecay: 12, hats: 1)
    static let soft = DrumTone(stages: 2, clap: 3500, hat: 7000, openHat: 6000, openHatDecay: 16, hats: 0.9)
    static let softer = DrumTone(stages: 3, clap: 2500, hat: 5000, openHat: 4000, openHatDecay: 20, hats: 0.8)
}

/// A drum pattern: a string of slots for each drum, 16 to a bar. "x" is a hit and "o" a softer one. A string
/// longer than one bar repeats every few bars, such as a 4-bar phrase with a fill at its end.
struct Groove {
    var lines: [(sound: DrumSound, slots: String, gain: Double)]
}

/// The groove through the theme, silent in the breakdown.
func drumTrack(_ groove: Groove) -> Track {
    let track = Track(seconds: duration)
    let slot = 2.0 / 16
    for line in groove.lines {
        let slots = Array(line.slots)
        for bar in 0..<themeBars {
            for i in 0..<16 {
                let c = slots[(bar * 16 + i) % slots.count]
                let at = Double(bar) * 2 + Double(i) * slot
                guard c != ".", !themeBreakdown.contains(at) else { continue }
                line.sound(at, line.gain * (c == "o" ? 0.45 : 1), track)
            }
        }
    }
    return track
}

enum Grooves {
    static let fourOnTheFloor = Groove(lines: [
        (SynthDrum.kick, "x...x...x...x...", 1),
        (SynthDrum.clap, "....x.......x...", 1),
        (SynthDrum.hat, "..x...x...x...x.", 1),
    ])
    /// Four on the floor with an open hat on every off-beat, as in disco, or a closed hat with `closedHats`.
    static func disco(_ tone: DrumTone, closedHats: Bool = false) -> Groove {
        let openHat: DrumSound = {
            SynthDrum.openHat($0, $1, $2, cutoff: tone.openHat, decay: tone.openHatDecay, stages: tone.stages)
        }
        let hat: DrumSound = { SynthDrum.hat($0, $1, $2, cutoff: tone.hat, stages: tone.stages) }
        return Groove(lines: [
            (SynthDrum.kick, "x...x...x...x...", 1),
            ({ SynthDrum.clap($0, $1, $2, cutoff: tone.clap, stages: tone.stages) }, "....x.......x...", 1),
            (closedHats ? hat : openHat, "..x...x...x...x.", (closedHats ? 1.6 : 0.9) * tone.hats),
            (hat, "o...o...o...o...", tone.hats),
        ])
    }
    /// The clap only on beat 3, so the beat feels half as fast while the tune keeps its pace.
    static let halfTime = Groove(lines: [
        (SynthDrum.kick, "x.........x.....", 1),
        (SynthDrum.clap, "........x.......", 1.2),
        (SynthDrum.hat, "x.o.x.o.x.o.x...", 1.4),
        (SynthDrum.openHat, "..............x.", 1),
    ])
}

// MARK: - Bass

enum BassSound { case triangle, square, slide }

/// One bar of a bassline: each note's slot (16 to a bar), semitones above the chord's root, and slots held. It gets
/// the chord's third, in semitones.
typealias BassBar = (_ third: Int) -> [(slot: Int, offset: Int, held: Int)]

/// The chord's third above `root`, found by pitch class, since some chords are stored with another note lowest.
func thirdAbove(_ root: Int, _ chord: [Int]) -> Int {
    chord.map { (($0 - root) % 12 + 12) % 12 }.first { $0 == 3 || $0 == 4 } ?? 4
}

/// The bassline through the theme, silent in the breakdown. Triangle is the NES's bass channel, square the Game
/// Boy's pulse channel through a low-pass, and slide is the triangle gliding from each note into the next.
func bassline(_ bar: BassBar, sound: BassSound = .triangle, gain: Double = 1) -> Track {
    let track = Track(seconds: duration)
    let slot = 2.0 / 16
    var previous: Double?
    for b in 0..<themeBars {
        let root = Score.roots[Score.form[b]]
        for note in bar(thirdAbove(root, Score.chords[Score.form[b]])) {
            let at = Double(b) * 2 + Double(note.slot) * slot
            guard !themeBreakdown.contains(at) else {
                previous = nil
                continue
            }
            let f = midi(root + note.offset)
            let length = Double(note.held) * slot * 0.92
            let decay = 6 * 0.24 / max(0.24, length)
            // A 3-millisecond fade-in, because a triangle wave starts at its peak and would click.
            switch sound {
            case .triangle:
                track.add(at: at, length: length + 0.02, gain: 0.24 * gain) { u in
                    triangle(u * f) * min(1, u * 333) * exp(-u * decay) * release(u, length, 0.02)
                }
            case .square:
                var first = LowPass()
                var second = LowPass()
                track.add(at: at, length: length + 0.02, gain: 0.13 * gain) { u in
                    let tone = second(first(pulse(u * f, freq: f), cutoff: 900), cutoff: 900)
                    return tone * min(1, u * 333) * exp(-u * decay) * release(u, length, 0.02)
                }
            case .slide:
                let start = previous ?? f
                var phase = 0.0
                track.add(at: at, length: length + 0.02, gain: 0.24 * gain) { u in
                    phase += (start + (f - start) * min(1, u / 0.04)) / sampleRate
                    return triangle(phase) * min(1, u * 333) * exp(-u * decay) * release(u, length, 0.02)
                }
            }
            previous = f
        }
    }
    return track
}

/// A bar of 8th notes, at these offsets from the root.
func eighths(_ offsets: [Int]) -> BassBar {
    { _ in offsets.enumerated().map { (slot: $0.offset * 2, offset: $0.element, held: 2) } }
}

/// The same notes every bar.
func everyBar(_ notes: [(slot: Int, offset: Int, held: Int)]) -> BassBar { { _ in notes } }

enum Basslines {
    /// The root, held, then 4 short notes in the gaps the kick and the tune leave, the last leading into the next bar.
    static let syncopated = everyBar([(0, 0, 5), (6, 0, 2), (8, 12, 3), (11, 7, 3), (14, 0, 2)])
    static let octaveBounce = eighths([0, 12, 0, 12, 0, 12, 0, 12])
}

// MARK: - Chords

/// An arpeggio: `path` walks the chord's 3 notes and the same 3 an octave up (0 to 5), one step per slot, `perBar`
/// slots to a bar, in a thin pulse, or a quiet triangle in the breakdown. "." in `rhythm` rests on that slot.
func arpeggio(_ path: [Int], perBar: Int = 16, rhythm: String? = nil, gain: Double = 1) -> Track {
    let track = Track(seconds: duration)
    let slot = 2.0 / Double(perBar)
    let rests = rhythm.map(Array.init)
    let length = min(0.24, slot * 0.96)
    let decay = 18 * 0.12 / length
    for bar in 0..<themeBars {
        let chord = Score.chords[Score.form[bar]]
        let tones = chord + chord.map { $0 + 12 }
        for i in 0..<perBar {
            if let rests, rests[i % rests.count] == "." { continue }
            let at = Double(bar) * 2 + Double(i) * slot
            let f = midi(tones[path[i % path.count]] + 12)
            let quiet = themeBreakdown.contains(at)
            var filter = LowPass()
            track.add(at: at, length: length, gain: (quiet ? 0.08 : 0.05) * gain) { u in
                (quiet ? triangle(u * f) : filter(pulse(u * f, freq: f, duty: 0.25), cutoff: 2500)) * exp(-u * decay)
            }
        }
    }
    return track
}

enum Arpeggios {
    /// An 8th then two 16ths, climbing through the chord and back.
    static func gallop(gain: Double = 1) -> Track {
        arpeggio([0, 0, 1, 2, 2, 2, 3, 4, 4, 4, 5, 3, 3, 3, 2, 1], rhythm: "x.xx", gain: gain)
    }
}

// MARK: - Melody

/// One tune note: when it starts, its frequency, how long until the next, and the note before if it runs into it.
struct TuneNote {
    let at: Double
    let f: Double
    let length: Double
    let previous: Double?
}

/// The tune's notes an `octave` up, as the theme plays them, skipping the breakdown.
func tuneNotes(octave: Int = 1) -> [TuneNote] {
    var notes: [TuneNote] = []
    var last: (end: Double, f: Double)?
    for bar in 0..<themeBars {
        for n in Score.tune(bar: bar) where !themeBreakdown.contains(n.at) {
            let f = midi(n.note + 12 * octave)
            let previous = last.flatMap { abs($0.end - n.at) < 0.01 ? $0.f : nil }
            notes.append(TuneNote(at: n.at, f: f, length: n.length, previous: previous))
            last = (n.at + n.length, f)
        }
    }
    return notes
}

/// The tune with each note made by `voice`, which gets the note and returns its sound. A note lasts `hold` of the
/// time until the next, plus `tail` seconds.
func tune(
    gain: Double, hold: Double = 0.9, tail: Double = 0.06, octave: Int = 1,
    _ voice: (TuneNote) -> (Double) -> Double
) -> Track {
    let track = Track(seconds: duration)
    for n in tuneNotes(octave: octave) {
        track.add(at: n.at, length: n.length * hold + tail, gain: gain, voice(n))
    }
    return track
}

// MARK: - The tune's ornaments

/// One note of the tune with its ornaments, as the theme plays it and the mixer's spiced options change it.
struct SpiceNote {
    var note: Int
    /// Bends up into pitch from a semitone below.
    var bend = false
    /// Drops away in pitch at its end.
    var fall = false
    /// Semitones below the note to cycle through 60 times a second, the chip way to play a chord on one voice.
    var chord: [Int] = []
    var gain = 1.0
}

/// A bar of the tune on a grid of 32nd notes, 32 to a bar.
typealias TuneBar = [Int: SpiceNote]

/// The tune as the score writes it, one bar per bar of the form.
func plainTune() -> [TuneBar] {
    Score.form.map { chord in
        var bar: TuneBar = [:]
        for (step, note) in Score.melody[chord].enumerated() {
            if let note { bar[step * 4] = SpiceNote(note: note) }
        }
        return bar
    }
}

/// The theme's chord under bar `b`.
func chordUnder(_ b: Int) -> [Int] { Score.chords[Score.form[b]] }

/// The next note of F major, the theme's key, up (1) or down (-1) from `note`.
func scaleStep(_ note: Int, _ direction: Int) -> Int {
    let key: Set<Int> = [0, 2, 4, 5, 7, 9, 10]
    var n = note + direction
    while !key.contains((n % 12 + 12) % 12) { n += direction }
    return n
}

/// A quick note a step below each bar's first note and each beat 3 note, just before it.
func graceNotes(_ tune: [TuneBar], bars: Range<Int> = 0..<10) -> [TuneBar] {
    var out = tune
    for b in bars {
        if b < 9, let next = tune[b + 1][0], !out[b].keys.contains(where: { $0 >= 28 }) {
            out[b][30] = SpiceNote(note: scaleStep(next.note, -1))
        }
        if let third = tune[b][16], !out[b].keys.contains(where: { $0 > 12 && $0 < 16 }) {
            out[b][14] = SpiceNote(note: scaleStep(third.note, -1))
        }
    }
    return out
}

/// The turnaround climbs in 16ths, up to C and back, then B into the C that opens bar 1.
func turnaroundRun(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    let run = [67, 69, 70, 72, 70, 69, 70, 71]
    out[9] = [0: SpiceNote(note: 67), 8: SpiceNote(note: 64)]
    for (i, note) in run.enumerated() { out[9][16 + i * 2] = SpiceNote(note: note) }
    return out
}

/// Plays `tune` in the theme's NES triangle, each bar `octaves` up (1 is the theme's own octave). With `swing`, the
/// second 8th of each beat comes late, at two thirds of the beat.
func spicedTune(
    _ tune: [TuneBar], octaves: [Int] = Array(repeating: 1, count: 10), swing: Bool = false, gain: Double = 1
) -> Track {
    let track = Track(seconds: duration)
    let slot = 2.0 / 32
    var notes: [(at: Double, f: Double, n: SpiceNote)] = []
    for (b, bar) in tune.enumerated() {
        for (s, n) in bar.sorted(by: { $0.key < $1.key }) {
            let p = Double(s % 8)
            let inBeat = !swing ? p : p < 4 ? p * 4 / 3 : 16.0 / 3 + (p - 4) * 2 / 3
            notes.append((Double(b) * 2 + (Double(s - s % 8) + inBeat) * slot, midi(n.note + 12 * octaves[b]), n))
        }
    }
    for (i, note) in notes.enumerated() where !themeBreakdown.contains(note.at) {
        let next = i + 1 < notes.count ? notes[i + 1].at : duration + notes[0].at
        // The theme's longest gap is 1.25 s, into the drop, so no note is held past that.
        let length = min(next - note.at, 1.25)
        let n = note.n
        var phase = 0.0
        track.add(at: note.at, length: length * 0.9 + 0.06, gain: 0.16 * gain * n.gain) { u in
            let bend = n.bend ? pow(2, -1.0 / 12 * max(0, 1 - u / 0.06)) : 1
            let fallen = max(0, (u - length * 0.4) / (length * 0.5))
            let fall = n.fall ? pow(2, -12 * fallen * fallen / 12) : 1
            let step = Int(u * 60) % (n.chord.count + 1)
            let chord = step == 0 ? 1 : pow(2, -Double(n.chord[step - 1]) / 12)
            phase += note.f * bend * fall * chord * delayedVibrato(u, depth: 0.005) / sampleRate
            return steppedTriangle(phase) * min(1, u / 0.003) * release(u, length * 0.9, 0.01)
        }
    }
    return track
}

enum Tunes {
    /// The NES triangle channel: no volume control, so each note plays at full level and stops.
    static func nesTriangle(gain: Double = 1) -> Track {
        tune(gain: 0.16 * gain) { n in
            var phase = 0.0
            return { u in
                phase += n.f * delayedVibrato(u, depth: 0.005) / sampleRate
                return steppedTriangle(phase) * min(1, u / 0.003) * release(u, n.length * 0.9, 0.01)
            }
        }
    }
}

/// The theme's current parts, at the levels they were matched to in the mixer.
enum Theme {
    static func drums() -> Track { drumTrack(Grooves.disco(.soft)) }
    static func bass() -> Track { bassline(Basslines.syncopated, gain: 1.06) }
    static func chords() -> Track { Arpeggios.gallop(gain: 1.15) }
    /// The tune's level, matched in the mixer.
    static let melodyLevel = 0.73
    /// The tune with grace notes and the turnaround run, on the NES triangle.
    static func melody() -> Track { spicedTune(turnaroundRun(graceNotes(plainTune())), gain: melodyLevel) }
}
