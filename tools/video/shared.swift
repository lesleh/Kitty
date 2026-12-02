// Timing and maths shared by the picture and the sound of the TikTok videos.

import Foundation

/// The videos the scripts make. They share the music, so they share its length and shape.
enum Video: String, CaseIterable {
    /// The cat versus the cursor: swats, pats, a pounce, zoomies and a nap.
    case cursor
    /// The four coats, one at a time, ending on a mystery cat and "which colour next?".
    case coats
    /// A reply to the comment that asked for a Sphynx: the cursor video's story, starring the Sphynx.
    case sphynx
}

/// The video's length in seconds.
let duration = 20.0

/// The shape of the music, which every video is cut to.
enum Music {
    /// The drums drop out and the music builds.
    static let breakdown = 13.0
    /// The drums come back with a crash.
    static let drop = 14.0
}

/// When things happen, in seconds from the start. The picture and the sound both use these, so they stay in time.
enum Cue {
    /// The moments the cat's paw hits the cursor. The first is on the first frame.
    static let swats = [0.0, 2.0]
    /// The flash-forward: a glimpse of a later moment starts at each of these times.
    static let glimpses = [0.5, 0.75, 1.0, 1.25]
    /// The story picks up again after the flash-forward.
    static let story = 1.5
    /// Clicks on the cat's head. The last one starts the purr.
    static let pats = [3.5, 4.5, 4.75, 5.0]
    /// The crouch before the pounce, shifting side to side every 0.12 seconds, 6 times.
    static let wiggle = 6.88
    static let leap = 7.6
    static let landing = 8.5
    static let zoomies = 9.0
    static let groom = 11.0
    static let nap = Music.breakdown
    static let wake = Music.drop
    static let coats = 16.0
    static let outro = 18.0
}

/// When things happen in the coat showcase. Its shots reuse the cursor video's, moved in time.
enum CoatCue {
    /// The row of cats bats the cursor along, one swat a beat. The first lands on the first frame.
    static let swats = [0.0, 0.5, 1.0, 1.5]
    static let ginger = 2.0
    static let calico = 4.0
    static let black = 7.0
    /// The black cat's pounce is the cursor video's, a second later.
    static let wiggle = Cue.wiggle + 1
    static let leap = Cue.leap + 1
    static let landing = Cue.landing + 1
    static let tabby = 10.0
    /// The tabby's pats are the cursor video's, 7 seconds later. The last one starts the purr.
    static let pats = Cue.pats.map { $0 + 7 }
    static let lightsOut = Music.breakdown
    static let reveal = Music.drop
    static let guesses = 16.0
    static let mysterySwat = 17.0
    static let outro = 18.0
}

/// When things happen in the Sphynx video. After its opening, it is the cursor video's story.
enum SphynxCue {
    /// The mystery cat swats the cursor on the first frame, and turns into the Sphynx on the next beat.
    static let reveal = 0.5
}

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
