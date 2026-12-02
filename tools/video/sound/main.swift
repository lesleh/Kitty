// Makes the music and sound effects for the TikTok videos, as 48 kHz stereo WAV files.
// Run it through a video's script, such as tools/video/2026-12-01-cursor.sh, which builds it with shared.swift,
// then mixes and sets the loudness.
//
//   sound <out-dir> <video>   writes music.wav, the video's sound effects (sfx.wav for the cursor video,
//                             sfx-<video>.wav for the others), stems/<instrument>.wav for each instrument,
//                             and an Audacity project of the music and the video's sound effects in audacity/

import Foundation

let sampleRate = 48_000.0

/// A mono track of samples, mixed by adding sounds into it.
final class Track {
    var samples: [Float]

    init(seconds: Double) {
        samples = Array(repeating: 0, count: Int(seconds * sampleRate))
    }

    /// Adds a sound starting at `at`. The closure gets seconds since the sound started. The last
    /// 3 milliseconds fade out, so a sound cut off while still playing doesn't end in a click.
    func add(at: Double, length: Double, gain: Double = 1, _ sound: (Double) -> Double) {
        let start = Int(at * sampleRate)
        let count = Int(length * sampleRate)
        let fade = Double(Int(0.003 * sampleRate))
        for i in 0..<count where start + i >= 0 && start + i < samples.count {
            let tail = min(1, Double(count - i) / fade)
            samples[start + i] += Float(sound(Double(i) / sampleRate) * gain * tail)
        }
    }
}

/// Repeatable white noise.
struct Noise {
    var state: UInt64 = 0x2545_f491_4f6c_dd1d

    mutating func next() -> Double {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return Double(state % 20_000) / 10_000 - 1
    }
}

/// A one-pole low-pass filter.
struct LowPass {
    var y = 0.0

    mutating func callAsFunction(_ x: Double, cutoff: Double) -> Double {
        y += (1 - exp(-2 * .pi * cutoff / sampleRate)) * (x - y)
        return y
    }
}

func midi(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }
func square(_ phase: Double, duty: Double = 0.5) -> Double { phase.truncatingRemainder(dividingBy: 1) < duty ? 1 : -1 }
func triangle(_ phase: Double) -> Double { 4 * abs(phase.truncatingRemainder(dividingBy: 1) - 0.5) - 1 }

/// A sine whose pitch glides from `from` to `to` over `over` seconds.
func glide(from: Double, to: Double, over: Double) -> (Double) -> Double {
    var phase = 0.0
    return { u in
        phase += lerp(from, to, clamp01(u / over)) / sampleRate
        return sin(2 * .pi * phase)
    }
}

/// The instruments in the music, for writing each one to its own file.
enum Part: String, CaseIterable {
    case drums, bass, chords, melody
    /// The crashes, and the rising build into the wake.
    case transitions
}

/// Fixed noise for each drum sound, so every hit of one drum is the same and repeated bars match.
enum Seed {
    static let clap: UInt64 = 0x1f83_d9ab_fb41_bd6b
    static let hat: UInt64 = 0x5be0_cd19_137e_2179
    static let riser: UInt64 = 0x6a09_e667_f3bc_c908
    static let roll: UInt64 = 0xbb67_ae85_84ca_a73b
    static let crash: UInt64 = 0x3c6e_f372_fe94_f82b
}

/// Original chiptune at 120 beats a minute, in 10 bars of 2 seconds: F, C, Dm, Bb, twice, then a Gm, C7
/// turnaround whose tune climbs into the first bar, so the loop pulls back into the start. The drums drop
/// out for the breakdown and come back on the drop.

