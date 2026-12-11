// Recorded orchestral instruments for the videos' music. The instruments are recordings from the VSCO 2 Community
// Edition sample library (CC0), read from ~/oss/VSCO-2-CE or the folder in VSCO_SAMPLES. Each note plays the
// nearest recorded note, sped up or slowed down to pitch, and a reverb puts a part in a hall.

import Foundation

// MARK: - Reading samples

let samplesRoot = URL(
    fileURLWithPath: ProcessInfo.processInfo.environment["VSCO_SAMPLES"] ?? NSHomeDirectory() + "/oss/VSCO-2-CE")

/// One recorded note, mixed down to mono, at the rate it was recorded.
struct Sample {
    let samples: [Float]
    let rate: Double
    /// Its MIDI note, or 0 for unpitched sounds such as a cymbal.
    let note: Int

    /// The sample at a fractional position, by 4-point cubic interpolation, or 0 past either end.
    func at(_ position: Double) -> Double {
        let i = Int(position)
        guard i >= 1 && i + 2 < samples.count else { return 0 }
        let f = position - Double(i)
        let (a, b, c, d) = (Double(samples[i - 1]), Double(samples[i]), Double(samples[i + 1]), Double(samples[i + 2]))
        return b + 0.5 * f * (c - a + f * (2 * a - 5 * b + 4 * c - d + f * (3 * (b - c) + d - a)))
    }
}

/// Reads a PCM or float WAV of any channel count, mixed down to mono.
func readWAV(_ url: URL) -> (samples: [Float], rate: Double) {
    guard let data = try? Data(contentsOf: url) else { fatalError("Cannot read the sample \(url.path)") }
    func u16(_ at: Int) -> Int { Int(data[at]) | Int(data[at + 1]) << 8 }
    func u32(_ at: Int) -> Int { u16(at) | u16(at + 2) << 16 }
    var format = 1
    var channels = 1
    var rate = 44_100.0
    var bits = 16
    var offset = 12
    while offset + 8 <= data.count {
        let id = String(decoding: data[offset..<offset + 4], as: UTF8.self)
        let size = u32(offset + 4)
        let body = offset + 8
        if id == "fmt " {
            format = u16(body)
            channels = u16(body + 2)
            rate = Double(u32(body + 4))
            bits = u16(body + 14)
            // WAVE_FORMAT_EXTENSIBLE keeps the real format in its sub-format.
            if format == 0xFFFE { format = u16(body + 24) }
        } else if id == "data" {
            let width = bits / 8
            let frames = min(size, data.count - body) / (width * channels)
            var out = [Float](repeating: 0, count: frames)
            data.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
                for frame in 0..<frames {
                    var sum = 0.0
                    for channel in 0..<channels {
                        let p = body + (frame * channels + channel) * width
                        switch (format, bits) {
                        case (3, 32): sum += Double(raw.loadUnaligned(fromByteOffset: p, as: Float.self))
                        case (1, 16): sum += Double(raw.loadUnaligned(fromByteOffset: p, as: Int16.self)) / 32_768
                        case (1, 24):
                            let v = Int32(raw[p]) | Int32(raw[p + 1]) << 8 | Int32(Int8(bitPattern: raw[p + 2])) << 16
                            sum += Double(v) / 8_388_608
                        case (1, 32):
                            sum += Double(raw.loadUnaligned(fromByteOffset: p, as: Int32.self)) / 2_147_483_648
                        default: fatalError("Unsupported WAV format \(format), \(bits) bits: \(url.path)")
                        }
                    }
                    out[frame] = Float(sum / Double(channels))
                }
            }
            return (out, rate)
        }
        offset = body + size + size % 2
    }
    fatalError("No audio in the sample \(url.path)")
}

