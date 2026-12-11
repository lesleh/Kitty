// The theme's Christmas special, played by recorded instruments from the sample library in orchestra.swift. It
// plays `ChristmasScore`: the theme's tune and form with richer chords, swung, at 120 bpm in 2-second bars.
//
// A free, slow intro on glockenspiel over a violin pad, then the theme once through. Bars 1 to 4 are light:
// glockenspiel, piano, double bass and sleigh bells. From bar 5 the flute, harp, violin pad, snare and brass join.
// Bar 10 slows into a held F6 with a glockenspiel run and a bell tree, and the reverb rings out.

import Foundation

enum Christmas {
    /// When the theme starts at tempo, after the free intro.
    static let start = 5.5
    /// How many seconds bar 10 slows by, so it lasts 3 seconds.
    static let slowing = 1.0
    /// The final chord.
    static let end = seconds(40)
    /// The whole piece: the final chord held, then the reverb's tail.
    static let length = 35.0

    /// Seconds at `beat` beats into the theme. Bar 10 slows smoothly from full speed towards the final chord.
    static func seconds(_ beat: Double) -> Double {
        start + beat * Score.beat + slowing * pow(max(0, beat - 36) / 4, 3)
    }

    /// The time of half-beat `step` of `bar`. The swing pushes each off-beat to 2 thirds of the beat. Steps past 7
    /// run into the next bar.
    static func at(bar: Int, step: Int) -> Double {
        seconds(Double(bar * 4 + step / 2) + (step % 2 == 1 ? 2.0 / 3 : 0))
    }

    /// The double bass's walking line, a note a beat. The last beat of each bar leads into the next bar's root.
    static let walk = [
        [53, 55, 57, 59], [60, 55, 57, 49], [50, 53, 48, 47], [46, 50, 53, 52],
        [53, 55, 57, 59], [60, 55, 57, 49], [50, 53, 48, 47], [46, 50, 49, 44],
        [43, 46, 50, 47], [48, 52, 55, 58],
    ]

    /// The glockenspiel's free intro: bars 1 and 2 of the tune, slow, each note at its own time in seconds.
    static let intro = [
        (0.15, 72), (0.75, 69), (1.3, 72), (1.62, 74), (1.95, 72),
        (2.7, 67), (3.25, 64), (3.8, 67), (4.12, 69), (4.5, 67),
    ]

    // Octave offsets are measured from the samples: the glockenspiel sounds an octave above its file names.
    static let glock = Instrument("Percussion/Glock", layer: "glock_medium") {
        noteInName(String($0.dropLast(4)), octaves: 1)
    }
    /// The upright piano's files are numbered, a major third apart from A0, as its MappingChart.txt lists.
    static let piano = Instrument("Keys/Upright Piano", layer: "_dyn3_", note: uprightNote)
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
    static let sleighShake = Instrument(file: "Miscellania Raw/Misc 2/sleighbell1_shake1.wav")
    static let snares = [
        Instrument(file: "Percussion/Snare2-HitSN_v3_rr1_Sum.wav"),
        Instrument(file: "Percussion/Snare2-HitSN_v3_rr2_Sum.wav"),
    ]
    static let bellTree = Instrument(file: "Percussion/BellTree_Stroke3_v1_Sum.wav")
    static let bellTreeEnd = Instrument(file: "Percussion/BellTree_Stroke2_v1_Sum.wav")
    static let glockRun = Instrument(file: "Miscellania Raw/Misc 2/glock_glisses/glock_fx_up_chromatic_fast_01.wav")
}

/// The MIDI note of an upright piano file such as Player_dyn3_rr1_020.wav: A0, then 2 semitones a number.
private func uprightNote(_ file: String) -> Int? {
    guard let number = Int(file.dropLast(4).split(separator: "_").last ?? "") else { return nil }
    return 21 + 2 * number
}

/// The Christmas special on its own, before it goes into a video. `christmas-music.sh` makes it.
struct ChristmasMusic: Video {
    let name = "christmas"
    var length: Double { Christmas.length }
    func addEffects(to effects: Effects) {}
    func musicParts(_ parts: Set<Part>) -> Track { christmasTheme(parts) }
    var barLines: [Double] { [0] + (0..<10).map { Christmas.seconds(Double($0 * 4)) } + [Christmas.end] }
}

