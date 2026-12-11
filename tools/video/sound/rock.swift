// The theme as pop punk, from free sample libraries in ~/oss, or the folder in ROCK_SAMPLES. It plays the theme's
// chords and tune at 180 beats a minute, in a loop of 12 bars that lasts 16 seconds. The libraries, each cloned or
// unpacked into its own folder:
//
//   SMDrums                          github.com/sfzinstruments/SMDrums (public domain)
//   karoryfer.growlybass             github.com/sfzinstruments/karoryfer.growlybass (CC0)
//   freepats-electric-guitar-direct  the FreePats FSBS Electric Guitar Direct, SFZ and WAV (CC0)
//
// The form: 2 bars of drums alone, a verse with palm-muted guitars, the theme's turnaround as a pre-chorus that
// stops dead for a snare roll, then the chorus, with a tom fill in its last bar back into the drums. 2 rhythm guitars
// strum power chords in 8ths throughout, and a lead guitar plays the tune.

import Foundation

let rockRoot = URL(
    fileURLWithPath: ProcessInfo.processInfo.environment["ROCK_SAMPLES"] ?? NSHomeDirectory() + "/oss")

let rockMissing = "Put the libraries listed in tools/video/sound/rock.swift in ~/oss, or set ROCK_SAMPLES."

/// The MIDI note in a sample's name, such as "db2" or "A#5": a letter in either case, a sharp or a flat, then the
/// octave, numbered so that C4 is middle C.
func noteInAnyName(_ name: String) -> Int? {
    let steps: [Character: Int] = ["c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11]
    for part in name.split(separator: "_") {
        let chars = Array(part.lowercased())
        guard let first = chars.first, let step = steps[first] else { continue }
        var i = 1
        var shift = 0
        if i < chars.count && chars[i] == "#" {
            shift = 1
            i += 1
        } else if i + 1 < chars.count && chars[i] == "b" && chars[i + 1].isNumber {
            shift = -1
            i += 1
        }
        guard let octave = Int(String(chars[i...])) else { continue }
        return 12 * (octave + 1) + step + shift
    }
    return nil
}

/// One drum's round-robin takes at one loudness. `folder` holds RR1, RR2 and so on, each with a file for every
/// velocity, numbered from soft to loud. `velocity` runs from 0, the softest, to 1, the loudest.
func drumTakes(_ folder: String, velocity: Double) -> [Instrument] {
    let url = rockRoot.appendingPathComponent("SMDrums/Samples").appendingPathComponent(folder)
    let files = FileManager.default
    guard let takes = try? files.contentsOfDirectory(atPath: url.path).filter({ $0.hasPrefix("RR") }).sorted(),
        !takes.isEmpty
    else { fatalError("No drum samples at \(url.path). \(rockMissing)") }
    return takes.map { take in
        let dir = url.appendingPathComponent(take)
        let hits = ((try? files.contentsOfDirectory(atPath: dir.path)) ?? []).filter { $0.hasSuffix(".wav") }.sorted()
        guard !hits.isEmpty else { fatalError("No drum samples at \(dir.path)") }
        return Instrument(url: dir.appendingPathComponent(hits[Int((velocity * Double(hits.count - 1)).rounded())]))
    }
}

/// A FreePats guitar's bridge-pickup notes, in the first folder under `library` whose name starts with EGuitarFSBS.
/// `take` picks one of each note's 4 takes, at the normal strength.
func freePatsGuitar(_ library: String, take: Int) -> Instrument {
    let url = rockRoot.appendingPathComponent(library)
    let folder = (try? FileManager.default.contentsOfDirectory(atPath: url.path))?.first { $0.hasPrefix("EGuitarFSBS") }
    guard let folder else { fatalError("No guitar samples at \(url.path). \(rockMissing)") }
    return Instrument(
        notesIn: url.appendingPathComponent(folder).appendingPathComponent("samples/bridge"),
        where: { $0.hasSuffix(String(format: "_%02d.wav", take)) && !$0.contains("soft") }, note: noteInAnyName,
        missing: rockMissing)
}

/// The pop punk version's timing and form, at 180 beats a minute.
enum RockScore {
    static let beat = 1.0 / 3
    static let barLength = 4 * beat
    static let eighth = beat / 2
    /// Which of the theme's chords each bar plays: 2 bars of drums alone, the verse, the pre-chorus, then the chorus.
    static let form: [Int?] = [nil, nil, 0, 1, 2, 3, 4, 5, 0, 1, 2, 3]
    static let length = Double(form.count) * barLength
    static let verse = 2
    static let preChorus = 6
    /// The band stops halfway through the pre-chorus's last bar, and a snare roll leads into the chorus.
    static let stopBar = 7
    static let stop = (Double(stopBar) + 0.5) * barLength
    static let chorus = 8
    /// The chorus's last bar, with a tom fill back into the drums.
    static let tag = 11

    /// Each tune note of a bar, with how long it lasts: until the next note, across the bar line too, or to the end
    /// of the bar before the drums play alone.
    static func tune(bar: Int) -> [(at: Double, note: Int, length: Double)] {
        guard let chord = form[bar] else { return [] }
        let notes = Score.melody[chord]
        let following = form[(bar + 1) % form.count]
        let steps = notes + (following.map { Score.melody[$0] } ?? Array(repeating: nil, count: 8))
        return (0..<8).compactMap { step in
            guard let note = notes[step] else { return nil }
            let next = (step + 1..<16).first { steps[$0] != nil } ?? (following == nil ? 8 : 16)
            return (Double(bar) * barLength + Double(step) * eighth, note, Double(next - step) * eighth)
        }
    }
}

enum Rock {
    static let kick = drumTakes("SMDrum Stereo (Samples)/Kik_Stereo", velocity: 0.95)
    static let snare = drumTakes("SMDrum Stereo (Samples)/Snare65_Reg_Stereo", velocity: 0.95)
    static let snareSoft = drumTakes("SMDrum Stereo (Samples)/Snare65_Reg_Stereo", velocity: 0.5)
    /// High to low.
    static let toms = (1...4).map { drumTakes("SMDrum Stereo (Samples)/Toms_Stereo/Tom\($0)", velocity: 0.9) }
    static let hat = drumTakes("SMD Cymbals Stereo (Samples)/Hi-Hat (Samples)/01 Hat Tight 1", velocity: 0.7)
    static let hatLoose = drumTakes("SMD Cymbals Stereo (Samples)/Hi-Hat (Samples)/02 Hat, Loose", velocity: 0.75)
    static let crash = drumTakes("SMD Cymbals Stereo (Samples)/Crash (Samples)/Crash 16 (Samples)", velocity: 0.95)
    static let crashHigh = drumTakes("SMD Cymbals Stereo (Samples)/Crash (Samples)/Crash 17 (Samples)", velocity: 0.95)

    static let bass = Instrument(
        notesIn: rockRoot.appendingPathComponent("karoryfer.growlybass/sustain"), where: { $0.contains("_ff_rr1") },
        note: noteInAnyName, missing: rockMissing)

    /// The 4 takes of each note, recorded straight from the guitar, for `overdrive` to play through an amp.
    static let guitar = (1...4).map { freePatsGuitar("freepats-electric-guitar-direct", take: $0) }
}

/// A one-pole high-pass filter.
struct HighPass {
    var x = 0.0
    var y = 0.0

    mutating func callAsFunction(_ input: Double, cutoff: Double) -> Double {
        let rc = 1 / (2 * .pi * cutoff)
        y = rc / (rc + 1 / sampleRate) * (y + input - x)
        x = input
        return y
    }
}

/// A guitar amp turned up. A high-pass at `tight` hertz keeps the low end from turning to mud, 2 stages of soft
/// clipping distort it, and 3 low-passes at `tone` hertz stand in for the speaker. `level` sets the output level.
func overdrive(_ track: Track, drive: Double, level: Double, tight: Double = 150, tone: Double = 4500) {
    var input = HighPass()
    var output = HighPass()
    var speaker = (LowPass(), LowPass(), LowPass())
    for i in track.samples.indices {
        let first = tanh(drive * input(Double(track.samples[i]), cutoff: tight))
        // The offset clips one side harder, as a valve does.
        let second = tanh(2 * first + 0.2) - tanh(0.2)
        let y = speaker.2(speaker.1(speaker.0(second, cutoff: tone), cutoff: tone), cutoff: tone)
        track.samples[i] = Float(level * output(y, cutoff: 60))
    }
}

/// A power chord on `root`: the root, the fifth and the octave, low on the guitar, or an octave up when `high`.
func powerChord(_ root: Int, high: Bool = false) -> [Int] {
    var base = root
    while base >= 52 { base -= 12 }
    while base < 40 { base += 12 }
    if high { base += 12 }
    return [base, base + 7, base + 12]
}

/// A downstroke across a power chord, low string first. Palm-muted strums are short and die away fast.
func strum(
    _ guitar: Instrument, _ chord: [Int], at: Double, length: Double, gain: Double, muted: Bool, into track: Track
) {
    for (i, note) in chord.enumerated() {
        guitar.play(
            note, at: at + Double(i) * 0.005, length: length, gain: gain, release: muted ? 0.03 : 0.05,
            swell: muted ? { exp(-$0 * 14) } : nil, into: track)
    }
}

/// A held lead note, with vibrato that comes in after the first 0.12 seconds.
func playLead(_ guitar: Instrument, _ note: Int, at: Double, length: Double, gain: Double, into track: Track) {
    let sample = guitar.notes.min { abs($0.note - note) < abs($1.note - note) }!
    let speed = pow(2, Double(note - sample.note) / 12) * sample.rate
    var position = 0.0
    track.add(at: at, length: length + 0.06, gain: gain) { u in
        let depth = 0.012 * clamp01((u - 0.12) / 0.15)
        position += speed * (1 + depth * sin(2 * .pi * 5.5 * u)) / sampleRate
        let fade = u < length ? 1 : max(0, 1 - (u - length) / 0.06)
        return sample.at(position) * min(1, u / 0.004) * fade
    }
}

/// The theme played by a pop punk band, in the given parts.
func rockTheme(_ parts: Set<Part>) -> Track {
    let r = Rock.self
    let s = RockScore.self
    let seconds = s.length + 3
    let drums = Track(seconds: seconds)
    let bass = Track(seconds: seconds)
    let open = (Track(seconds: seconds), Track(seconds: seconds))
    let muted = Track(seconds: seconds)
    let lead = Track(seconds: seconds)
    var hits = 0
    func hit(_ takes: [Instrument], _ at: Double, gain: Double, length: Double = 0.5) {
        hits += 1
        takes[hits % takes.count].play(0, at: at, length: length, gain: gain, release: 0.05, into: drums)
    }

    for bar in 0..<s.form.count {
        let start = Double(bar) * s.barLength
        let verse = bar < s.preChorus
        let chorus = bar >= s.chorus
        func t(_ step: Int) -> Double { start + Double(step) * s.eighth }
        func stopped(_ step: Int) -> Bool { t(step) >= s.stop && t(step) < Double(s.chorus) * s.barLength }

        if parts.contains(.drums) {
            let kicks = verse ? [0, 3, 4] : [0, 2, 4, 6] + (chorus && bar != s.tag ? [7] : [])
            for step in 0..<8 where !stopped(step) {
                let fill = (bar == s.tag && step >= 4) || (bar == s.verse - 1 && step >= 6)
                if kicks.contains(step) { hit(r.kick, t(step), gain: 1.25) }
                if step % 4 == 2 && !fill { hit(r.snare, t(step), gain: 1.15) }
                if !fill && !(step == 0 && bar % 2 == 0) {
                    hit(verse ? r.hat : r.hatLoose, t(step), gain: step % 2 == 0 ? 0.55 : 0.38, length: 0.15)
                }
            }
            if bar == s.stopBar {
                for i in 0..<8 {
                    let at = s.stop + Double(i) * s.eighth / 2
                    hit(i < 4 ? r.snareSoft : r.snare, at, gain: 0.4 + 0.11 * Double(i))
                }
            }
            if bar == s.tag {
                for i in 0..<8 { hit(r.toms[i / 2], t(4) + Double(i) * s.eighth / 2, gain: 0.75) }
            }
            // A snare pickup into the verse.
            if bar == s.verse - 1 {
                for i in 0..<4 { hit(r.snare, t(6) + Double(i) * s.eighth / 2, gain: 0.6 + 0.12 * Double(i)) }
            }
        }

        if parts.contains(.transitions) && (bar % 2 == 0 || chorus) {
            hit(bar % 4 == 2 ? r.crashHigh : r.crash, start, gain: 0.55, length: 2.5)
        }

        guard let chord = s.form[bar] else { continue }
        let root = Score.roots[chord]

        if parts.contains(.bass) {
            for step in 0..<8 where !stopped(step) {
                r.bass.play(root - 12, at: t(step), length: s.eighth - 0.02, gain: 0.45, release: 0.03, into: bass)
            }
        }

        if parts.contains(.chords) {
            for step in 0..<8 where !stopped(step) {
                let gain = step % 2 == 0 ? 1 : 0.8
                if verse {
                    for g in [0, 2] {
                        strum(
                            r.guitar[g + step % 2], powerChord(root), at: t(step) + Double(g) * 0.004,
                            length: 0.08, gain: gain, muted: true, into: muted)
                    }
                    continue
                }
                // Ringing hits where the band stops, and under the tom fill.
                let ring = (bar == s.stopBar && (step == 0 || step == 3)) || (bar == s.tag && step == 4)
                let silent = (bar == s.stopBar && !ring) || (bar == s.tag && step > 4)
                guard !silent else { continue }
                let length = ring ? Double(step == 0 ? 3 : step == 3 ? 1 : 4) * s.eighth : s.eighth - 0.01
                strum(
                    r.guitar[step % 2], powerChord(root), at: t(step), length: length, gain: gain, muted: false,
                    into: open.0)
                strum(
                    r.guitar[2 + step % 2], powerChord(root, high: chorus), at: t(step) + 0.008, length: length,
                    gain: gain, muted: false, into: open.1)
            }
        }

        if parts.contains(.melody) {
            for (i, (at, note, length)) in s.tune(bar: bar).enumerated() {
                let octave = verse ? 0 : 12
                playLead(r.guitar[i % 4], note + octave, at: at, length: length - 0.02, gain: 1, into: lead)
                if chorus {
                    playLead(r.guitar[(i + 2) % 4], note, at: at + 0.006, length: length - 0.02, gain: 0.7, into: lead)
                }
            }
        }
    }

    overdrive(open.0, drive: 30, level: 0.087)
    overdrive(open.1, drive: 30, level: 0.087, tone: 4000)
    overdrive(muted, drive: 30, level: 0.135, tone: 3000)
    overdrive(lead, drive: 12, level: 0.12, tight: 300, tone: 5500)
    let band = Track(seconds: seconds)
    for i in band.samples.indices {
        band.samples[i] = bass.samples[i] + open.0.samples[i] + open.1.samples[i] + muted.samples[i]
    }
    let mixed = reverb(band, wet: 0.04, length: s.length)
    let room = reverb(drums, wet: 0.06, length: s.length)
    let hall = reverb(lead, wet: 0.15, length: s.length)
    for i in mixed.samples.indices { mixed.samples[i] += room.samples[i] + hall.samples[i] }
    return mixed
}
