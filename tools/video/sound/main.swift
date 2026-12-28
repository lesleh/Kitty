// Makes the music and sound effects for the TikTok videos, as 48 kHz stereo WAV files.
// Each video's own sound effects are in its file, such as tools/video/2026-12-01-cursor.swift. Run it through
// the video's script, such as 2026-12-01-cursor.sh, which builds it, then mixes and sets the loudness.
//
//   sound <out-dir> <video>   writes music.wav, the video's sound effects (sfx.wav for the cursor video,
//                             sfx-<video>.wav for the others), and stems/<instrument>.wav for each instrument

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

/// PolyBLEP correction for a jump in a wave at phase 0, `dt` being the phase step per sample.
func polyBLEP(_ t: Double, _ dt: Double) -> Double {
    if t < dt {
        let x = t / dt
        return x + x - x * x - 1
    }
    if t > 1 - dt {
        let x = (t - 1) / dt
        return x * x + x + x + 1
    }
    return 0
}

/// A band-limited pulse wave: a square with its jumps smoothed, so high notes do not alias into fizz.
func pulse(_ phase: Double, freq: Double, duty: Double = 0.5) -> Double {
    let dt = min(0.5, freq / sampleRate)
    let t = phase - phase.rounded(.down)
    var value = t < duty ? 1.0 : -1.0
    value += polyBLEP(t, dt)
    let shifted = t - duty
    value -= polyBLEP(shifted - shifted.rounded(.down), dt)
    return value
}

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
/// out for the breakdown and come back on the drop. `version` picks the parts' sounds: see `ThemeVersion`.
func music(_ parts: Set<Part> = Set(Part.allCases), version: ThemeVersion = .current) -> Track {
    let track = version == .original ? originalParts(parts) : Track(seconds: duration)
    if version == .current {
        if parts.contains(.drums) { track.add(Theme.drums()) }
        if parts.contains(.bass) { track.add(Theme.bass()) }
        if parts.contains(.chords) { track.add(Theme.chords()) }
        if parts.contains(.melody) { track.add(Theme.melody()) }
    }
    return addTransitions(to: track, parts)
}

/// The parts as they were before 19 December 2026, in the soft sounds: four on the floor, a bass bouncing between
/// root and octave, an up-down arpeggio and a filtered pulse tune.
func originalParts(_ parts: Set<Part>) -> Track {
    let track = Track(seconds: duration)
    let beat = Score.beat
    let breakdown = Music.breakdown..<Music.drop
    let (chords, roots, melody, form) = (Score.chords, Score.roots, Score.melody, Score.form)
    for b in 0..<Int(duration / beat) where parts.contains(.drums) {
        let t = Double(b) * beat
        guard !breakdown.contains(t) else { continue }
        track.add(at: t, length: 0.2, gain: 0.55, glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) })
        if b % 2 == 1 {
            var noise = Noise(state: Seed.clap)
            var hp = 0.0
            var lp = LowPass()
            track.add(at: t, length: 0.18, gain: 0.2) { u in
                let n = noise.next()
                defer { hp = n }
                return lp(n - hp, cutoff: 4500) * 1.6 * exp(-u * 22)
            }
        }
        var noise = Noise(state: Seed.hat)
        var hiss = 0.0
        var lp = LowPass()
        track.add(at: t + beat / 2, length: 0.05, gain: 0.04) { u in
            let n = noise.next()
            defer { hiss = n }
            return lp(n - hiss, cutoff: 9000) * exp(-u * 90)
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
                var lp = LowPass()
                track.add(at: t, length: 0.24, gain: 0.15) { u in
                    let ff = f * (1 + 0.004 * sin(u * 35))
                    return lp(pulse(u * ff, freq: ff), cutoff: 3000) * min(1, u * 200) * exp(-u * 5)
                }
            }
            for half in 0..<2 where parts.contains(.chords) {
                let s = step * 2 + half
                let tones = chord + chord.map { $0 + 12 }
                let f = midi(tones[Score.arpeggio[s % 8]] + 12)
                var lp = LowPass()
                track.add(at: t + Double(half) * 0.125, length: 0.12, gain: quiet ? 0.08 : 0.05) { u in
                    (quiet ? triangle(u * f) : lp(pulse(u * f, freq: f, duty: 0.25), cutoff: 2500)) * exp(-u * 18)
                }
            }
        }
    }

    return track
}