/// The Christmas special, in the given parts. The percussion gets a small room and the rest a hall.
func christmasTheme(_ parts: Set<Part>) -> Track {
    let c = Christmas.self
    let drums = Track(seconds: c.length - 3)
    let band = Track(seconds: c.length - 3)
    let end = c.end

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

    // The intro: the glockenspiel alone over the pad, then a beat of sleigh bells and a bass note into the theme.
    if parts.contains(.melody) {
        for (i, (at, note)) in c.intro.enumerated() {
            let next = i + 1 < c.intro.count ? c.intro[i + 1].0 : c.start
            c.glock.play(note + 24, at: at, length: next - at, gain: 7.5, release: 0.6, into: band)
        }
    }
    if parts.contains(.chords) {
        pad([65, 69, 72, 74], at: 0, length: 2.5, gain: 1.2, release: 0.6)
        pad([60, 64, 67], at: 2.4, length: 3.0, gain: 1.2)
        // Bb under the held G makes it C7, which leads into F.
        pad([70], at: 4.4, length: 1.0, gain: 1.2)
    }
    if parts.contains(.drums) {
        for (i, at) in [c.start - 0.5, c.start - 0.5 + 1.0 / 3].enumerated() {
            c.sleighBells[i].play(0, at: at, length: 0.3, gain: 2.7 + 0.9 * Double(i), release: 0.1, into: drums)
        }
    }
    if parts.contains(.bass) {
        c.bass.play(52, at: c.start - 0.5, length: 0.45, gain: 4.4, release: 0.08, attack: 0.012, into: band)
    }

    for bar in 0..<Score.form.count {
        let full = bar >= 4
        let halves = ChristmasScore.chords[bar]
        let split = halves[0].name != halves[1].name
        func time(_ step: Int) -> Double { c.at(bar: bar, step: step) }

        if parts.contains(.drums) {
            for step in 0..<8 {
                let onBeat = step % 2 == 0
                c.sleighBells[step % 2].play(
                    0, at: time(step), length: 0.3, gain: onBeat ? 4.5 : 3.2, release: 0.1, into: drums)
                if full && (step == 2 || step == 6) {
                    c.snares[step / 4].play(0, at: time(step), length: 0.4, gain: 3.0, release: 0.1, into: drums)
                }
            }
        }

        if parts.contains(.bass) {
            for (beat, note) in c.walk[bar].enumerated() {
                let length = time(beat * 2 + 2) - time(beat * 2) - 0.04
                c.bass.play(
                    note, at: time(beat * 2), length: length, gain: 5.0, release: 0.08, attack: 0.012, into: band)
            }
        }

        if parts.contains(.chords) {
            // The piano pounds the chord on every swung 8th, harder on the beat.
            for step in 0..<8 {
                let onBeat = step % 2 == 0
                for note in halves[step / 4].notes {
                    (onBeat ? c.piano : c.softPiano).play(
                        note, at: time(step), length: onBeat ? 0.22 : 0.12, gain: onBeat ? 0.45 : 0.35, release: 0.08,
                        into: band)
                }
            }
            if full {
                // The violin pad, a chord a half-bar, or the whole bar when the chord stays.
                for half in split ? [0, 1] : [0] {
                    let from = time(half * 4)
                    let to = time(split && half == 0 ? 4 : 8)
                    pad(halves[half].notes.map { $0 + 12 }, at: from, length: to - from, gain: 0.6)
                }
                // The harp's arpeggio, a note on each swung 8th.
                for step in 0..<8 {
                    let notes = halves[step / 4].notes
                    let note = (notes + notes.map { $0 + 12 })[Score.arpeggio[step]]
                    c.harp.play(note, at: time(step), length: 0.4, gain: 0.7, release: 0.4, into: band)
                }
                // Brass stabs on the beat and on the swung off-beat after beat 2, and on beat 3 for a new chord.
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
                c.glock.play(note + 24, at: at, length: min(length, 0.5), gain: 7.5, release: 0.4, into: band)
                if full {
                    c.flute.play(
                        note + 12, at: at, length: length - 0.03, gain: 0.9, release: 0.12, attack: 0.03, into: band)
                }
            }
        }
    }

    // The ending: everyone holds F6, the tune lands on C, and the bells ring.
    if parts.contains(.melody) {
        c.glock.play(96, at: end, length: 1.5, gain: 7.5, release: 2, into: band)
        c.flute.play(84, at: end, length: 3.5, gain: 0.9, release: 1.5, attack: 0.03, into: band)
    }
    if parts.contains(.chords) {
        // The piano rolls the chord up from a low F.
        for (i, note) in [41, 53, 60, 65, 69, 72, 74].enumerated() {
            c.piano.play(note, at: end + 0.03 * Double(i), length: 3.5, gain: 0.4, release: 1.5, into: band)
        }
        pad([77, 81, 84, 86], at: end, length: 3.5, gain: 0.9, release: 2)
        for note in [65, 69, 72, 74] {
            c.horn.play(note, at: end, length: 3, gain: 0.4, release: 1.5, attack: 0.05, into: band)
        }
        for note in [60, 65] {
            c.trombones.play(note, at: end, length: 3, gain: 0.45, release: 1.5, attack: 0.05, into: band)
        }
        harpRun(into: c.at(bar: 4, step: 0))
        harpRun(into: end)
    }
    if parts.contains(.bass) {
        for note in [41, 53] {
            c.bass.play(note, at: end, length: 2.5, gain: 4.4, release: 1, attack: 0.012, into: band)
        }
    }
    if parts.contains(.transitions) {
        for bar in [0, 4] { c.bellTree.play(0, at: c.at(bar: bar, step: 0), length: 4, gain: 4.2, into: drums) }
        c.bellTreeEnd.play(0, at: end, length: 5, gain: 5.5, into: drums)
        c.glockRun.play(0, at: end - 0.15, length: 5, gain: 5, into: band)
        c.sleighShake.play(0, at: end, length: 1.5, gain: 2.5, release: 0.5, into: drums)
    }

    let mixed = reverb(band, wet: 0.3, length: c.length)
    let room = reverb(drums, wet: 0.12, length: c.length)
    for i in mixed.samples.indices { mixed.samples[i] += room.samples[i] }
    return mixed
}
