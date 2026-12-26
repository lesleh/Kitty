// The theme as a cinema pianist would play it live, watching the picture: simple enough for one person to play without
// looking down, on an old upright from the sample library in orchestra.swift. It keeps the theme's tune, chords,
// 120 bpm, 2-second bars and 20-second loop, so cues on the theme's grid still fit.
//
// The left hand plays a low note then a chord, one a beat. The right hand plays the tune as written, an octave up,
// one note at a time, then in octaves from bar 5. The off-beats are a little late, for a lilt. The theme's hush at
// 13 seconds is a villain's tremolo in the right hand over one held low note, and the tune is back on the drop at
// 14. Bar 9 stops and starts, and bar 10 is a run up into the loop.

import Foundation

enum SilentPiano {
    static let length = Double(Score.form.count) * 4 * Score.beat
    /// The bar whose second half is the tremolo: 13 to 14 seconds.
    static let tremoloBar = 6
    /// How late the off-beat 8ths fall.
    static let lilt = 0.035

    /// The left hand's 2 low notes for each of the theme's chords, on beats 1 and 3.
    static let bass = [[41, 36], [36, 43], [38, 45], [46, 41], [43, 38], [36, 43]]
    /// The left hand's chord for each, on beats 2 and 4, all under one hand.
    static let chords = [[57, 60, 65], [55, 60, 64], [57, 62, 65], [58, 62, 65], [58, 62, 67], [58, 60, 64]]

    private static func note(_ file: String) -> Int? {
        guard let number = Int(file.dropLast(4).split(separator: "_").last ?? "") else { return nil }
        return 21 + 2 * number
    }
    static let soft = Instrument("Keys/Upright Piano", layer: "_dyn2_", note: note)
    static let loud = Instrument("Keys/Upright Piano", layer: "_dyn3_", note: note)

    /// Each recording's loudest moment, by note. The library's high notes are far quieter than its low ones, which
    /// would bury the tune, so `key` plays them all at one level.
    private static func peaks(_ instrument: Instrument) -> [Int: Double] {
        Dictionary(
            uniqueKeysWithValues: instrument.notes.map { sample in
                (sample.note, Double(sample.samples.reduce(0) { max($0, abs($1)) }))
            })
    }
    private static let softPeaks = peaks(soft)
    private static let loudPeaks = peaks(loud)

    /// One key: 2 strings a little apart in pitch, which is what makes an old upright jangle.
    static func key(_ note: Int, at: Double, length: Double, gain: Double, hard: Bool = true, into track: Track) {
        let instrument = hard ? loud : soft
        let sample = instrument.notes.min { abs($0.note - note) < abs($1.note - note) }!
        let level = 0.3 / (hard ? loudPeaks : softPeaks)[sample.note]!
        // Low strings drift less, or the bass turns to mud.
        let cents = note < 55 ? 3.0 : 5.0
        let release = 0.09
        for (detune, share) in [(-cents, 0.55), (cents, 0.45)] {
            let speed = pow(2, (Double(note - sample.note) + detune / 100) / 12) * sample.rate
            track.add(at: at, length: length + release, gain: gain * level * share) { u in
                sample.at(u * speed) * min(1, u / 0.002) * (u < length ? 1 : max(0, 1 - (u - length) / release))
            }
        }
    }
}

