// The theme played by a pop band of recorded instruments, from the sample library in orchestra.swift. It keeps the
// chiptune theme's notes, form, hush and drop, so it fits any video cut to the theme.
//
// Drums: a concert bass drum over the theme's synth kick, a snare on 2 and 4, a tambourine on the off-beats.
// Bass: double bass pizzicato. Chords: a marimba arpeggio, piano off-beats, a violin pad and horn stabs.
// Tune: xylophone and violin pizzicato, then trumpet, then trumpet and violins on the drop.
// `BandLineup` lets a video bring the band in one part at a time, over the chiptune.

import Foundation

enum Band {
    // Octave offsets are measured from the samples: the pitch each file sounds against the note in its name.
    static let bass = Instrument("Strings/Solo Contrabass/Pizz", layer: "_v3_rr1", octaves: 1)
    static let marimba = Instrument("Percussion/Marimba", layer: "_loud_01", octaves: 1)
    static let xylo = Instrument("Percussion/Xylo", layer: "_ff_01", octaves: 1)
    static let harp = Instrument("Strings/Harp", layer: "_mf")
    static let piano = Orchestra.piano
    static let pizz = Instrument("Strings/Violin Section/Pizz", layer: "_v2_rr1", octaves: 2)
    static let violins = Orchestra.violins
    static let violinsLoud = Orchestra.violinsLoud
    /// 2 takes of each staccato note, played in turn, so repeated notes do not sound copied.
    static let trumpets = [
        Instrument("Brass/Trumpet/stac", layer: "_v2_rr1", octaves: 1),
        Instrument("Brass/Trumpet/stac", layer: "_v2_rr2", octaves: 1),
    ]
    static let horn = Orchestra.horn

    static let kick = Instrument(file: "Percussion/BDrumNewhit_v5_rr1_Sum.wav")
    static let snares = [
        Instrument(file: "Percussion/Snare2-HitSN_v5_rr1_Sum.wav"),
        Instrument(file: "Percussion/Snare2-HitSN_v5_rr2_Sum.wav"),
    ]
    static let softSnares = [
        Instrument(file: "Percussion/Snare2-HitSN_v3_rr1_Sum.wav"),
        Instrument(file: "Percussion/Snare2-HitSN_v3_rr2_Sum.wav"),
    ]
    static let tambourines = [
        Instrument(file: "Percussion/Tamb1-Hit_v1_rr1_Sum.wav"),
        Instrument(file: "Percussion/Tamb1-Hit_v1_rr2_Sum.wav"),
    ]
    static let tambourineRoll = Instrument(file: "Percussion/Tamb1-Roll_v2_rr1_Sum.wav")
    static let snareRoll = Instrument(file: "Percussion/Snare2-rollSN_v3_rr1_Sum.wav")
    static let triangle = Instrument(file: "Percussion/Triangle3-Hit_v1_rr1_Sum.wav")
    static let crash = Orchestra.crash
}

/// Who plays what, and from when, in seconds. A part is silent until the band takes it over, so a video can play
/// the chiptune's part until then. The defaults are the full band from the start.
struct BandLineup {
    var drums = 0.0
    var bass = 0.0
    var chords = 0.0
    var tune = 0.0
    /// The arpeggio's instrument and its level.
    var arpeggio = Band.marimba
    var arpeggioGain = 0.5
    /// When the trumpet takes the tune from the xylophone and plucked violins.
    var trumpet = 8.0
    /// When the piano's off-beats and the violin pad come in. Nil leaves them out.
    var piano: Double? = 4.0
    var pad: Double? = 8.0
    /// The colour that makes it a full band: a triangle, a harp in the hush, xylophone on the tune and horn stabs.
    var flourishes = true
}

/// The concert bass drum, cut short, over the theme's synth kick, which gives the punch a phone speaker can play.
func bandKick(_ at: Double, gain: Double, into track: Track) {
    Band.kick.play(0, at: at, length: 0.22, gain: gain * 0.9, release: 0.08, into: track)
    track.add(at: at, length: 0.2, gain: gain * 0.5, glide(from: 170, to: 55, over: 0.07) >>> { $0 * exp(-$1 * 14) })
}