/// The build into the wake and the crashes, when `parts` has the transitions.
func addTransitions(to track: Track, _ parts: Set<Part>) -> Track {
    guard parts.contains(.transitions) else { return track }
    // The build into the wake: a rising noise sweep and a snare roll, then a crash on the drop.
    var filter = LowPass()
    var riser = Noise(state: Seed.riser)
    track.add(at: Music.breakdown, length: 1.0, gain: 0.28) { u in filter(riser.next(), cutoff: 300 + 6000 * u * u) * u
    }
    for i in 0..<8 {
        var noise = Noise(state: Seed.roll)
        var hp = 0.0
        let roll = (0.08 + 0.03 * Double(i)) * 0.7
        track.add(at: 13.5 + Double(i) * 0.0625, length: 0.06, gain: roll) { u in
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
        var lp = LowPass()
        track.add(at: crash, length: 1.4, gain: 0.1) { u in
            let n = noise.next()
            defer { hp = n }
            return lp(n - hp, cutoff: 7000) * 1.3 * exp(-u * 3)
        }
    }
    return track
}

infix operator >>> : AdditionPrecedence

/// Shapes a sound: `sound >>> { sample, seconds in ... }`.
func >>> (sound: @escaping (Double) -> Double, shape: @escaping (Double, Double) -> Double) -> (Double) -> Double {
    { u in shape(sound(u), u) }
}

/// The sounds the videos' effects are made of, added to one track in time with a video's pictures. Each
/// video's file adds its own effects to it, such as `cursor()` in 2026-12-01-cursor.swift.
final class Effects {
    let track: Track
    init(seconds: Double) { track = Track(seconds: seconds) }
    // Each kind of sound gets the same noise every time, so repeats of it match.
    let seed: UInt64 = 0x9e37_79b9_7f4a_7c15

    func swipe(_ at: Double, gain: Double = 1) {
        var noise = Noise(state: seed)
        var filter = LowPass()
        track.add(at: at - 0.03, length: 0.16, gain: 0.7 * gain) { u in
            filter(noise.next(), cutoff: 4500 * exp(-u * 18) + 500) * min(1, u * 120) * exp(-u * 20)
        }
        track.add(
            at: at, length: 0.12, gain: 0.35 * gain, glide(from: 1400, to: 250, over: 0.1) >>> { $0 * exp(-$1 * 25) })
    }
    func click(_ at: Double) {
        track.add(at: at, length: 0.03, gain: 0.3) { u in sin(2 * .pi * 2000 * u) * exp(-u * 220) }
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
        var lp = LowPass()
        track.add(at: at, length: 0.1, gain: gain) { u in lp(pulse(u * f, freq: f), cutoff: 3500) * exp(-u * 30) }
    }

    /// What a Mac might play when a dialog pops up: a struck wooden bar with a low thump. It is not one of Apple's.
    func alertBonk(_ at: Double, _ note: Int, gain: Double) {
        let f = midi(note)
        func ring(_ ratio: Double, _ level: Double, _ decay: Double, _ u: Double) -> Double {
            level * sin(2 * .pi * f * ratio * u) * exp(-u * decay)
        }
        track.add(at: at, length: 0.34, gain: gain) { u in
            min(1, u * 1000) * (ring(1, 0.8, 13, u) + ring(2.76, 0.4, 34, u) + ring(5.4, 0.2, 70, u))
        }
        track.add(at: at, length: 0.16, gain: gain * 0.35) { u in sin(2 * .pi * (95 * u - 90 * u * u)) * exp(-u * 26) }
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
    /// Wood or rope straining: a run of small knocks, closer together then further apart.
    func strain(_ at: Double, length: Double, gain: Double) {
        var knocks: [Double] = []
        var next = 0.0
        while next < length {
            knocks.append(next)
            next += 0.025 + 0.02 * sin(.pi * next / length)
        }
        track.add(at: at, length: length + 0.05, gain: gain) { u in
            var sum = 0.0
            for knock in knocks where u >= knock && u - knock < 0.03 {
                let s = u - knock
                sum += sin(2 * .pi * 230 * s) * exp(-s * 90) + 0.5 * sin(2 * .pi * 410 * s) * exp(-s * 140)
            }
            return sum * sin(.pi * min(1, u / length))
        }
    }
    func sparkle(_ at: Double) {
        for (i, note) in [84, 89, 93, 96].enumerated() { blip(at + Double(i) * 0.06, note, gain: 0.1) }
    }
    /// A drumroll into a hit: ticks that get closer together and louder until just before `to`.
    func drumroll(from: Double = Music.breakdown, to: Double = Music.drop) {
        var at = from
        while at < to - 0.03 {
            let u = (at - from) / (to - from)
            tick(at, gain: 0.12 + 0.3 * u)
            at += 0.12 - 0.08 * u
        }
    }
    /// The picture rewinding: a fast warble that falls away. Best under about 0.6 seconds, where its pitch runs out.
    func rewindWarble(_ at: Double, length: Double = 0.5) {
        var phase = 0.0
        track.add(at: at, length: length, gain: 0.12) { u in
            phase += (1600 - 2400 * u + 200 * sin(2 * .pi * 18 * u)) / sampleRate
            return square(phase) * min(1, u * 30)
        }
    }
}

/// Sound effects in time with a video's pictures.
func effects(_ video: any Video) -> Track {
    let effects = Effects(seconds: video.length)
    video.addEffects(to: effects)
    return effects.track
}

/// Most videos play the theme once.
extension Video {
    func musicParts(_ parts: Set<Part>) -> Track { music(parts) }
    func soundtrack() -> Track { musicParts(Set(Part.allCases)) }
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

// MARK: - Main

#if MIXER
// Built by theme-mixer.sh: writes every variation in mixer/variations.swift instead.
writeMixerParts(to: URL(fileURLWithPath: CommandLine.arguments[1]))
#else
/// Every video, music made on its own before it goes into a video, and the keyboard tool's soundtrack.
let pieces: [any Video] = videos + [ChristmasMusic(), KeyboardScore(), SilentMusic(), SilentFilmMusic()]
guard CommandLine.arguments.count == 3, let video = pieces.first(where: { $0.name == CommandLine.arguments[2] })
else {
    let names = pieces.map(\.name).joined(separator: "|")
    FileHandle.standardError.write("usage: sound <out-dir> <\(names)>\n".data(using: .utf8)!)
    exit(2)
}
let out = URL(fileURLWithPath: CommandLine.arguments[1])
let soundtrack = video.soundtrack()
writeWAV(soundtrack, to: out.appendingPathComponent("music.wav"))
let suffix = video.name == "cursor" ? "" : "-\(video.name)"
let videoEffects = effects(video)
writeWAV(videoEffects, to: out.appendingPathComponent("sfx\(suffix).wav"))
let stems = out.appendingPathComponent("stems")
try FileManager.default.createDirectory(at: stems, withIntermediateDirectories: true)
for part in Part.allCases {
    writeWAV(video.musicParts([part]), to: stems.appendingPathComponent("\(part.rawValue).wav"))
}
#endif
