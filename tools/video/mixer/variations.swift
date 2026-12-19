// Variations of each part of the theme, for theme-mixer.sh to write and the mixer page to play against each other.
// The tune's notes change only in the options marked Spice, which keep its shape. Every option is chiptune, and
// the first in each row is the theme's current part.

import Foundation

/// One option in a row of the mixer.
struct Variation {
    let id: String
    let label: String
    let make: () -> Track
}

/// One row of the mixer: a part and its options, the theme's own first.
struct MixerRow {
    let part: String
    let options: [Variation]
}

// MARK: - Drums

/// One groove until `at`, another after it.
func splice(_ first: Track, _ second: Track, at: Double) -> Track {
    let track = Track(seconds: duration)
    let cut = Int(at * sampleRate)
    for i in track.samples.indices { track.samples[i] = i < cut ? first.samples[i] : second.samples[i] }
    return track
}

let drumOptions = [
    Variation(id: "drums-disco", label: "Theme: disco open hats, softened") { Theme.drums() },
    Variation(id: "drums-disco-bright", label: "Before: disco open hats, brighter") {
        drumTrack(Grooves.disco(.bright))
    },
    Variation(id: "drums-disco-softer", label: "Disco open hats, softer still") { drumTrack(Grooves.disco(.softer)) },
    Variation(id: "drums-disco-closed", label: "Disco with closed hats, softened") {
        drumTrack(Grooves.disco(.soft, closedHats: true))
    },
    Variation(id: "drums-four", label: "Before: four on the floor") { music([.drums], version: .original) },
    Variation(id: "drums-halftime", label: "Half time") { drumTrack(Grooves.halfTime) },
    Variation(id: "drums-fills", label: "16th hats, fill every 4 bars") {
        let fill = String(repeating: "....x.......x...", count: 3) + "....x.......xoox"
        return drumTrack(
            Groove(lines: [
                (SynthDrum.kick, "x...x...x...x...", 1), (SynthDrum.clap, fill, 1),
                (SynthDrum.hat, "oox.oox.oox.oox.", 1),
            ]))
    },
    Variation(id: "drums-halftime-busy", label: "Half time, busier") {
        drumTrack(
            Groove(lines: [
                (SynthDrum.kick, "x.........x....o", 1), (SynthDrum.clap, "........x.......", 1.2),
                (SynthDrum.hat, "xoooxoooxoooxo..", 1.2), (SynthDrum.openHat, "..............x.", 1),
            ]))
    },
    Variation(id: "drums-half-then-four", label: "Half time, then four on the floor at the drop") {
        splice(drumTrack(Grooves.halfTime), drumTrack(Grooves.fourOnTheFloor), at: Music.drop)
    },
    Variation(id: "drums-four-then-half", label: "Four on the floor, then half time at the drop") {
        splice(drumTrack(Grooves.fourOnTheFloor), drumTrack(Grooves.halfTime), at: Music.drop)
    },
    Variation(id: "drums-minimal", label: "Kick and clap only") {
        drumTrack(Groove(lines: [(SynthDrum.kick, "x...x...x...x...", 1), (SynthDrum.clap, "....x.......x...", 1)]))
    },
]

// MARK: - Bass

/// Chord notes on beats 1 and 3, in-key passing notes between, each bar stepping into the next root. Every note
/// was checked against the tune: none is a semitone from it.
func walkingBass() -> Track {
    let line: [[Int]] = [
        [53, 55, 57, 58], [60, 55, 52, 48], [50, 48, 45, 48], [46, 50, 53, 55], [53, 55, 57, 58],
        [60, 55, 52, 48], [50, 48, 45, 48], [46, 48, 50, 53], [55, 57, 58, 62], [60, 58, 55, 52],
    ]
    var bar = -1
    func next(_ third: Int) -> [(slot: Int, offset: Int, held: Int)] {
        bar += 1
        let root = Score.roots[Score.form[bar]]
        var notes: [(slot: Int, offset: Int, held: Int)] = []
        for (i, note) in line[bar].enumerated() { notes.append((i * 4, note - root, 4)) }
        return notes
    }
    return bassline(next)
}