/// The MIDI note in a sample's file name, such as "C#4", moved by `octaves` for libraries that number octaves
/// differently.
func noteInName(_ name: String, octaves: Int) -> Int? {
    let steps: [Character: Int] = ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11]
    for part in name.split(separator: "_") {
        guard let letter = part.first, let step = steps[letter] else { continue }
        let sharp = part.dropFirst().first == "#"
        guard let octave = Int(part.dropFirst(sharp ? 2 : 1)) else { continue }
        return 12 * (octave + 1 + octaves) + step + (sharp ? 1 : 0)
    }
    return nil
}

/// A playable instrument: recorded notes, each played at the pitch asked for.
final class Instrument {
    let notes: [Sample]

    /// The files in `folder` whose names contain `layer`. Their note names are `octaves` off from MIDI's numbering.
    convenience init(_ folder: String, layer: String, octaves: Int = 0) {
        self.init(folder, layer: layer) { noteInName($0, octaves: octaves) }
    }

    /// The files in `folder` whose names contain `layer`, with `note` reading each file's MIDI note from its name.
    convenience init(_ folder: String, layer: String, note: (String) -> Int?) {
        self.init(
            notesIn: samplesRoot.appendingPathComponent(folder), where: { $0.contains(layer) }, note: note,
            missing: "Clone github.com/sgossner/VSCO-2-CE there, or set VSCO_SAMPLES.")
    }

    /// The WAV files in the folder at `url` that `include` accepts, each at the MIDI note `note` reads from its name.
    /// `missing` says how to get the samples when the folder is not there.
    init(notesIn url: URL, where include: (String) -> Bool, note: (String) -> Int?, missing: String) {
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: url.path) else {
            fatalError("No samples at \(url.path). \(missing)")
        }
        notes = files.filter { $0.hasSuffix(".wav") && include($0) }.compactMap { file in
            guard let midi = note(file) else { return nil }
            let (samples, rate) = readWAV(url.appendingPathComponent(file))
            return Sample(samples: samples, rate: rate, note: midi)
        }.sorted { $0.note < $1.note }
        guard !notes.isEmpty else { fatalError("No matching samples in \(url.path)") }
    }

    /// One unpitched recording.
    convenience init(file: String) {
        self.init(url: samplesRoot.appendingPathComponent(file))
    }

    /// One unpitched recording, from anywhere.
    init(url: URL) {
        let (samples, rate) = readWAV(url)
        notes = [Sample(samples: samples, rate: rate, note: 0)]
    }

    /// Plays `note` from `at` for `length` seconds, then fades it over `release`. `attack` fades it in, and `from`
    /// skips into the recording, such as past a bow's start.
    func play(
        _ note: Int, at: Double, length: Double, gain: Double, release: Double = 0.3, attack: Double = 0.004,
        from: Double = 0, swell: ((Double) -> Double)? = nil, into track: Track
    ) {
        let sample = notes.min { abs($0.note - note) < abs($1.note - note) }!
        let speed = (sample.note == 0 ? 1 : pow(2, Double(note - sample.note) / 12)) * sample.rate
        track.add(at: at, length: length + release, gain: gain) { u in
            let fadeIn = min(1, u / attack)
            let fadeOut = u < length ? 1 : max(0, 1 - (u - length) / release)
            return sample.at((u + from) * speed) * fadeIn * fadeOut * (swell?(u) ?? 1)
        }
    }

    /// Plays the recording backwards, ending at `end`, so it swells into that moment.
    func playReversed(endingAt end: Double, length: Double, gain: Double, into track: Track) {
        let sample = notes[0]
        let total = Double(sample.samples.count) / sample.rate
        track.add(at: end - length, length: length, gain: gain) { u in
            sample.at((total - (length - u)) * sample.rate) * min(1, u / 0.3)
        }
    }
}

// MARK: - Reverb