/// The theme played by the band, in the given parts. The drums get a small room and the rest a hall.
func bandTheme(_ parts: Set<Part>, lineup: BandLineup = BandLineup()) -> Track {
    let b = Band.self
    let drums = Track(seconds: duration + 3)
    let band = Track(seconds: duration + 3)
    let hush = Music.breakdown
    let drop = Music.drop
    let quiet = hush..<drop

    if parts.contains(.drums) {
        for beat in 0..<Int(duration / Score.beat) {
            let t = Double(beat) * Score.beat
            guard t >= lineup.drums && !quiet.contains(t) else { continue }
            bandKick(t, gain: 1, into: drums)
            if beat % 2 == 1 {
                b.snares[beat / 2 % 2].play(0, at: t, length: 0.5, gain: 0.9, release: 0.1, into: drums)
            }
            // The tambourine on the off-beats, and in 16ths through the lift and after the drop.
            b.tambourines[beat % 2].play(0, at: t + 0.25, length: 0.2, gain: 0.5, release: 0.05, into: drums)
            if (8..<12).contains(t) || t >= drop {
                for sixteenth in [0.125, 0.375] {
                    b.tambourines[1].play(0, at: t + sixteenth, length: 0.12, gain: 0.25, release: 0.04, into: drums)
                }
            }
        }
        for bar in [2, 3, 4, 5] where lineup.flourishes {
            b.triangle.play(0, at: Double(bar) * 2, length: 1.5, gain: 0.35, into: drums)
        }
        // The build: snare 8ths, louder through the half-bar before the hush.
        for i in 0..<8 {
            b.softSnares[i % 2].play(
                0, at: 12 + Double(i) * 0.125, length: 0.2, gain: 0.35 + 0.06 * Double(i), release: 0.05, into: drums)
        }
        // A fill into the loop's crash.
        for i in 0..<4 {
            b.snares[i % 2].play(
                0, at: duration - 0.5 + Double(i) * 0.125, length: 0.15, gain: 0.5 + 0.15 * Double(i), release: 0.04,
                into: drums)
        }
    }

    for bar in 0..<Score.form.count {
        let start = Double(bar) * 2
        let chord = Score.chords[Score.form[bar]]
        let root = Score.roots[Score.form[bar]]

        for step in 0..<8 {
            let t = start + Double(step) * 0.25
            if parts.contains(.bass) && t >= lineup.bass && !quiet.contains(t) {
                b.bass.play(root + (step % 2) * 12, at: t, length: 0.22, gain: 4.0, release: 0.06, into: band)
            }
            guard parts.contains(.chords) && t >= lineup.chords else { continue }
            // The arpeggio, and softly in the hush, on harp for the full band.
            for half in 0..<2 {
                let note = (chord + chord.map { $0 + 12 })[Score.arpeggio[(step * 2 + half) % 8]]
                let at = t + Double(half) * 0.125
                if quiet.contains(at) && lineup.flourishes {
                    b.harp.play(note + 12, at: at, length: 0.4, gain: 1.0, release: 0.4, into: band)
                } else {
                    let gain = lineup.arpeggioGain * (quiet.contains(at) ? 0.6 : 1)
                    lineup.arpeggio.play(note, at: at, length: 0.2, gain: gain, release: 0.1, into: band)
                }
            }
        }

        if parts.contains(.chords) {
            for beat in 0..<4 {
                let at = start + Double(beat) * Score.beat + 0.25
                guard let piano = lineup.piano, at >= piano && !quiet.contains(at) else { continue }
                for note in chord { b.piano.play(note, at: at, length: 0.14, gain: 0.7, release: 0.08, into: band) }
            }
            // Bar 7 is the build and the hush, which the pad leaves bare.
            if let pad = lineup.pad, start >= pad && bar != 6 {
                for note in chord {
                    b.violins.play(
                        note + 12, at: start, length: 2, gain: start >= drop ? 0.5 : 0.4, release: 0.3, attack: 0.25,
                        from: 0.2, into: band)
                }
            }
            // Horn stabs through the turnaround.
            if bar >= 8 && lineup.flourishes {
                for note in chord {
                    b.horn.play(note, at: start, length: 0.4, gain: 0.7, release: 0.2, attack: 0.01, into: band)
                    b.horn.play(note, at: start + 1, length: 0.4, gain: 0.65, release: 0.2, attack: 0.01, into: band)
                }
            }
        }

        if parts.contains(.melody) {
            for (i, (at, note, length)) in Score.tune(bar: bar).enumerated()
            where at >= lineup.tune && !quiet.contains(at) {
                let trumpet = b.trumpets[i % 2]
                let xylophone = lineup.flourishes ? (at < drop ? 0.55 : 0.6) : 0
                if at < lineup.trumpet {
                    b.xylo.play(note + 12, at: at, length: 0.3, gain: 1.0, release: 0.3, into: band)
                    b.pizz.play(note, at: at, length: 0.3, gain: 1.25, release: 0.15, into: band)
                } else {
                    trumpet.play(
                        note, at: at, length: min(length, 0.3), gain: at < drop ? 1.4 : 1.5, release: 0.1, into: band)
                    if at >= drop {
                        b.violinsLoud.play(
                            note + 12, at: at, length: length - 0.02, gain: 0.8, release: 0.12, attack: 0.02,
                            into: band)
                    }
                    if xylophone > 0 {
                        b.xylo.play(note + 12, at: at, length: 0.3, gain: xylophone, release: 0.3, into: band)
                    }
                }
            }
        }
    }

    if parts.contains(.transitions) {
        for hit in [lineup.drums, drop] { b.crash.play(0, at: hit, length: 3, gain: 0.5, into: drums) }
        b.crash.playReversed(endingAt: drop, length: 1.0, gain: 0.4, into: drums)
        b.snareRoll.play(0, at: hush, length: 1, gain: 0.5, release: 0.02, swell: { u in 0.2 + 1.2 * u }, into: drums)
        b.tambourineRoll.play(
            0, at: hush + 0.5, length: 0.5, gain: 0.4, release: 0.02, swell: { u in u * 2 }, into: drums)
    }

    let mixed = reverb(band, wet: 0.22, length: duration)
    let room = reverb(drums, wet: 0.1, length: duration)
    for i in mixed.samples.indices { mixed.samples[i] += room.samples[i] }
    return mixed
}