func makeBassOptions() -> [Variation] {
    var disco: [(slot: Int, offset: Int, held: Int)] = []
    for i in 0..<16 { disco.append((i, i % 2 * 12, 1)) }
    var gallop: [(slot: Int, offset: Int, held: Int)] = []
    for beat in 0..<4 { gallop += [(beat * 4, 0, 2), (beat * 4 + 2, 0, 1), (beat * 4 + 3, 12, 1)] }
    let climb: BassBar = { third in eighths([0, third, 7, 12, 0, third, 7, 12])(third) }
    let options: [(String, String, () -> Track)] = [
        ("syncopated", "Theme: syncopated", Theme.bass),
        ("octave-bounce", "Before: octave bounce", { music([.bass], version: .original) }),
        ("square-bounce", "Octave bounce, square", { bassline(Basslines.octaveBounce, sound: .square) }),
        ("sliding-bounce", "Octave bounce, sliding", { bassline(Basslines.octaveBounce, sound: .slide) }),
        ("root-8ths", "Root in 8ths", { bassline(eighths(Array(repeating: 0, count: 8))) }),
        ("root-quarters", "Root in quarters", { bassline(everyBar([(0, 0, 4), (4, 0, 4), (8, 0, 4), (12, 0, 4)])) }),
        ("whole-notes", "One note a bar", { bassline(everyBar([(0, 0, 16)])) }),
        ("root-fifth-halves", "Root, then fifth", { bassline(everyBar([(0, 0, 8), (8, 7, 8)])) }),
        ("root-fifth", "Root and fifth", { bassline(everyBar([(0, 0, 4), (4, 7, 4), (8, 12, 4), (12, 7, 4)])) }),
        ("rolling", "Rolling root, fifth, octave", { bassline(eighths([0, 7, 12, 7, 0, 7, 12, 7])) }),
        ("chord-climb", "Chord climb", { bassline(climb) }),
        ("disco-16ths", "Disco octaves in 16ths", { bassline(everyBar(disco)) }),
        ("gallop", "Gallop", { bassline(everyBar(gallop)) }),
        ("332", "3+3+2", { bassline(everyBar([(0, 0, 6), (6, 0, 6), (12, 12, 4)])) }),
        ("off-beat", "Off-beat only", { bassline(everyBar([(2, 12, 2), (6, 12, 2), (10, 12, 2), (14, 12, 2)])) }),
        ("walking", "Walking", walkingBass),
    ]
    return options.map { Variation(id: "bass-\($0.0)", label: $0.1, make: $0.2) }
}

// MARK: - Chords

/// Chord notes played together on the slots `rhythm` marks, in a filtered square with a console envelope.
func chipChords(_ rhythm: String, length: Double, gain: Double) -> Track {
    let track = Track(seconds: duration)
    let slots = Array(rhythm)
    let slot = 2.0 / Double(slots.count)
    for bar in 0..<themeBars {
        for (i, c) in slots.enumerated() where c != "." {
            let at = Double(bar) * 2 + Double(i) * slot
            let level = gain * (themeBreakdown.contains(at) ? 0.6 : 1)
            for note in Score.chords[Score.form[bar]] {
                let f = midi(note)
                var filter = LowPass()
                track.add(at: at, length: length + 0.05, gain: level) { u in
                    filter(pulse(u * f, freq: f), cutoff: 2200) * chipEnvelope(u, hold: length, sustain: 0.4, fall: 10)
                }
            }
        }
    }
    return track
}

/// The classic chiptune chord: one channel flicks through the 3 notes 60 times a second, so they sound together.
func fastChipChords() -> Track {
    let track = Track(seconds: duration)
    for bar in 0..<themeBars {
        let chord = Score.chords[Score.form[bar]].map { midi($0 + 12) }
        for beat in 0..<4 {
            let at = Double(bar) * 2 + Double(beat) * 0.5
            var phase = 0.0
            var filter = LowPass()
            track.add(at: at, length: 0.45, gain: themeBreakdown.contains(at) ? 0.035 : 0.05) { u in
                let f = chord[Int(u * 60) % 3]
                phase += f / sampleRate
                let tone = filter(pulse(phase, freq: f, duty: 0.25), cutoff: 2500)
                return tone * chipEnvelope(u, hold: 0.4, sustain: 0.35, fall: 8)
            }
        }
    }
    return track
}

