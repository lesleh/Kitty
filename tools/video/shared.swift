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
    /// The Critters icon is dragged into the Dock and launched, the cat moves in, and the Settings window
    /// shows every coat on the drop.
    case install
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

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
