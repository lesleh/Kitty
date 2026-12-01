// Timing and maths shared by the picture and the sound of the TikTok video.

import Foundation

/// The video's length in seconds.
let duration = 20.0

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
    static let nap = 13.0
    static let wake = 14.0
    static let coats = 16.0
    static let outro = 18.0
}

func clamp01(_ x: Double) -> Double { min(1, max(0, x)) }
func lerp(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