/// Low, high, middle, high in 8ths, in a rounder voice: part triangle, part filtered square.
func brokenChords() -> Track {
    let track = Track(seconds: duration)
    for bar in 0..<themeBars {
        let chord = Score.chords[Score.form[bar]]
        let tones = chord + chord.map { $0 + 12 }
        for (i, pick) in [0, 2, 4, 2, 1, 2, 4, 2].enumerated() {
            let at = Double(bar) * 2 + Double(i) * 0.25
            let f = midi(tones[pick])
            var filter = LowPass()
            track.add(at: at, length: 0.3, gain: themeBreakdown.contains(at) ? 0.05 : 0.07) { u in
                let tone = 0.6 * triangle(u * f) + 0.4 * pulse(u * f, freq: f)
                return filter(tone, cutoff: 1800) * min(1, u * 300) * exp(-u * 7)
            }
        }
    }
    return track
}

func makeChordOptions() -> [Variation] {
    let options: [(String, String, () -> Track)] = [
        ("gallop", "Theme: gallop", Theme.chords),
        ("updown", "Before: up-down", { music([.chords], version: .original) }),
        ("downup", "Down-up", { arpeggio([5, 4, 3, 2, 1, 0, 1, 2]) }),
        ("up", "Up", { arpeggio([0, 1, 2, 3, 4, 5, 3, 4]) }),
        ("down", "Down", { arpeggio([5, 4, 3, 2, 1, 0, 2, 1]) }),
        ("up-4", "Up, 4 notes", { arpeggio([0, 1, 2, 3]) }),
        ("down-4", "Down, 4 notes", { arpeggio([3, 2, 1, 0]) }),
        // Low, high, middle, high: the left-hand pattern in Classical piano music.
        ("alberti", "Alberti", { arpeggio([0, 2, 1, 2]) }),
        ("top-pedal", "Top note pedal", { arpeggio([0, 5, 1, 5, 2, 5, 1, 5]) }),
        ("root-pedal", "Root pedal", { arpeggio([0, 3, 0, 4, 0, 5, 0, 4]) }),
        ("zigzag", "Zigzag", { arpeggio([0, 2, 1, 3, 2, 4, 3, 5]) }),
        ("outside-in", "Outside in", { arpeggio([0, 5, 1, 4, 2, 3, 1, 4]) }),
        ("updown-8ths", "Up-down in 8ths", { arpeggio([0, 1, 2, 3, 4, 3, 2, 1], perBar: 8) }),
        ("triplets", "Triplets", { arpeggio([0, 1, 2, 3, 4, 5, 3, 2, 1, 0, 1, 2], perBar: 12) }),
        ("fast-arp", "Fast chip chord", fastChipChords),
        ("stabs-on-beat", "Stabs on the beat", { chipChords("x...x...x...x...", length: 0.14, gain: 0.022) }),
        ("stabs-off-beat", "Stabs off the beat", { chipChords("..x...x...x...x.", length: 0.12, gain: 0.025) }),
        ("stabs-332", "Stabs, 3+3+2", { chipChords("x.....x.....x...", length: 0.2, gain: 0.02) }),
        ("held", "Held chords", { chipChords("x...............", length: 1.8, gain: 0.014) }),
        ("broken-8ths", "Broken chords, 8ths", brokenChords),
    ]
    return options.map { Variation(id: "chords-\($0.0)", label: $0.1, make: $0.2) }
}

// MARK: - Melody

/// A filtered square with the vibrato, through `envelope`.
func squareTune(gain: Double, cutoff: Double = 4500, _ envelope: @escaping (TuneNote, Double) -> Double) -> Track {
    tune(gain: gain) { n in
        var filter = LowPass()
        return { u in filter(pulse(u * n.f * delayedVibrato(u), freq: n.f), cutoff: cutoff) * envelope(n, u) }
    }
}

/// The Game Boy's wave channel: 32 steps of 4 bits, here a rounded wave with a little second harmonic.
let gameBoyWave: [Double] = (0..<32).map { i in
    let x = 2 * Double.pi * Double(i) / 32
    let v = sin(x) + 0.25 * sin(2 * x)
    return ((v / 1.2 + 1) / 2 * 15).rounded() / 15 * 2 - 1
}