/// The silent film piano in the given parts: the low notes are `bass`, the left hand's chords `chords` and the right
/// hand `melody`. The rest are silent.
func silentPiano(_ parts: Set<Part>) -> Track {
    let s = SilentPiano.self
    let beat = Score.beat
    let track = Track(seconds: s.length + 2)
    /// A person's timing and touch: up to 16 ms late and 12% louder or softer, the same on every render.
    var noise = Noise()
    func play(_ notes: [Int], at: Double, length: Double, gain: Double, hard: Bool = true, part: Part) {
        let late = 0.008 * (1 + noise.next())
        let touch = 1 + 0.12 * noise.next()
        guard parts.contains(part) else { return }
        for (i, note) in notes.enumerated() {
            // A hand's notes never land at quite the same moment.
            let at = at + late + 0.004 * Double(i)
            s.key(note, at: at, length: length, gain: gain * touch, hard: hard, into: track)
        }
    }

    for (bar, chord) in Score.form.enumerated() {
        let start = Double(bar) * 4 * beat
        let full = bar >= 4
        let tremolo = bar == s.tremoloBar
        let last = bar == Score.form.count - 1

        // The left hand: a low note, a chord, a low note, a chord.
        for half in 0..<2 where !(half == 1 && (tremolo || last)) {
            let at = start + Double(half) * 2 * beat
            play([s.bass[chord][half]], at: at, length: 0.42, gain: full ? 0.6 : 0.52, part: .bass)
            // Bar 9 is stop-time: the chord lands with the low note, then a gap.
            let chordAt = bar == 8 ? at : at + beat
            play(s.chords[chord], at: chordAt, length: 0.2, gain: 0.26, hard: false, part: .chords)
        }

        // The tune. Bar 7 breaks off for the tremolo, and bar 10 for the run.
        for note in Score.tune(bar: bar) where !((tremolo || last) && note.at >= start + 2 * beat) {
            let step = Int(((note.at - start) / (beat / 2)).rounded())
            let at = note.at + (step % 2 == 1 ? s.lilt : 0)
            let hand = full ? [note.note, note.note + 12] : [note.note + 12]
            let gain = (full ? 0.75 : 1.0) * (step % 4 == 0 ? 1.1 : 0.92)
            play(hand, at: at, length: min(note.length * 0.9, 0.5), gain: gain, part: .melody)
            // A crushed note into each phrase's first.
            if step == 0 && bar % 4 == 0 && bar < 8 {
                play([note.note + 11], at: at, length: 0.05, gain: 0.5, part: .melody)
            }
        }
    }

    // The villain's tremolo: one hand rocking between 2 pairs of a diminished chord, growing, over a held low B.
    let hush = Double(s.tremoloBar) * 4 * beat + 2 * beat
    play([35], at: hush, length: 0.95, gain: 0.6, part: .bass)
    for i in 0..<12 {
        play(
            i % 2 == 0 ? [65, 68] : [71, 74], at: hush + Double(i) * beat / 6, length: 0.09,
            gain: 0.35 + 0.035 * Double(i), part: .melody)
    }
    // Bar 10 ends on a run up the scale, one finger after another, under one low C.
    let run = s.length - 2 * beat
    play([36], at: run, length: 0.8, gain: 0.6, part: .bass)
    for (i, note) in [72, 74, 76, 77, 79, 81, 82, 83].enumerated() {
        play([note], at: run + Double(i) * beat / 4, length: 0.13, gain: 0.75 + 0.03 * Double(i), part: .melody)
    }
    let mixed = reverb(track, wet: 0.14, length: s.length, room: 0.72, damping: 0.5)
    // Under the soft clip, so the piano's attacks stay clean.
    for i in mixed.samples.indices { mixed.samples[i] *= 0.6 }
    return mixed
}

