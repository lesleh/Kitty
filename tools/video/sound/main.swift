// Makes the music and sound effects for the TikTok video, as 48 kHz stereo WAV files.
// Run it through tools/video/make-sound.sh, which builds it with shared.swift, then mixes and sets the loudness.
//
//   sound <out-dir>   writes music.wav, sfx.wav, and stems/<instrument>.wav for each instrument

import Foundation

let sampleRate = 48_000.0

/// A mono track of samples, mixed by adding sounds into it.
final class Track {
    var samples: [Float]

    init(seconds: Double) {
        samples = Array(repeating: 0, count: Int(seconds * sampleRate))
    }

    /// Adds a sound starting at `at`. The closure gets seconds since the sound started.
    func add(at: Double, length: Double, gain: Double = 1, _ sound: (Double) -> Double) {
        let start = Int(at * sampleRate)
        for i in 0..<Int(length * sampleRate) where start + i >= 0 && start + i < samples.count {
            samples[start + i] += Float(sound(Double(i) / sampleRate) * gain)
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

/// Original chiptune at 120 beats a minute: F, C, Dm, Bb, one bar each. The 10 bars end on C,
/// so the loop resolves back into F. Drums drop out for the nap and come back on the wake.
/// The instruments in the music, for writing each one to its own file.
enum Part: String, CaseIterable {
    case drums, bass, chords, melody
}

func music(_ parts: Set<Part> = Set(Part.allCases)) -> Track {
    let track = Track(seconds: duration)
    let beat = 0.5
    let breakdown = Cue.nap..<Cue.wake
    let chords = [[65, 69, 72], [60, 64, 67], [62, 65, 69], [58, 62, 65]]
    let roots = [53, 48, 50, 46]
    let melody: [[Int?]] = [
        [72, nil, 69, nil, 72, 74, 72, nil], [67, nil, 64, nil, 67, 69, 67, nil],
        [69, nil, 65, nil, 69, 72, 74, nil], [72, nil, 70, nil, 69, nil, 65, nil],
    ]
    var noise = Noise()

    for b in 0..<Int(duration / beat) where parts.contains(.drums) {
        let t = Double(b) * beat
        guard !breakdown.contains(t) else { continue }
        track.add(at: t, length: 0.2, gain: 0.8, glide(from: 160, to: 45, over: 0.08) >>> { $0 * exp(-$1 * 16) })
        if b % 2 == 1 {
            var hp = 0.0
            track.add(at: t, length: 0.18, gain: 0.3) { u in
                let n = noise.next()
                defer { hp = n }
                return (n - hp) * exp(-u * 22)
            }
        }
        var hiss = 0.0
        track.add(at: t + beat / 2, length: 0.05, gain: 0.1) { u in
            let n = noise.next()
            defer { hiss = n }
            return (n - hiss) * exp(-u * 90)
        }
    }

    for bar in 0..<Int(duration / 2) {
        let chord = chords[bar % 4]
        for step in 0..<8 {
            let t = Double(bar) * 2 + Double(step) * 0.25
            let quiet = breakdown.contains(t)
            if !quiet && parts.contains(.bass) {
                let bassNote = midi(roots[bar % 4] + (step % 2) * 12)
                track.add(at: t, length: 0.24, gain: 0.24) { u in triangle(u * bassNote) * exp(-u * 6) }
            }
            if !quiet && parts.contains(.melody), let note = melody[bar % 4][step] {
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

    guard parts.contains(.drums) else { return track }
    // The build into the wake: a rising noise sweep and a snare roll, then a crash on the drop.
    var filter = LowPass()
    track.add(at: Cue.nap, length: 1.0, gain: 0.28) { u in filter(noise.next(), cutoff: 300 + 6000 * u * u) * u }
    for i in 0..<8 {
        var hp = 0.0
        track.add(at: 13.5 + Double(i) * 0.0625, length: 0.06, gain: 0.08 + 0.03 * Double(i)) { u in
            let n = noise.next()
            defer { hp = n }
            return (n - hp) * exp(-u * 40)
        }
    }
    for crash in [0, Cue.wake] {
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

/// Sound effects in time with the pictures.
func effects() -> Track {
    let track = Track(seconds: duration)
    var noise = Noise(state: 0x9e37_79b9_7f4a_7c15)

    func swipe(_ at: Double) {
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
        var filter = LowPass()
        track.add(at: at, length: 0.03, gain: gain) { u in filter(noise.next(), cutoff: 2500) * exp(-u * 150) }
    }
    func whoosh(_ at: Double, length: Double, gain: Double) {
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

    for hit in Cue.swats { swipe(hit) }
    for pat in Cue.pats { click(pat) }
    // The hearts, each pop a little higher.
    for (pat, pitch) in zip(Cue.pats, [1, 1.12, 1.26]) { pop(pat, pitch) }

    // The purr: a rumble pulsing about 24 times a second.
    var purrFilter = LowPass()
    track.add(at: Cue.pats[3], length: 1.0, gain: 2.0) { u in
        let pulse = pow(0.5 + 0.5 * sin(2 * .pi * 24 * u), 2)
        return purrFilter(noise.next(), cutoff: 650) * pulse * min(1, u * 10) * min(1, (1 - u) * 6)
    }

    for i in 0..<6 { tick(Cue.wiggle + Double(i) * 0.12, gain: 0.12) }
    whoosh(Cue.leap, length: 0.9, gain: 0.45)
    track.add(at: Cue.landing, length: 0.3, gain: 0.9, glide(from: 130, to: 40, over: 0.25) >>> { $0 * exp(-$1 * 12) })
    tick(Cue.landing, gain: 0.4)

    whoosh(Cue.zoomies, length: 0.45, gain: 0.45)
    for i in 0..<Int(2.0 / 0.14) { tick(Cue.zoomies + Double(i) * 0.14, gain: 0.16) }
    // Licks while grooming.
    for at in [11.18, 11.54, 11.9] { tick(at, gain: 0.08) }

    whoosh(Cue.wake, length: 0.25, gain: 0.35)
    // A sleepy downward sigh for the yawn.
    track.add(
        at: 14.1, length: 0.7, gain: 0.12, glide(from: 520, to: 260, over: 0.7) >>> { s, u in s * sin(.pi * u / 0.7) })

    let scale = [77, 79, 81, 84, 86, 89, 91, 93]
    for (i, note) in scale.enumerated() { blip(Cue.coats + Double(i) * 0.25, note) }
    for (i, note) in [84, 89, 93, 96].enumerated() { blip(Cue.outro + Double(i) * 0.06, note, gain: 0.1) }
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

// MARK: - Main

guard CommandLine.arguments.count == 2 else {
    FileHandle.standardError.write("usage: sound <out-dir>\n".data(using: .utf8)!)
    exit(2)
}
let out = URL(fileURLWithPath: CommandLine.arguments[1])
writeWAV(music(), to: out.appendingPathComponent("music.wav"))
writeWAV(effects(), to: out.appendingPathComponent("sfx.wav"))
let stems = out.appendingPathComponent("stems")
try FileManager.default.createDirectory(at: stems, withIntermediateDirectories: true)
for part in Part.allCases {
    writeWAV(music([part]), to: stems.appendingPathComponent("\(part.rawValue).wav"))
}