func gameBoyTune() -> Track {
    tune(gain: 0.15) { n in
        var phase = 0.0
        var filter = LowPass()
        return { u in
            phase += n.f * delayedVibrato(u) / sampleRate
            let step = gameBoyWave[Int((phase - phase.rounded(.down)) * 32) % 32]
            return filter(step, cutoff: 6000) * chipEnvelope(u, hold: n.length * 0.9, sustain: 0.75)
        }
    }
}

/// The pulse width sweeps from square to thin and back, as on the Commodore 64, so each note shimmers.
func pulseSweepTune() -> Track {
    tune(gain: 0.11) { n in
        var phase = 0.0
        var filter = LowPass()
        return { u in
            phase += n.f * delayedVibrato(u) / sampleRate
            let duty = 0.32 + 0.16 * cos(2 * .pi * 2.2 * u)
            return filter(pulse(phase, freq: n.f, duty: duty), cutoff: 4000) * chipEnvelope(u, hold: n.length * 0.9)
        }
    }
}

/// Each note bends up into pitch from a semitone below.
func slideInTune() -> Track {
    tune(gain: 0.1) { n in
        var phase = 0.0
        var filter = LowPass()
        return { u in
            let f = n.f * pow(2, -1.0 / 12 * max(0, 1 - u / 0.05)) * delayedVibrato(u)
            phase += f / sampleRate
            return filter(pulse(phase, freq: f), cutoff: 4000) * chipEnvelope(u, hold: n.length * 0.9)
        }
    }
}

/// Each note slides from the one before, as a single console channel can.
func portamentoTune() -> Track {
    tune(gain: 0.1) { n in
        var phase = 0.0
        var filter = LowPass()
        let start = n.previous ?? n.f
        return { u in
            let f = (start + (n.f - start) * min(1, u / 0.07)) * delayedVibrato(u)
            phase += f / sampleRate
            return filter(pulse(phase, freq: f), cutoff: 4000) * chipEnvelope(u, hold: n.length * 0.97, sustain: 0.7)
        }
    }
}

/// 2 square channels a few cents apart, so the tune gets a slow chorus.
func detunedTune() -> Track {
    tune(gain: 0.07) { n in
        var a = 0.0
        var b = 0.0
        var filter = LowPass()
        return { u in
            a += n.f * 1.0035 / sampleRate
            b += n.f * 0.9965 / sampleRate
            let pair = pulse(a, freq: n.f) + pulse(b, freq: n.f)
            return filter(pair, cutoff: 4000) * chipEnvelope(u, hold: n.length * 0.9)
        }
    }
}

/// A square with the NES triangle an octave under it.
func squareAndTriangleTune() -> Track {
    tune(gain: 0.09) { n in
        var filter = LowPass()
        var phase = 0.0
        return { u in
            phase += n.f / 2 / sampleRate
            let square = filter(pulse(u * n.f * delayedVibrato(u), freq: n.f), cutoff: 4000)
            let low = steppedTriangle(phase) * release(u, n.length * 0.9, 0.01)
            return (0.6 * square * chipEnvelope(u, hold: n.length * 0.9) + 0.7 * low) * min(1, u / 0.003)
        }
    }
}

/// Fake echo: a second channel repeats each note a dotted 8th later, quieter, as NES music did.
func echoTune() -> Track {
    let track = Track(seconds: duration)
    for n in tuneNotes() {
        for (delay, level) in [(0.0, 1.0), (0.375, 0.35)] {
            var filter = LowPass()
            track.add(at: n.at + delay, length: 0.3, gain: 0.1 * level) { u in
                filter(pulse(u * n.f, freq: n.f), cutoff: 4000) * chipEnvelope(u, hold: 0.2, sustain: 0.3, fall: 10)
            }
        }
    }
    return track
}

/// The original short notes, in a softer square with a gentler fall.
func softBlipTune() -> Track {
    tune(gain: 0.12, hold: 1, tail: 0) { n in
        var filter = LowPass()
        return { u in
            let tone = filter(pulse(u * n.f, freq: n.f), cutoff: 2500)
            return tone * min(1, u / 0.006) * chipEnvelope(u, hold: 0.22, sustain: 0, fall: 7)
        }
    }
}