/// The piano for the silent film, following the picture: a tremolo, a run down as the film rewinds, a tiptoe, the
/// tune, the tremolo again, then nothing but one high note as the tiny train bumps her.
func silentFilmPiano(_ parts: Set<Part>) -> Track {
    let s = SilentPiano.self
    let c = SilentCue.self
    let beat = Score.beat
    var noise = Noise()
    // What is before the reveal is kept apart, so it can stop dead there, echo and all.
    let before = Track(seconds: c.end)
    let after = Track(seconds: c.end + 2)
    func play(_ notes: [Int], at: Double, length: Double, gain: Double, hard: Bool = true, part: Part) {
        let late = 0.008 * (1 + noise.next())
        let touch = 1 + 0.1 * noise.next()
        guard parts.contains(part) else { return }
        for (i, note) in notes.enumerated() {
            s.key(
                note, at: at + late + 0.004 * Double(i), length: length, gain: gain * touch, hard: hard,
                into: at < c.reveal ? before : after)
        }
    }
    /// The villain's tremolo in the right hand, growing, over a low B struck every second.
    func tremolo(from: Double, to: Double, gain: ClosedRange<Double>) {
        let count = Int(((to - from) * 12).rounded())
        for i in 0..<count {
            let u = Double(i) / Double(count - 1)
            play(
                i % 2 == 0 ? [65, 68] : [71, 74], at: from + Double(i) / 12, length: 0.09,
                gain: gain.lowerBound + (gain.upperBound - gain.lowerBound) * u, part: .melody)
        }
        for at in stride(from: from, to: to, by: 1) {
            play([35], at: at, length: min(0.95, to - at), gain: 0.6, part: .bass)
        }
    }

    tremolo(from: 0, to: c.rewind, gain: 0.45...0.85)
    // The rewind: a finger dragged down the keys.
    for i in 0..<16 {
        play(
            [88 - 2 * i - (i % 3 == 0 ? 1 : 0)], at: c.rewind + Double(i) * 0.055, length: 0.06,
            gain: 0.65 - 0.02 * Double(i), part: .melody)
    }
    // The tiptoe: short low steps, each answered by a short high one.
    for (i, low) in [50, 53, 56, 53, 50].enumerated() {
        let at = c.sneak + Double(i) * beat
        play([low], at: at, length: 0.09, gain: 0.5, hard: false, part: .bass)
        if i < 4 {
            play([[74, 77, 80, 77][i]], at: at + beat / 2, length: 0.07, gain: 0.4, hard: false, part: .melody)
        }
    }
    // The hero's card: a small fanfare, then 3 notes up into the tune.
    for (i, pair) in [[72, 76], [76, 79], [79, 84]].enumerated() {
        play(
            pair, at: c.heroCard + Double(i) * beat / 2, length: i == 2 ? 0.4 : 0.16, gain: 0.65,
            part: .melody)
    }
    play([36, 48], at: c.heroCard + beat, length: 0.4, gain: 0.45, part: .bass)
    for (i, note) in [79, 81, 83].enumerated() {
        play([note], at: c.hero - beat + Double(i) * beat / 3, length: 0.14, gain: 0.8, part: .melody)
    }

    // The tune: F, C, Dm and half of Bb, in octaves from the montage.
    for bar in 0..<4 {
        let start = c.hero + Double(bar) * 4 * beat
        let full = start >= c.montage
        for half in 0..<2 where start + Double(half) * 2 * beat < c.closeUp {
            let at = start + Double(half) * 2 * beat
            play([s.bass[bar][half]], at: at, length: 0.42, gain: full ? 0.62 : 0.52, part: .bass)
            guard at + beat < c.closeUp else { continue }
            play(s.chords[bar], at: at + beat, length: 0.2, gain: full ? 0.44 : 0.4, hard: full, part: .chords)
        }
        for note in Score.tune(bar: bar) {
            let step = Int(((note.at - Double(bar) * 4 * beat) / (beat / 2)).rounded())
            let at = start + Double(step) * beat / 2
            guard at < c.closeUp else { continue }
            let gain = (full ? 0.82 : 1.0) * (step % 4 == 0 ? 1.1 : 0.92)
            // Where it is written, not an octave up as in the plain tune, which is thin and tinny on a phone. The
            // montage adds the octave above, under it.
            let late = at + (step % 2 == 1 ? s.lilt : 0)
            let length = min(note.length * 0.9, 0.5)
            play([note.note], at: late, length: length, gain: gain, part: .melody)
            if full { play([note.note + 12], at: late, length: length, gain: gain * 0.5, part: .melody) }
        }
    }
    tremolo(from: c.closeUp, to: c.reveal, gain: 0.6...1.0)

    // Boop.
    play([96], at: c.bump, length: 0.25, gain: 0.45, hard: false, part: .melody)
    // The mouse edges back 2 steps, then runs, his feet getting further away.
    for (i, note) in [84, 83].enumerated() {
        play([note], at: c.scurry + 0.3 * Double(i), length: 0.06, gain: 0.45, hard: false, part: .melody)
    }
    for i in 0..<14 {
        play(
            [[84, 85, 87, 88][i % 4] + i / 4], at: c.scurry + 0.65 + Double(i) * 0.06, length: 0.05,
            gain: 0.6 - 0.035 * Double(i), hard: false, part: .melody)
    }
    // Benjie's big finish: 3 grand chords with gaps between, then a last low note.
    for (at, low, high, length) in [
        (0.0, 43, [70, 74, 79], 0.2), (0.5, 36, [70, 76, 79], 0.2), (1.0, 41, [69, 72, 77, 81], 0.42),
    ] {
        play([low - 12, low], at: c.pose + at, length: length, gain: 0.55, part: .bass)
        play(high, at: c.pose + at, length: length, gain: 0.6, part: .melody)
    }
    play([29, 41], at: c.pose + 1.5, length: 0.3, gain: 0.55, part: .bass)
    // Her look: 2 dry notes, a semitone down.
    for (i, note) in [56, 55].enumerated() {
        play([note], at: c.look + 0.28 * Double(i), length: 0.14, gain: 0.45, hard: false, part: .melody)
    }
    // The credit card: his fanfare again, smaller, then her 2 dry notes as the second line takes it back.
    for (i, pair) in [[72, 76], [76, 79], [79, 84]].enumerated() {
        play(
            pair, at: c.credit + Double(i) * beat / 2, length: i == 2 ? 0.4 : 0.16, gain: 0.5, hard: false,
            part: .melody)
    }
    for (i, note) in [56, 55].enumerated() {
        play([note], at: c.accordingTo + 0.28 * Double(i), length: 0.14, gain: 0.45, hard: false, part: .melody)
    }
    // The End: one last chord, rolled from the bottom up and left to ring.
    for (i, note) in [41, 53, 60, 65, 69, 72, 77].enumerated() {
        play(
            [note], at: c.theEnd + 0.06 * Double(i), length: 1.9, gain: i == 6 ? 0.6 : 0.45, hard: false,
            part: i < 2 ? .bass : .melody)
    }

    // Reverb wraps what is past its length round to the start. This film ends rather than loops, so it runs long and
    // the extra is cut off.
    let long = c.end + 6
    let opening = reverb(before, wet: 0.14, length: long, room: 0.72, damping: 0.5)
    let ending = reverb(after, wet: 0.14, length: long, room: 0.72, damping: 0.5)
    let result = Track(seconds: c.end)
    // Phone speakers have no bass to balance the top, so some of the top comes off.
    var warm = LowPass()
    for i in result.samples.indices {
        let t = Double(i) / sampleRate
        let gate = max(0, min(1, 1 - (t - c.reveal) / 0.03))
        let out = min(1, (c.end - t) / 0.4)
        let sound = Double(opening.samples[i] * Float(gate) + ending.samples[i])
        result.samples[i] = Float(0.6 * out * (0.4 * sound + 0.6 * warm(sound, cutoff: 1600)))
    }
    return result
}

