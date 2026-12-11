// Timing and maths shared by the picture and the sound of the TikTok videos.

import Foundation

/// A video the scripts make. Each video's file has one, and `videos` lists them all. The picture and the sound
/// are built apart, so each has its own half of the requirements.
protocol Video {
    /// The name its script passes, which also ends its files' names.
    var name: String { get }
    /// The video's length in seconds. Every video shares the music, so most run as long as the theme.
    var length: Double { get }
    #if PICTURE
    /// Everything drawn at `t` seconds in.
    func scene(_ t: Double) -> Shot
    /// Each caption and when it comes up. The first is there from frame 0.
    var captions: [(Double, String)] { get }
    /// The captions in the pixel look, for a video that uses it rather than the white boxes.
    var pixelCaptions: PixelCaptions? { get }
    #endif
    #if SOUND
    /// Adds the video's sound effects.
    func addEffects(to effects: Effects)
    /// The video's music, in the given parts.
    func musicParts(_ parts: Set<Part>) -> Track
    /// The video's music, all of it.
    func soundtrack() -> Track
    /// Where to cut the music into clips in the Audacity project.
    var barLines: [Double] { get }
    #endif
}

extension Video {
    var length: Double { duration }
}

/// Every video, in the order they were made.
let videos: [any Video] = [
    CursorVideo(), CoatsVideo(), SphynxVideo(), YarnVideo(), InstallVideo(), MusicVideo(), MouseVideo(),
    PanicVideo(), GlowupVideo(), DangleVideo(), MorphVideo(), GroundedVideo(), BlowupVideo(), VfxVideo(),
    MadeVideo(),
    WavesVideo(),
    LonelyVideo(),
    BandVideo(),
    ChristmasVideo(),
]

/// The theme's length in seconds, and every video's but the music video's and the vfx video's.
let duration = 20.0

/// The shape of the music, which every video is cut to.
enum Music {
    /// The drums drop out and the music builds.
    static let breakdown = 13.0
    /// The drums come back with a crash.
    static let drop = 14.0
}

/// The theme's notes, as MIDI note numbers, in bars of 2 seconds. The sound plays them and the music
/// video draws them.
enum Score {
    static let beat = 0.5
    /// F, C, Dm and Bb, then the turnaround: Gm and C7.
    static let chords = [[65, 69, 72], [60, 64, 67], [62, 65, 69], [58, 62, 65], [62, 67, 70], [60, 64, 70]]
    static let chordNames = ["F", "C", "Dm", "Bb", "Gm", "C7"]
    static let roots = [53, 48, 50, 46, 43, 48]
    /// The tune for each chord: a note or a rest on each of a bar's 8 half-beats.
    static let melody: [[Int?]] = [
        [72, nil, 69, nil, 72, 74, 72, nil], [67, nil, 64, nil, 67, 69, 67, nil],
        [69, nil, 65, nil, 69, 72, 74, nil], [72, nil, 70, nil, 69, nil, 65, nil],
        [70, nil, 67, nil, 70, 72, 70, nil], [67, nil, 64, nil, 67, 69, 70, 71],
    ]
    /// Which chord each bar plays.
    static let form = [0, 1, 2, 3, 0, 1, 2, 3, 4, 5]
    /// The arpeggio's path through a chord's 3 notes and the same 3 an octave up, a note every quarter-beat.
    static let arpeggio = [0, 1, 2, 3, 4, 5, 4, 3]

    /// Each tune note of a bar, with how long it lasts: until the next note, across the bar line too.
    static func tune(bar: Int) -> [(at: Double, note: Int, length: Double)] {
        let notes = melody[form[bar]]
        let steps = notes + melody[form[(bar + 1) % form.count]]
        return (0..<8).compactMap { step in
            guard let note = notes[step] else { return nil }
            let next = (step + 1..<16).first { steps[$0] != nil } ?? 16
            return (Double(bar) * 2 + Double(step) * beat / 2, note, Double(next - step) * beat / 2)
        }
    }
}

/// The theme's Christmas special: `Score`'s tune and form with richer chords. Each bar has 2 halves, so a bar can
/// change chord on beat 3. The changes, by bar in `form` order:
///
/// - bars 2 and 6: C, then A7 on beat 3, which pulls harder into Dm
/// - bar 8: Bb, then Bbm6 on beat 3, with the tune's A on step 4 flattened to Ab
/// - bar 9: Gm7 for Gm
/// - every F: F6, in the chords only, as the tune already has the D
enum ChristmasScore {
    struct Chord {
        let name: String
        let notes: [Int]
        let root: Int
    }

    /// The chord in each half of each bar.
    static let chords: [[Chord]] = Score.form.indices.map { bar in
        let i = Score.form[bar]
        let chord = Chord(name: Score.chordNames[i], notes: Score.chords[i], root: Score.roots[i])
        switch (bar, chord.name) {
        case (_, "F"): return Array(repeating: Chord(name: "F6", notes: [65, 69, 72, 74], root: 53), count: 2)
        case (1, _), (5, _): return [chord, Chord(name: "A7", notes: [57, 61, 64, 67], root: 45)]
        case (7, _): return [chord, Chord(name: "Bbm6", notes: [58, 61, 65, 67], root: 46)]
        case (8, _): return Array(repeating: Chord(name: "Gm7", notes: [55, 62, 65, 70], root: 43), count: 2)
        default: return [chord, chord]
        }
    }

    /// When the theme starts at tempo, after the free intro.
    static let start = 5.5
    /// How many seconds bar 10 slows by, so it lasts 3 seconds.
    static let slowing = 1.0
    /// The final chord, which a looping video plays on its first frame.
    static let end = seconds(40)
    /// The free intro, then each bar's start.
    static let barLines = [0] + (0..<10).map { seconds(Double($0 * 4)) }

    /// The glockenspiel's free intro: bars 1 and 2 of the tune, slow, each note at its own time in seconds.
    static let intro: [(at: Double, note: Int)] = [
        (0.15, 72), (0.75, 69), (1.3, 72), (1.62, 74), (1.95, 72),
        (2.7, 67), (3.25, 64), (3.8, 67), (4.12, 69), (4.5, 67),
    ]

    /// Seconds at `beat` beats into the theme. Bar 10 slows smoothly from full speed towards the final chord.
    static func seconds(_ beat: Double) -> Double {
        start + beat * Score.beat + slowing * pow(max(0, beat - 36) / 4, 3)
    }

    /// The time of half-beat `step` of `bar`. The swing pushes each off-beat to 2 thirds of the beat. Steps past 7
    /// run into the next bar.
    static func at(bar: Int, step: Int) -> Double {
        seconds(Double(bar * 4 + step / 2) + (step % 2 == 1 ? 2.0 / 3 : 0))
    }

    /// The tune of each bar, on its 8 half-beats.
    static func melody(bar: Int) -> [Int?] {
        bar == 7 ? [72, nil, 70, nil, 68, nil, 65, nil] : Score.melody[Score.form[bar]]
    }

    /// Each tune note of a bar, on its half-beat step, with how many steps it lasts: until the next note, across the
    /// bar line too.
    static func tune(bar: Int) -> [(step: Int, note: Int, steps: Int)] {
        let notes = melody(bar: bar)
        let steps = notes + melody(bar: (bar + 1) % Score.form.count)
        return (0..<8).compactMap { step in
            guard let note = notes[step] else { return nil }
            let next = (step + 1..<16).first { steps[$0] != nil } ?? 16
            return (step, note, next - step)
        }
    }
}

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