func makeMelodyOptions() -> [Variation] {
    let options: [(String, String, () -> Track)] = [
        ("theme", "Theme: NES triangle, grace notes and the run", Theme.melody),
        ("nes-triangle", "Before: NES triangle, plain tune", { Tunes.nesTriangle(gain: Theme.melodyLevel) }),
        ("pulse-blips", "Before: short pulse blips", { music([.melody], version: .original) }),
        ("square-held", "Held square", { squareTune(gain: 0.1) { n, u in chipEnvelope(u, hold: n.length * 0.9) } }),
        ("gameboy-wave", "Game Boy wave", gameBoyTune),
        ("pulse-sweep", "Pulse width sweep", pulseSweepTune),
        ("slide-in", "Slide up into each note", slideInTune),
        ("portamento", "Portamento", portamentoTune),
        ("detuned-pair", "Detuned square pair", detunedTune),
        ("square-and-triangle", "Square over triangle", squareAndTriangleTune),
        ("echo", "NES echo", echoTune),
        ("soft-blips", "Softer blips", softBlipTune),
    ]
    return options.map { Variation(id: "melody-\($0.0)", label: $0.1, make: $0.2) }
}

// MARK: - Spiced tunes

/// The nearest `count` notes of bar `b`'s chord at least `gap` semitones below `note`, highest first.
func chordTonesBelow(_ note: Int, bar b: Int, count: Int = 2, gap: Int = 1) -> [Int] {
    let classes = Set(chordUnder(b).map { $0 % 12 })
    return Array((gap...12).map { note - $0 }.filter { classes.contains($0 % 12) }.prefix(count))
}

/// Only the bars in `bars` of `tune`, the rest silent.
func onlyBars(_ tune: [TuneBar], _ bars: ClosedRange<Int>) -> [TuneBar] {
    tune.indices.map { bars.contains($0) ? tune[$0] : [:] }
}

/// A note filling each leap of a third, in the gap between them.
func passingNotes(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in tune.indices {
        if let a = out[b][0], let c = out[b][8], out[b][4] == nil, (3...4).contains(abs(a.note - c.note)) {
            out[b][4] = SpiceNote(note: scaleStep(a.note, c.note > a.note ? 1 : -1))
        }
        if let a = out[b][24], out[b][28] == nil, let next = tune[(b + 1) % tune.count][0],
            (3...4).contains(abs(a.note - next.note))
        {
            out[b][28] = SpiceNote(note: scaleStep(a.note, next.note > a.note ? 1 : -1))
        }
    }
    return out
}

/// Beat 3's note and each bar's first note, from bar 2, come a 16th early, ahead of the beat.
func anticipations(_ tune: [TuneBar], bars: ClosedRange<Int> = 1...9) -> [TuneBar] {
    var out = tune
    for b in bars {
        if out[b][16] != nil, out[b][12] == nil, out[b][14] == nil { out[b][14] = out[b].removeValue(forKey: 16) }
        if out[b][0] != nil, !out[b - 1].keys.contains(where: { $0 >= 28 }) {
            out[b - 1][30] = out[b].removeValue(forKey: 0)
        }
    }
    return out
}

/// Each bar's last note trills with the note above, a 32nd each, as console music did.
func trills(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in tune.indices {
        guard let last = out[b][24], !out[b].keys.contains(where: { $0 > 24 }) else { continue }
        let above = SpiceNote(note: scaleStep(last.note, 1))
        for (i, slot) in (24..<30).enumerated() { out[b][slot] = i % 2 == 0 ? last : above }
    }
    return out
}

/// Every A on a beat bends up into pitch from A flat, a blue note.
func blueNotes(_ tune: [TuneBar]) -> [TuneBar] {
    tune.map { bar in
        var bar = bar
        for (slot, n) in bar where n.note % 12 == 9 && slot % 8 == 0 { bar[slot]?.bend = true }
        return bar
    }
}

/// A quick flick to the note above and back on each beat 1 and beat 3 note, in 32nds.
func mordents(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in tune.indices {
        for slot in [0, 16] {
            guard let n = tune[b][slot], tune[b][slot + 1] == nil, tune[b][slot + 2] == nil else { continue }
            out[b][slot + 1] = SpiceNote(note: scaleStep(n.note, 1))
            out[b][slot + 2] = n
        }
    }
    return out
}