func music(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: duration)
    let beat = 0.5
    let breakdown = Music.breakdown..<Music.drop
    // F, C, Dm and Bb, then the turnaround: Gm and C7.
    let chords = [[65, 69, 72], [60, 64, 67], [62, 65, 69], [58, 62, 65], [62, 67, 70], [60, 64, 70]]
    let roots = [53, 48, 50, 46, 43, 48]
    let melody: [[Int?]] = [
        [72, nil, 69, nil, 72, 74, 72, nil], [67, nil, 64, nil, 67, 69, 67, nil],
        [69, nil, 65, nil, 69, 72, 74, nil], [72, nil, 70, nil, 69, nil, 65, nil],
        [70, nil, 67, nil, 70, 72, 70, nil], [67, nil, 64, nil, 67, 69, 70, 71],
    ]
    // Which chord each bar plays.
    let form = [0, 1, 2, 3, 0, 1, 2, 3, 4, 5]
    for b in 0..<Int(duration / beat) where parts.contains(.drums) {
        let t = Double(b) * beat
        guard !breakdown.contains(t) else { continue }
        track.add(at: t, length: 0.2, gain: 0.8, glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) })
        if b % 2 == 1 {
            var noise = Noise(state: Seed.clap)
            var hp = 0.0
            track.add(at: t, length: 0.18, gain: 0.3) { u in
                let n = noise.next()
                defer { hp = n }
                return (n - hp) * exp(-u * 22)
            }
        }
        var noise = Noise(state: Seed.hat)
        var hiss = 0.0
        track.add(at: t + beat / 2, length: 0.05, gain: 0.1) { u in
            let n = noise.next()
            defer { hiss = n }
            return (n - hiss) * exp(-u * 90)
        }
    }

    for bar in 0..<Int(duration / 2) {
        let chord = chords[form[bar]]
        for step in 0..<8 {
            let t = Double(bar) * 2 + Double(step) * 0.25
            let quiet = breakdown.contains(t)
            if !quiet && parts.contains(.bass) {
                let bassNote = midi(roots[form[bar]] + (step % 2) * 12)
                // A 3-millisecond fade-in, because a triangle wave starts at its peak and would click.
                track.add(at: t, length: 0.24, gain: 0.24) { u in triangle(u * bassNote) * min(1, u * 333) * exp(-u * 6)
                }
            }
            if !quiet && parts.contains(.melody), let note = melody[form[bar]][step] {
                let f = midi(note + 12)
                track.add(at: t, length: 0.24, gain: 0.07) { u in
                    square(u * f * (1 + 0.004 * sin(u * 35))) * min(1, u * 200) * exp(-u * 5)
                }
            }
            for half in 0..<2 where parts.contains(.chords) {
                let s = step * 2 + half
                let tones = chord + chord.map { $0 + 12 }
                let f = midi(tones[[0, 1, 2, 3, 4, 5, 4, 3][s % 8]] + 12)
                track.add(at: t + Double(half) * 0.125, length: 0.12, gain: quiet ? 0.08 : 0.05) { u in
                    (quiet ? triangle(u * f) : square(u * f, duty: 0.25)) * exp(-u * 18)
                }
            }
        }
    }

    guard parts.contains(.transitions) else { return track }
    // The build into the wake: a rising noise sweep and a snare roll, then a crash on the drop.
    var filter = LowPass()
    var riser = Noise(state: Seed.riser)
    track.add(at: Music.breakdown, length: 1.0, gain: 0.28) { u in filter(riser.next(), cutoff: 300 + 6000 * u * u) * u
    }
    for i in 0..<8 {
        var noise = Noise(state: Seed.roll)
        var hp = 0.0
        track.add(at: 13.5 + Double(i) * 0.0625, length: 0.06, gain: 0.08 + 0.03 * Double(i)) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 40)
        }
    }
    // A short rise at the very end, so every replay starts on the crash.
    var loopFilter = LowPass()
    var loopNoise = Noise(state: Seed.riser)
    track.add(at: duration - 0.5, length: 0.5, gain: 0.22) { u in
        loopFilter(loopNoise.next(), cutoff: 400 + 8000 * pow(u / 0.5, 2)) * (u / 0.5)
    }
    for crash in [0, Music.drop] {
        var noise = Noise(state: Seed.crash)
        var hp = 0.0
        track.add(at: crash, length: 1.4, gain: 0.16) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 3)
        }
    }
    return track
}

infix operator >>> : AdditionPrecedence

/// Shapes a sound: `sound >>> { sample, seconds in ... }`.
func >>> (sound: @escaping (Double) -> Double, shape: @escaping (Double, Double) -> Double) -> (Double) -> Double {
    { u in shape(sound(u), u) }
}

