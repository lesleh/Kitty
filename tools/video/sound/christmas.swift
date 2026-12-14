// The theme's Christmas special, played by recorded instruments from the sample library in orchestra.swift. It
// plays `ChristmasScore`: the theme's tune and form, re-phrased with Christmas chords, lightly swung, at 120 bpm in
// 2-second bars.
//
// The theme once through, 20 seconds, as a loop with no intro or ending: bar 10's C7 leads straight back into bar 1.
// Bars 1 to 4 are light: glockenspiel, a ringing piano chord on each beat, double bass and sleigh bells. From bar 5
// the flute doubles the glockenspiel, and the violin pad and snare join. Brass plays the turnaround.

import Foundation

enum Christmas {
    /// The double bass's walking line, a note a beat. The last beat of each bar leads into the next bar's root.
    static let walk = [
        [53, 57, 60, 58], [57, 55, 52, 49], [50, 53, 48, 47], [46, 50, 53, 52],
        [53, 57, 60, 58], [57, 55, 52, 49], [50, 53, 48, 47], [46, 50, 49, 44],
        [43, 46, 50, 47], [48, 52, 55, 58],
    ]

    // Octave offsets are measured from the samples: the glockenspiel sounds an octave above its file names.
    static let glock = Instrument("Percussion/Glock", layer: "glock_medium") {
        noteInName(String($0.dropLast(4)), octaves: 1)
    }
    /// The upright piano's files are numbered, a major third apart from A0, as its MappingChart.txt lists.
    static let softPiano = Instrument("Keys/Upright Piano", layer: "_dyn2_", note: uprightNote)
    static let flute = Orchestra.flute
    static let violins = Orchestra.violins
    static let harp = Band.harp
    static let bass = Band.bass
    static let horn = Orchestra.horn
    static let trombones = Orchestra.trombones

    static let sleighBells = [
        Instrument(file: "Percussion/Sleighbells_Hit_v1_rr1_Mid.wav"),
        Instrument(file: "Percussion/Sleighbells_Hit_v1_rr2_Mid.wav"),
    ]
    static let snares = [
        Instrument(file: "Percussion/Snare2-HitSN_v3_rr1_Sum.wav"),
        Instrument(file: "Percussion/Snare2-HitSN_v3_rr2_Sum.wav"),
    ]
    static let bellTree = Instrument(file: "Percussion/BellTree_Stroke3_v1_Sum.wav")
}

/// The MIDI note of an upright piano file such as Player_dyn3_rr1_020.wav: A0, then 2 semitones a number.
private func uprightNote(_ file: String) -> Int? {
    guard let number = Int(file.dropLast(4).split(separator: "_").last ?? "") else { return nil }
    return 21 + 2 * number
}

/// The Christmas special on its own, as `christmas-music.sh` makes it: the same loop as the video.
struct ChristmasMusic: Video {
    let name = "christmas-music"
    var length: Double { ChristmasScore.end }
    func addEffects(to effects: Effects) {}
    func musicParts(_ parts: Set<Part>) -> Track { christmasTheme(parts) }
}