/// Each bar opens with a turn: the note, the note above, the note, the note below, then the note held.
func turns(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in tune.indices {
        guard let n = tune[b][0], (1...4).allSatisfy({ tune[b][$0] == nil }) else { continue }
        out[b][1] = SpiceNote(note: scaleStep(n.note, 1))
        out[b][2] = n
        out[b][3] = SpiceNote(note: scaleStep(n.note, -1))
        out[b][4] = n
    }
    return out
}

/// The second half of every second bar jumps up an octave.
func octaveJumps(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in stride(from: 1, to: 9, by: 2) {
        for (slot, n) in tune[b] where slot >= 16 { out[b][slot]?.note = n.note + 12 }
    }
    return out
}

/// Each note held for a beat repeats in 16ths, softer on the repeats, as a chip lead pulses.
func stutter(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in tune.indices {
        let slots = tune[b].keys.sorted()
        for (i, slot) in slots.enumerated() {
            let end = i + 1 < slots.count ? slots[i + 1] : 32
            guard end - slot >= 8, let n = tune[b][slot] else { continue }
            for (k, s) in stride(from: slot + 2, to: end, by: 2).enumerated() {
                var copy = n
                copy.gain = k % 2 == 0 ? 0.55 : 0.8
                out[b][s] = copy
            }
        }
    }
    return out
}

/// Each note on a beat plays as a chip chord, cycling down through the 2 chord tones under it.
func chipChords(_ tune: [TuneBar]) -> [TuneBar] {
    tune.indices.map { b in
        var bar = tune[b]
        for (slot, n) in bar where slot % 8 == 0 {
            bar[slot]?.chord = chordTonesBelow(n.note, bar: b, gap: 3).map { n.note - $0 }
        }
        return bar
    }
}

/// The last note of each 2-bar phrase falls away in pitch.
func falls(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in [1, 3, 5, 7] {
        if let last = out[b].keys.max() { out[b][last]?.fall = true }
    }
    return out
}

/// In the rest at each bar's end, the 2 chord tones under the last note answer it, softly.
func answers(_ tune: [TuneBar]) -> [TuneBar] {
    var out = tune
    for b in tune.indices {
        guard let slot = tune[b].keys.max(), slot <= 24, let last = tune[b][slot] else { continue }
        for (at, note) in zip([28, 30], chordTonesBelow(last.note, bar: b)) {
            out[b][at] = SpiceNote(note: note, gain: 0.5)
        }
    }
    return out
}

/// A second voice under the tune: a chord tone at least a third below on each beat, and a third below between.
func harmony(_ tune: [TuneBar]) -> [TuneBar] {
    tune.indices.map { b in
        var bar: TuneBar = [:]
        for (slot, n) in tune[b] {
            let below = slot % 8 == 0 ? chordTonesBelow(n.note, bar: b, count: 1, gap: 3).first : nil
            bar[slot] = SpiceNote(note: below ?? scaleStep(scaleStep(n.note, -1), -1))
        }
        return bar
    }
}

/// The notes of `tune` that break the rules for added notes: out of key, or on a beat a semitone from the chord.
/// Bar 10's B is the theme's own.
func clashes(_ tune: [TuneBar]) -> [String] {
    let plain = plainTune()
    let key: Set<Int> = [0, 2, 4, 5, 7, 9, 10]
    var found: [String] = []
    for (b, bar) in tune.enumerated() {
        for (slot, n) in bar.sorted(by: { $0.key < $1.key }) {
            if let original = plain[b][slot], original.note % 12 == n.note % 12 { continue }
            if !key.contains(n.note % 12), !(b == 9 && n.note % 12 == 11) {
                found.append("bar \(b + 1), 32nd \(slot): MIDI \(n.note) is out of key")
            }
            let semitone = chordUnder(b).contains { [1, 11].contains((($0 - n.note) % 12 + 12) % 12) }
            if slot % 8 == 0, semitone {
                found.append("bar \(b + 1), 32nd \(slot): MIDI \(n.note) is a semitone from the chord")
            }
        }
    }
    return found
}

/// One voice of a spiced tune, and its level against the theme's tune.
typealias SpiceVoice = (tune: [TuneBar], gain: Double)