/// The projector and the worn film: a soft tick for each of 24 frames a second over a low motor hum, racing while
/// the film rewinds, and a faint crackle now and then. It runs through the piano's silences.
func projector() -> Track {
    let end = SilentCue.end
    let track = Track(seconds: end)
    var noise = Noise(state: 0x9e37_79b9_7f4a_7c15)
    var at = 0.0
    var frame = 0
    while at < end - 0.001 {
        let racing = at >= SilentCue.rewind && at < SilentCue.rewind + 1
        var lp = LowPassChain(2)
        track.add(at: at, length: 0.022, gain: (frame % 2 == 0 ? 1 : 0.75) * (racing ? 1.3 : 1)) { u in
            lp(noise.next(), cutoff: racing ? 1300 : 800) * min(1, u / 0.002) * exp(-u * 190)
        }
        at += racing ? 1.0 / 48 : 1.0 / 24
        frame += 1
    }
    track.add(at: 0, length: end, gain: 0.05) { u in sin(2 * .pi * 120 * u) + 0.5 * sin(2 * .pi * 240 * u) }
    // About 4 crackles a second, most of them tiny.
    for _ in 0..<100 {
        let when = (noise.next() + 1) / 2 * (end - 0.01)
        let size = pow(abs(noise.next()), 3)
        var lp = LowPassChain(2)
        track.add(at: when, length: 0.006, gain: 1.6 * size) { u in lp(noise.next() * exp(-u * 900), cutoff: 1500) }
    }
    return track
}

/// The clockwork in the toy train, heard once it is seen, running down while she glares at it.
func clockwork() -> Track {
    let track = Track(seconds: SilentCue.end)
    var noise = Noise(state: Seed.hat)
    for (i, at) in SilentCue.clicks.enumerated() {
        let pitch = i % 2 == 0 ? 1500.0 : 1250.0
        track.add(at: at, length: 0.03, gain: 0.1) { u in
            (sin(2 * .pi * pitch * u) * exp(-u * 260) + 0.25 * noise.next() * exp(-u * 700)) * min(1, u / 0.0005)
        }
    }
    return track
}

/// The silent film's whole soundtrack: the piano, with the projector and the clockwork as `transitions`.
struct SilentFilmMusic: Video {
    let name = "silent-film-music"
    var length: Double { SilentCue.end }
    func addEffects(to effects: Effects) {}
    func musicParts(_ parts: Set<Part>) -> Track {
        let track = silentFilmPiano(parts)
        if parts.contains(.transitions) {
            let reel = projector()
            let ticking = clockwork()
            for i in track.samples.indices {
                let out = min(1, (SilentCue.end - Double(i) / sampleRate) / 0.8)
                track.samples[i] += reel.samples[i] * Float(0.085 * out) + ticking.samples[i]
            }
        }
        return track
    }
    func soundtrack() -> Track { musicParts(Set(Part.allCases)) }
}

/// The silent film piano on its own, as `silent-music.sh` makes it.
struct SilentMusic: Video {
    let name = "silent-music"
    var length: Double { SilentPiano.length }
    func addEffects(to effects: Effects) {}
    func musicParts(_ parts: Set<Part>) -> Track { silentPiano(parts) }
    func soundtrack() -> Track { silentPiano(Set(Part.allCases)) }
}
