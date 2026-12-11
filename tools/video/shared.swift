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
    PhaseVideo(),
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

    /// Every drum and cymbal hit, in the order the drummer plays them, so the sound and the picture share them.
    static let drums: [RockHit] = {
        var hits: [RockHit] = []
        for bar in 0..<form.count {
            let start = Double(bar) * barLength
            let inVerse = bar < preChorus
            let inChorus = bar >= chorus
            func t(_ step: Int) -> Double { start + Double(step) * eighth }
            func stopped(_ step: Int) -> Bool { t(step) >= stop && t(step) < Double(chorus) * barLength }
            let kicks = inVerse ? [0, 3, 4] : [0, 2, 4, 6] + (inChorus && bar != tag ? [7] : [])
            for step in 0..<8 where !stopped(step) {
                let fill = (bar == tag && step >= 4) || (bar == verse - 1 && step >= 6)
                if kicks.contains(step) { hits.append(RockHit(at: t(step), drum: .kick, gain: 1.25)) }
                if step % 4 == 2 && !fill { hits.append(RockHit(at: t(step), drum: .snare, gain: 1.15)) }
                if !fill && !(step == 0 && bar % 2 == 0) {
                    let gain = step % 2 == 0 ? 0.55 : 0.38
                    hits.append(RockHit(at: t(step), drum: inVerse ? .hat : .hatLoose, gain: gain, length: 0.15))
                }
            }
            // The snare roll where the band stops.
            if bar == stopBar {
                for i in 0..<8 {
                    let at = stop + Double(i) * eighth / 2
                    hits.append(RockHit(at: at, drum: i < 4 ? .snareSoft : .snare, gain: 0.4 + 0.11 * Double(i)))
                }
            }
            // The fill into the loop: 16ths down the toms.
            if bar == tag {
                for i in 0..<8 {
                    hits.append(RockHit(at: t(4) + Double(i) * eighth / 2, drum: .tom, gain: 0.75, tom: i / 2))
                }
            }
            // A snare pickup into the verse.
            if bar == verse - 1 {
                for i in 0..<4 {
                    hits.append(RockHit(at: t(6) + Double(i) * eighth / 2, drum: .snare, gain: 0.6 + 0.12 * Double(i)))
                }
            }
            if bar % 2 == 0 || inChorus {
                hits.append(RockHit(at: start, drum: bar % 4 == 2 ? .crashHigh : .crash, gain: 0.55, length: 2.5))
            }
        }
        return hits
    }()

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

/// One drum or cymbal hit in the pop punk theme.
struct RockHit {
    enum Drum {
        case kick, snare, snareSoft, hat, hatLoose, crash, crashHigh, tom
    }
    let at: Double
    let drum: Drum
    let gain: Double
    var length = 0.5
    /// Which of the 4 toms, high to low.
    var tom = 0

    var isCrash: Bool { drum == .crash || drum == .crashHigh }
}

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