/// One spiced option for the mixer: its voices, played together.
struct Spice {
    let id: String
    let label: String
    let voices: [SpiceVoice]
    var octaves = Array(repeating: 1, count: 10)
    var swing = false

    init(_ id: String, _ label: String, _ tune: [TuneBar]) {
        self.init(id, label, voices: [(tune, 1)])
    }

    init(_ id: String, _ label: String, voices: [SpiceVoice]) {
        self.id = id
        self.label = label
        self.voices = voices
    }

    var variation: Variation {
        Variation(id: "melody-spice-\(id)", label: "Spice: \(label)") {
            let track = Track(seconds: duration)
            for voice in voices {
                track.add(spicedTune(voice.tune, octaves: octaves, swing: swing, gain: Theme.melodyLevel * voice.gain))
            }
            return track
        }
    }
}

func makeSpicedOptions() -> [Variation] {
    let plain = plainTune()
    var lift = Spice("lift", "low, then up an octave", plain)
    lift.octaves = [0, 0, 0, 0] + Array(repeating: 1, count: 6)
    var swapOctaves = Spice("swap-octaves", "each phrase answered an octave up", plain)
    swapOctaves.octaves = [0, 1, 0, 1, 0, 1, 0, 1, 0, 0]
    var swung = Spice("swing", "passing notes, swung", passingNotes(plain))
    swung.swing = true
    let dropTune = turnaroundRun(graceNotes(plain, bars: 7..<10))
    let spices = [
        Spice("grace", "grace notes", graceNotes(plain)),
        Spice("passing", "passing notes", passingNotes(plain)),
        Spice("anticipation", "notes ahead of the beat", anticipations(plain)),
        Spice("trill", "trills", trills(plain)),
        lift,
        Spice("run", "turnaround run", turnaroundRun(plain)),
        Spice("blue", "blue notes", blueNotes(plain)),
        Spice(
            "repeat", "only on the repeat", turnaroundRun(anticipations(graceNotes(plain, bars: 4..<8), bars: 5...8))),
        Spice("mordents", "mordents", mordents(plain)),
        Spice("turns", "turns", turns(plain)),
        Spice("octave-jumps", "octave jumps", octaveJumps(plain)),
        Spice("stutter", "stutter in 16ths", stutter(plain)),
        Spice("chip-chords", "chip chords", chipChords(plain)),
        Spice("falls", "falls at phrase ends", falls(plain)),
        Spice("answers", "answers in the rests", answers(plain)),
        Spice("harmony", "harmony after the drop", voices: [(plain, 1), (onlyBars(harmony(plain), 7...9), 0.6)]),
        swapOctaves,
        swung,
        Spice("blue-grace-run", "blue notes, grace notes and the run", blueNotes(turnaroundRun(graceNotes(plain)))),
        Spice(
            "drop", "everything after the drop",
            voices: [(dropTune, 1), (onlyBars(harmony(dropTune), 7...9), 0.6)]),
    ]
    for spice in spices {
        for problem in spice.voices.flatMap({ clashes($0.tune) }) {
            FileHandle.standardError.write(Data("Spice \(spice.id): \(problem)\n".utf8))
        }
    }
    return spices.map(\.variation)
}

// MARK: - Writing

let mixerRows = [
    MixerRow(part: "Drums", options: drumOptions),
    MixerRow(part: "Bass", options: makeBassOptions()),
    MixerRow(part: "Chords", options: makeChordOptions()),
    MixerRow(part: "Melody", options: makeMelodyOptions() + makeSpicedOptions()),
    MixerRow(
        part: "Transitions",
        options: [Variation(id: "transitions", label: "Theme: crash and riser") { music([.transitions]) }]),
]

/// Writes each option to <id>.wav in `folder`, and parts.json listing the rows for the page.
func writeMixerParts(to folder: URL) {
    var rows: [[String: Any]] = []
    for row in mixerRows {
        for option in row.options {
            writeWAV(option.make(), to: folder.appendingPathComponent("\(option.id).wav"))
        }
        rows.append([
            "part": row.part,
            "options": row.options.map { ["id": $0.id, "label": $0.label] },
        ])
    }
    let json = try! JSONSerialization.data(withJSONObject: rows, options: [.prettyPrinted])
    try! json.write(to: folder.appendingPathComponent("parts.json"))
}
