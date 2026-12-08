// Timing and maths shared by the picture and the sound of the TikTok videos.

import Foundation

/// The videos the scripts make. They share the music, so they share its length and shape.
enum Video: String, CaseIterable {
    /// The cat versus the cursor: swats, pats, a pounce, zoomies and a nap.
    case cursor
    /// The four coats, one at a time, ending on a mystery cat and "which colour next?".
    case coats
    /// A guessing game: a mystery cat changes shape one clue at a time, and turns out to be the Sphynx.
    case sphynx
    /// The cat plays squash with a ball of yarn against the edge of the screen, and swats it in mid-air on the drop.
    case yarn
    /// The cat bursts out of the Critters icon in the Dock and shows what it does, and the Settings window
    /// shows every coat on the drop.
    case install
    /// How the theme is built: each part alone, then all of them together through the drop.
    case music
    /// The cat spots a mouse, chases it up and down the Dock to music that keeps speeding up, and misses as it
    /// dives into its hole on the drop.
    case mouse
    /// How to make music panic, in 4 steps: the theme turns into the chase music one change at a time, and the
    /// cat reacts to each.
    case panic
    /// A deadpan go at improving the sleeping cat: the old pose is picked apart, deleted and rebuilt one shape a
    /// beat, and the verdict on the drop is "marginally".
    case glowup
    /// The cat hangs from the cursor by the scruff and swings, then a rewind shows how stiff it used to be, and
    /// the drop swings it across the Dock.
    case dangle
    /// Phone footage of the real app flattens into the rendered video of the same take, frame for frame, and tilts
    /// back into the footage before the loop.
    case morph
    /// The cat no longer floats in mid-air: let go, he falls back onto the Dock. He is dragged against the
    /// Dock's end, shuffles over as it shrinks, and is dropped from the top of the screen on the drop.
    case grounded
    /// The cat pats a heart bar stuck at 5 likes in 200 views until the drop fills it, and he blows up into his
    /// own pixels, then puts himself back together.
    case blowup
    /// A breakdown of the blowup video's explosion: the burst replayed with one more effect each time, and debug
    /// overlays showing how each works, then all of them at once on the second drop.
    case vfx
    /// A photo of the real calico and ginger asleep carries the hook, then the pixel pair play fight on the Dock:
    /// slapping paws, a shuffle and a chase on the drop. It loops back to the photo.
    case playfight

    /// The video's length in seconds. The music video and the vfx video run longer than the theme.
    var length: Double {
        switch self {
        case .music: 46
        case .vfx: 2 * duration
        default: duration
        }
    }
}

/// The theme's length in seconds, and every video's but the music video's.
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
}

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