/// Sound effects in time with a video's pictures.
func effects(_ video: Video) -> Track {
    let track = Track(seconds: duration)
    // Each kind of sound gets the same noise every time, so repeats of it match.
    let seed: UInt64 = 0x9e37_79b9_7f4a_7c15

    func swipe(_ at: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at - 0.03, length: 0.16, gain: 0.7) { u in
            filter(noise.next(), cutoff: 9000 * exp(-u * 18) + 500) * min(1, u * 120) * exp(-u * 20)
        }
        track.add(at: at, length: 0.12, gain: 0.35, glide(from: 1400, to: 250, over: 0.1) >>> { $0 * exp(-$1 * 25) })
    }
    func click(_ at: Double) {
        track.add(at: at, length: 0.03, gain: 0.35) { u in sin(2 * .pi * 3200 * u) * exp(-u * 220) }
    }
    func pop(_ at: Double, _ pitch: Double = 1) {
        track.add(
            at: at, length: 0.14, gain: 0.45,
            glide(from: 520 * pitch, to: 1350 * pitch, over: 0.07) >>> { $0 * exp(-$1 * 22) })
    }
    func tick(_ at: Double, gain: Double = 0.18) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: 0.03, gain: gain) { u in filter(noise.next(), cutoff: 2500) * exp(-u * 150) }
    }
    func whoosh(_ at: Double, length: Double, gain: Double) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at, length: length, gain: gain) { u in
            let shape = sin(.pi * u / length)
            return filter(noise.next(), cutoff: 300 + 2800 * shape) * shape
        }
    }
    func blip(_ at: Double, _ note: Int, gain: Double = 0.16) {
        let f = midi(note)
        track.add(at: at, length: 0.1, gain: gain) { u in square(u * f) * exp(-u * 30) }
    }

    // The purr: a rumble pulsing about 24 times a second.
    func purr(_ at: Double) {
        var purrFilter = LowPass()
        var noise = Noise(state: seed)
        track.add(at: at, length: 1.0, gain: 2.0) { u in
            let pulse = pow(0.5 + 0.5 * sin(2 * .pi * 24 * u), 2)
            return purrFilter(noise.next(), cutoff: 650) * pulse * min(1, u * 10) * min(1, (1 - u) * 6)
        }
    }
    // The crouch shifting side to side, the leap, and the landing.
    func pounce(wiggle: Double, leap: Double, landing: Double) {
        for i in 0..<6 { tick(wiggle + Double(i) * 0.12, gain: 0.12) }
        whoosh(leap, length: 0.9, gain: 0.45)
        track.add(at: landing, length: 0.3, gain: 0.9, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        tick(landing, gain: 0.4)
    }
    func zoomies(_ at: Double) {
        whoosh(at, length: 0.45, gain: 0.45)
        for i in 0..<Int(2.0 / 0.14) { tick(at + Double(i) * 0.14, gain: 0.16) }
    }
    // A sleepy downward sigh.
    func sigh(_ at: Double) {
        track.add(
            at: at, length: 0.7, gain: 0.12, glide(from: 520, to: 260, over: 0.7) >>> { s, u in s * sin(.pi * u / 0.7) }
        )
    }
    func sparkle(_ at: Double) {
        for (i, note) in [84, 89, 93, 96].enumerated() { blip(at + Double(i) * 0.06, note, gain: 0.1) }
    }

    switch video {
    case .cursor:
        for hit in Cue.swats { swipe(hit) }
        // The flash-forward: a quick whoosh into each glimpse, the pat's click and heart, and a coat blip.
        for at in Cue.glimpses { whoosh(at - 0.06, length: 0.16, gain: 0.3) }
        click(Cue.glimpses[2])
        pop(Cue.glimpses[2])
        blip(Cue.glimpses[3], 89)
        for pat in Cue.pats { click(pat) }
        // The hearts, each pop a little higher.
        for (pat, pitch) in zip(Cue.pats, [1, 1.12, 1.26]) { pop(pat, pitch) }
        purr(Cue.pats[3])
        pounce(wiggle: Cue.wiggle, leap: Cue.leap, landing: Cue.landing)
        zoomies(Cue.zoomies)
        // Licks while grooming.
        for at in [11.18, 11.54, 11.9] { tick(at, gain: 0.08) }
        whoosh(Cue.wake, length: 0.25, gain: 0.35)
        sigh(14.1)
        let scale = [77, 79, 81, 84, 86, 89, 91, 93]
        for (i, note) in scale.enumerated() { blip(Cue.coats + Double(i) * 0.25, note) }
        sparkle(Cue.outro)

    case .coats:
        for hit in CoatCue.swats { swipe(hit) }
        // A chime as each coat gets its moment, a step higher each time.
        let moments = [CoatCue.ginger, CoatCue.calico, CoatCue.black, CoatCue.tabby]
        for (at, note) in zip(moments, [84, 86, 89, 91]) { blip(at, note, gain: 0.12) }
        zoomies(CoatCue.ginger)
        // Licks while the calico grooms.
        for lick in [0.72, 1.16, 1.6] { tick(CoatCue.calico + lick, gain: 0.08) }
        pounce(wiggle: CoatCue.wiggle, leap: CoatCue.leap, landing: CoatCue.landing)
        for pat in CoatCue.pats { click(pat) }
        for (pat, pitch) in zip(CoatCue.pats, [1, 1.12, 1.26]) { pop(pat, pitch) }
        purr(CoatCue.pats[3])
        sigh(CoatCue.lightsOut + 0.1)
        // The mystery cat hops in on the drop: a whoosh, a low pop and two questioning notes.
        whoosh(CoatCue.reveal, length: 0.25, gain: 0.35)
        pop(CoatCue.reveal, 0.7)
        blip(CoatCue.reveal + 0.3, 81, gain: 0.12)
        blip(CoatCue.reveal + 0.45, 86, gain: 0.12)
        swipe(CoatCue.mysterySwat)
        sparkle(CoatCue.outro)

    case .sphynx:
        swipe(SphynxCue.swat)
        // A chime for each clue, a step higher each time.
        for (at, note) in zip(SphynxCue.clues, [84, 86, 89, 91]) { blip(at, note, gain: 0.12) }
        // The ears stretch up a step at a time, each a little higher.
        for (i, at) in SphynxCue.earSteps.enumerated() {
            let low = 300 * pow(1.25, Double(i))
            track.add(
                at: at, length: 0.16, gain: 0.3, glide(from: low, to: low * 2, over: 0.12) >>> { $0 * exp(-$1 * 14) })
        }
        // The tail thins with a quick downward zip.
        for at in SphynxCue.tailSteps {
            track.add(
                at: at, length: 0.1, gain: 0.25, glide(from: 1800, to: 500, over: 0.08) >>> { $0 * exp(-$1 * 20) })
        }
        // Shivering: a rattle of teeth, and the odd tinkle of falling snow.
        var rattle = Noise(state: seed)
        var rattleFilter = LowPass()
        track.add(at: SphynxCue.clues[2], length: 1.8, gain: 0.5) { u in
            let chatter = 0.5 + 0.5 * sin(2 * .pi * 18 * u)
            return rattleFilter(rattle.next(), cutoff: 1800) * chatter * min(1, u * 8) * min(1, (1.8 - u) * 4)
        }
        for (i, at) in [6.25, 6.75, 7.25, 7.75].enumerated() { blip(at, [96, 100, 98, 103][i], gain: 0.05) }
        sparkle(SphynxCue.aqua)
        for i in 0..<20 { tick(SphynxCue.wiggle + Double(i) * 0.12, gain: 0.1) }
        // The drumroll: hits closer together and louder towards the drop.
        var at = SphynxCue.drumroll
        while at < SphynxCue.reveal - 0.03 {
            let u = (at - SphynxCue.drumroll) / (SphynxCue.reveal - SphynxCue.drumroll)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
        // The reveal: a whoosh, a burst, a thud and a sparkle.
        whoosh(SphynxCue.reveal - 0.1, length: 0.3, gain: 0.4)
        pop(SphynxCue.reveal, 0.9)
        track.add(
            at: SphynxCue.reveal, length: 0.3, gain: 0.8,
            glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        sparkle(SphynxCue.reveal + 0.08)
        // Licks while grooming.
        for lick in [0.18, 0.58, 0.98] { tick(SphynxCue.groom + lick, gain: 0.08) }
        sparkle(SphynxCue.outro)
        // Lights off: a low pop as it turns back into a mystery cat.
        pop(SphynxCue.lightsOff, 0.6)

    case .yarn:
        // Each hit: a swipe, and a chime a step higher for each one in the combo. The chime is a triangle
        // wave with a short fade-in, because a square wave's hard edge on the beat pushes the encoded peak
        // over full scale.
        func chime(_ at: Double, _ note: Int, gain: Double = 0.14) {
            let f = midi(note)
            track.add(at: at, length: 0.16, gain: gain) { u in triangle(u * f) * min(1, u * 300) * exp(-u * 22) }
        }
        let hits = YarnCue.rally + YarnCue.bats
        for (hit, note) in zip(hits, [84, 86, 88, 89, 91]) {
            swipe(hit)
            chime(hit + 0.04, note)
        }
        // The ball's own sounds, from its flight: a soft thud for each bounce, a boing off the edge of the screen.
        for event in flyYarn().events {
            switch event {
            case .bounce(let at, let speed) where speed > 80:
                track.add(
                    at: at, length: 0.09, gain: 0.5 * min(1, speed / 600),
                    glide(from: 220, to: 90, over: 0.08) >>> { $0 * exp(-$1 * 35) })
            case .wall(let at, let speed):
                track.add(at: at, length: 0.22, gain: 0.22 * min(1, speed / 300)) { u in
                    triangle(u * (330 + 260 * sin(2 * .pi * 18 * u) * exp(-u * 12))) * exp(-u * 14)
                }
            default: break
            }
        }
        // The yoink: a click, a whoosh up and a rising pop, then the paw swipes at nothing.
        click(YarnCue.yoink)
        whoosh(YarnCue.yoink - 0.02, length: 0.2, gain: 0.3)
        pop(YarnCue.yoink, 1.3)
        swipe(YarnCue.whiff)
        chime(YarnCue.whiff + 0.05, 72, gain: 0.1)
        // The ball sways on the beat while the cursor holds it, then a falling whistle when it lets go.
        for at in [8.5, 9.0, 9.5, 10.0] { tick(at, gain: 0.08) }
        click(YarnCue.letGo)
        track.add(
            at: YarnCue.letGo, length: 0.37, gain: 0.1,
            glide(from: 1400, to: 500, over: 0.37) >>> { s, u in s * min(1, u * 40) * (1 - u / 0.37) })
        // The drumroll: hits closer together and louder towards the drop.
        var at = YarnCue.slowMotion
        while at < YarnCue.airSwat - 0.03 {
            let u = (at - YarnCue.slowMotion) / (YarnCue.airSwat - YarnCue.slowMotion)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
        // The air swat: a whoosh, the swipe, a burst, a thud and a sparkle.
        whoosh(YarnCue.airSwat - 0.1, length: 0.3, gain: 0.4)
        swipe(YarnCue.airSwat)
        pop(YarnCue.airSwat, 0.9)
        chime(YarnCue.airSwat + 0.04, 96)
        track.add(
            at: YarnCue.airSwat, length: 0.3, gain: 0.8,
            glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
        sparkle(YarnCue.airSwat + 0.08)
        sigh(YarnCue.bored + 0.1)
        sparkle(YarnCue.outro)
        // The cursor grabs the ball and flicks it home.
        click(YarnCue.grab)
        whoosh(YarnCue.flick - 0.05, length: 0.2, gain: 0.25)
    }
    return track
}

func writeWAV(_ track: Track, to url: URL) {
    var data = Data()
    func append32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    func append16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    let frames = UInt32(track.samples.count)
    data.append("RIFF".data(using: .ascii)!)
    append32(36 + frames * 4)
    data.append("WAVEfmt ".data(using: .ascii)!)
    append32(16)
    append16(1)
    append16(2)
    append32(UInt32(sampleRate))
    append32(UInt32(sampleRate) * 4)
    append16(4)
    append16(16)
    data.append("data".data(using: .ascii)!)
    append32(frames * 4)
    for sample in track.samples {
        // A soft clip, so stacked sounds round off instead of cracking.
        let value = UInt16(bitPattern: Int16(tanh(Double(sample)) * 32_000))
        append16(value)
        append16(value)
    }
    try! data.write(to: url)
}

// MARK: - Audacity project

/// Writes an Audacity 2 project (.aup), which Audacity 3 and 4 open and convert. Each track is a row of clips,
/// and each clip points at a mono WAV in the project's data folder. A sample used more than once is one file,
/// and every clip that uses it shares it, so the repeats are easy to see. Label tracks show each clip's sample.
final class AudacityProject {
    struct Clip {
        let at: Double
        let sample: String
    }

    private let file: URL
    private let data: URL
    private var names: [[Float]: String] = [:]
    private var lengths: [String: Int] = [:]
    private var counts: [String: Int] = [:]
    private var tracks: [(name: String, gain: Double, clips: [Clip])] = []

    init(_ file: URL) throws {
        self.file = file
        data = file.deletingLastPathComponent()
            .appendingPathComponent(file.deletingPathExtension().lastPathComponent + "_data")
        try? FileManager.default.removeItem(at: data)
        try FileManager.default.createDirectory(at: data, withIntermediateDirectories: true)
    }

    /// The name of the sample file for these samples, writing it the first time they appear.
    private func sample(_ samples: [Float], kind: String) -> String {
        if let name = names[samples] { return name }
        let number = (counts[kind] ?? 0) + 1
        counts[kind] = number
        let name = "\(kind)-\(number)"
        names[samples] = name
        lengths[name] = samples.count
        writeMonoWAV(samples, to: data.appendingPathComponent("\(name).wav"))
        return name
    }

    /// A track cut into clips at the given times, such as bar lines, with any silence at either end
    /// of a clip trimmed off.
    func addTrack(_ name: String, gain: Double, samples: [Float], cuts: [Double]) {
        let edges = Set(cuts.map { Int($0 * sampleRate) } + [0, samples.count]).sorted()
        let clips = zip(edges, edges.dropFirst()).compactMap { start, end -> Clip? in
            let piece = samples[start..<end]
            guard let first = piece.firstIndex(where: { $0 != 0 }), let last = piece.lastIndex(where: { $0 != 0 })
            else { return nil }
            return Clip(
                at: Double(first) / sampleRate, sample: sample(Array(piece[first...last]), kind: name.lowercased()))
        }
        tracks.append((name, gain, clips))
    }

    /// A track cut into clips wherever there is a gap of silence, one clip for each sound.
    func addTrack(_ name: String, gain: Double, samples: [Float], gap seconds: Double = 0.05) {
        let gap = Int(seconds * sampleRate)
        var clips: [Clip] = []
        var i = 0
        while i < samples.count {
            guard samples[i] != 0 else {
                i += 1
                continue
            }
            let start = i
            var end = i
            while i < samples.count && i - end <= gap {
                if samples[i] != 0 { end = i }
                i += 1
            }
            let slice = Array(samples[start...end])
            clips.append(Clip(at: Double(start) / sampleRate, sample: sample(slice, kind: name.lowercased())))
        }
        tracks.append((name, gain, clips))
    }

    func write() throws {
        var xml = """
            <?xml version="1.0" standalone="no" ?>
            <!DOCTYPE project PUBLIC "-//audacityproject-1.3.0//DTD//EN" \
            "http://audacity.sourceforge.net/xml/audacityproject-1.3.0.dtd" >
            <project xmlns="http://audacity.sourceforge.net/xml/" projname="\(data.lastPathComponent)" \
            version="1.3.0" audacityversion="2.4.2" sel0="0.0" sel1="0.0" vpos="0" h="0.0" zoom="86.0" rate="48000.0">

            """
        for track in tracks {
            xml += """
                \t<wavetrack name="\(track.name)" channel="2" linked="0" mute="0" solo="0" height="100" \
                minimized="0" isSelected="0" rate="48000" gain="\(String(format: "%.4f", track.gain))" pan="0.0">

                """
            for clip in track.clips {
                let length = lengths[clip.sample]!
                xml += """
                    \t\t<waveclip offset="\(String(format: "%.8f", clip.at))" name="\(clip.sample)">
                    \t\t\t<sequence maxsamples="262144" sampleformat="262159" numsamples="\(length)">
                    \t\t\t\t<waveblock start="0">
                    \t\t\t\t\t<pcmaliasblockfile summaryfile="\(clip.sample).auf" aliasfile="\(clip.sample).wav" \
                    aliasstart="0" aliaslen="\(length)" aliaschannel="0"/>
                    \t\t\t\t</waveblock>
                    \t\t\t</sequence>
                    \t\t\t<envelope numpoints="0"/>
                    \t\t</waveclip>

                    """
            }
            xml += "\t</wavetrack>\n"
        }
        // Audacity 4 names imported clips after temporary files and ignores their names, so each track
        // also gets a label track with the sample name over every clip.
        for track in tracks {
            xml += "\t<labeltrack name=\"\(track.name) samples\" numlabels=\"\(track.clips.count)\">\n"
            for clip in track.clips {
                let end = clip.at + Double(lengths[clip.sample]!) / sampleRate
                xml += """
                    \t\t<label t="\(String(format: "%.8f", clip.at))" t1="\(String(format: "%.8f", end))" \
                    title="\(clip.sample)"/>

                    """
            }
            xml += "\t</labeltrack>\n"
        }
        xml += "</project>\n"
        try xml.write(to: file, atomically: true, encoding: .utf8)
    }
}

/// A mono WAV of 32-bit float samples, which Audacity reads without any loss.
func writeMonoWAV(_ samples: [Float], to url: URL) {
    var data = Data()
    func append32(_ v: UInt32) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    func append16(_ v: UInt16) { withUnsafeBytes(of: v.littleEndian) { data.append(contentsOf: $0) } }
    let bytes = UInt32(samples.count * 4)
    data.append("RIFF".data(using: .ascii)!)
    append32(36 + bytes)
    data.append("WAVEfmt ".data(using: .ascii)!)
    append32(16)
    append16(3)
    append16(1)
    append32(UInt32(sampleRate))
    append32(UInt32(sampleRate) * 4)
    append16(4)
    append16(32)
    data.append("data".data(using: .ascii)!)
    append32(bytes)
    for sample in samples { append32(sample.bitPattern) }
    try! data.write(to: url)
}

// MARK: - Main

guard CommandLine.arguments.count == 3, let video = Video(rawValue: CommandLine.arguments[2]) else {
    let videos = Video.allCases.map(\.rawValue).joined(separator: "|")
    FileHandle.standardError.write("usage: sound <out-dir> <\(videos)>\n".data(using: .utf8)!)
    exit(2)
}
let out = URL(fileURLWithPath: CommandLine.arguments[1])
writeWAV(music(), to: out.appendingPathComponent("music.wav"))
let suffix = video == .cursor ? "" : "-\(video.rawValue)"
let videoEffects = effects(video)
writeWAV(videoEffects, to: out.appendingPathComponent("sfx\(suffix).wav"))
let stems = out.appendingPathComponent("stems")
try FileManager.default.createDirectory(at: stems, withIntermediateDirectories: true)
for part in Part.allCases {
    writeWAV(music([part]), to: stems.appendingPathComponent("\(part.rawValue).wav"))
}

// The Audacity project: the music cut into bars, and the other sounds cut where they stop. The music
// is at half the volume of the effects, as in the video's mix, and everything is turned down so the
// loudest moment stays under full scale when Audacity plays it.
let level = 0.6
let project = try AudacityProject(out.appendingPathComponent("audacity/kitty-music.aup"))
// A clip for each bar, and the nap cut off on its own, because the music changes there mid-bar.
let cuts = Array(stride(from: 0, to: duration, by: 2)) + [Cue.nap]
for part in [Part.drums, .bass, .chords, .melody] {
    project.addTrack(part.rawValue.capitalized, gain: 0.5 * level, samples: music([part]).samples, cuts: cuts)
}
project.addTrack("Transitions", gain: 0.5 * level, samples: music([.transitions]).samples)
project.addTrack("Effects", gain: level, samples: videoEffects.samples)
try project.write()