/// A hall reverb: 8 comb filters in parallel, then 4 all-pass filters, as Freeverb does. The result is `length`
/// seconds long. Anything past the end, the reverb's tail and notes still ringing, wraps round to the start, so a
/// looping video's first beat has the last beat's echo in it.
func reverb(_ dry: Track, wet: Double, length: Double, room: Double = 0.86, damping: Double = 0.35) -> Track {
    let n = dry.samples.count
    let total = n + Int(3 * sampleRate)
    let scale = sampleRate / 44_100
    let combs = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617].map { Int(Double($0) * scale) }
    let allPasses = [556, 441, 341, 225].map { Int(Double($0) * scale) }
    var out = [Double](repeating: 0, count: total)
    for delay in combs {
        var buffer = [Double](repeating: 0, count: delay)
        var index = 0
        var store = 0.0
        for i in 0..<total {
            let input = i < n ? Double(dry.samples[i]) * 0.015 : 0
            let y = buffer[index]
            store = y * (1 - damping) + store * damping
            buffer[index] = input + store * room
            index = (index + 1) % delay
            out[i] += y
        }
    }
    for delay in allPasses {
        var buffer = [Double](repeating: 0, count: delay)
        var index = 0
        for i in 0..<total {
            let b = buffer[index]
            buffer[index] = out[i] + b * 0.5
            out[i] = b - out[i]
            index = (index + 1) % delay
        }
    }
    let result = Track(seconds: length)
    let count = result.samples.count
    for i in 0..<total {
        result.samples[i % count] += (i < n ? dry.samples[i] : 0) + Float(out[i] * wet)
    }
    return result
}

// MARK: - The orchestra

/// The instruments, loaded once. Strings, flute and horn name their notes an octave low.
enum Orchestra {
    static let violins = Instrument("Strings/Violin Section/susVib", layer: "_v1", octaves: 1)
    static let violinsLoud = Instrument("Strings/Violin Section/susVib", layer: "_v2", octaves: 1)
    static let violinPizz = Instrument("Strings/Violin Section/Pizz", layer: "_v1_rr1", octaves: 1)
    static let violinTrem = Instrument("Strings/Violin Section/Trem", layer: "_v1", octaves: 1)
    static let violaPizz = Instrument("Strings/Viola Section/pizz", layer: "_v1_rr1", octaves: 1)
    static let cellos = Instrument("Strings/Cello Section/susvib", layer: "_v1_1", octaves: 1)
    static let cellosLoud = Instrument("Strings/Cello Section/susvib", layer: "_v3_1", octaves: 1)
    static let celloPizz = Instrument("Strings/Cello Section/pizzT", layer: "_v1_RR1", octaves: 1)
    static let celloTrem = Instrument("Strings/Cello Section/trem", layer: "_v1_1", octaves: 1)
    static let celloSpic = Instrument("Strings/Cello Section/spic", layer: "_v2_RR1", octaves: 1)
    static let trombones = Instrument("Brass/Tenor Trombone/sus", layer: "_v3_1", octaves: 1)
    static let flute = Instrument("Woodwinds/Flute/susvib", layer: "_v1_1", octaves: 1)
    static let horn = Instrument("Brass/F Horn/sus", layer: "_v2_1", octaves: 1)
    static let piano = Instrument("Keys/Upright Nr1", layer: "_mf_RR1")
    /// The timpani are 5 drums. Each hit is the drum nearest the note, retuned.
    static let timpani = Instrument(file: "Percussion/Timpani/Timpani4_Hit_v3_rr1_Sum.wav")
    static let timpaniLoud = Instrument(file: "Percussion/Timpani/Timpani2_Hit_v4_rr1_Sum.wav")
    static let roll = Instrument(file: "Percussion/Timpani/Rolls/Timpani4_Roll_v3_rr1_Sum.wav")
    static let crash = Instrument(file: "Percussion/cymbal-crash1_ff_rr1.wav")
    static let crashSoft = Instrument(file: "Percussion/cymbal-crash1_mp_rr1.wav")
    static let bassDrum = Instrument(file: "Percussion/BDrumNewhit_v2_rr1_Sum.wav")
    static let bassDrumLoud = Instrument(file: "Percussion/BDrumNewhit_v6_rr1_Sum.wav")
}