/// The Christmas special, in the given parts, as a loop `ChristmasScore.end` long. The percussion gets a small room
/// and the rest a hall. During `hush` only the glockenspiel plays, and `rings` adds glockenspiel notes to the tune.
func christmasTheme(_ parts: Set<Part>, hush: Range<Double>? = nil, rings: [(at: Double, note: Int)] = []) -> Track {
    let c = Christmas.self
    let s = ChristmasScore.self
    let end = s.end
    // The dry tracks run past the end, and the reverb wraps what is past it round to the start.
    let drums = Track(seconds: end + 6)
    let band = Track(seconds: end + 6)
    func hushed(_ at: Double) -> Bool { hush?.contains(at) ?? false }

    /// A violin pad note that swells in, skipping the bow's start.
    func pad(_ notes: [Int], at: Double, length: Double, gain: Double, release: Double = 0.3) {
        for note in notes {
            c.violins.play(
                note, at: at, length: length, gain: gain, release: release, attack: 0.3, from: 0.2, into: band)
        }
    }
    /// A quick harp run up the F major pentatonic scale, its top note landing on `at`.
    func harpRun(into at: Double) {
        let notes = [65, 67, 69, 72, 74, 77, 79, 81, 84, 86, 89]
        for (i, note) in notes.enumerated() {
            let t = at - 0.035 * Double(notes.count - 1 - i)
            c.harp.play(note, at: t, length: 0.6, gain: 0.4 + 0.04 * Double(i), release: 0.6, into: band)
        }
    }

    for bar in 0..<Score.form.count {
        let full = bar >= 4
        let halves = ChristmasScore.chords[bar]
        let split = halves[0].name != halves[1].name
        func time(_ step: Int) -> Double { s.at(bar: bar, step: step) }

        if parts.contains(.drums) {
            for step in 0..<8 {
                let onBeat = step % 2 == 0
                if hushed(time(step)) { continue }
                c.sleighBells[step % 2].play(
                    0, at: time(step), length: 0.3, gain: onBeat ? 3.4 : 2.4, release: 0.1, into: drums)
                if full && (step == 2 || step == 6) {
                    c.snares[step / 4].play(0, at: time(step), length: 0.4, gain: 3.0, release: 0.1, into: drums)
                }
            }
        }

        if parts.contains(.bass) {
            for (beat, note) in c.walk[bar].enumerated() where !hushed(time(beat * 2)) {
                let length = time(beat * 2 + 2) - time(beat * 2) - 0.04
                c.bass.play(
                    note, at: time(beat * 2), length: length, gain: 4.2, release: 0.08, attack: 0.012, into: band)
            }
        }

        if parts.contains(.chords) {
            // The piano rings the chord on every beat, a touch louder on 2 and 4.
            for beat in 0..<4 where !hushed(time(beat * 2)) {
                for note in halves[beat / 2].notes {
                    c.softPiano.play(
                        note, at: time(beat * 2) + 0.01, length: 0.4, gain: beat % 2 == 1 ? 0.85 : 0.7, release: 0.25,
                        into: band)
                }
            }
            if full {
                // The violin pad, a chord a half-bar, or the whole bar when the chord stays.
                for half in split ? [0, 1] : [0] {
                    let from = time(half * 4)
                    var to = time(split && half == 0 ? 4 : 8)
                    // The pad stops where the hush starts.
                    if let hush, from < hush.lowerBound && to > hush.lowerBound { to = hush.lowerBound }
                    pad(halves[half].notes.map { $0 + 12 }, at: from, length: to - from, gain: 0.6)
                }
            }
            if bar >= 7 {
                // Brass stabs through the turnaround: on the beat, on the swung off-beat after beat 2, and on beat 3
                // for a new chord.
                for (step, chord) in [(0, halves[0]), (3, halves[0])] + (split ? [(4, halves[1])] : []) {
                    for note in chord.notes {
                        c.horn.play(
                            note, at: time(step), length: 0.25, gain: 0.45, release: 0.15, attack: 0.01, into: band)
                    }
                    for note in [chord.root + 7, chord.root + 12] {
                        c.trombones.play(
                            note, at: time(step), length: 0.25, gain: 0.5, release: 0.15, attack: 0.01, into: band)
                    }
                }
            }
        }

        if parts.contains(.melody) {
            for (step, note, steps) in ChristmasScore.tune(bar: bar) {
                let at = time(step)
                let length = time(step + steps) - at
                c.glock.play(note + 12, at: at, length: length, gain: 7.5, release: 0.7, into: band)
                if full {
                    // The flute doubles the glockenspiel and holds the long notes it cannot.
                    c.flute.play(
                        note + 12, at: at, length: length - 0.03, gain: 0.9, release: 0.12, attack: 0.03, into: band)
                }
            }
        }
    }

    if parts.contains(.melody) {
        for ring in rings {
            c.glock.play(ring.note + 12, at: ring.at, length: 1.2, gain: 6.5, release: 0.7, into: band)
        }
    }
    if parts.contains(.chords) {
        harpRun(into: s.at(bar: 4, step: 0))
        harpRun(into: end)
    }
    if parts.contains(.transitions) {
        for bar in [0, 4] { c.bellTree.play(0, at: s.at(bar: bar, step: 0), length: 4, gain: 4.2, into: drums) }
    }

    let mixed = reverb(band, wet: 0.3, length: end)
    let room = reverb(drums, wet: 0.12, length: end)
    for i in mixed.samples.indices { mixed.samples[i] += room.samples[i] }
    return mixed
}
