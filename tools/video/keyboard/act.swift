// Timed sequences from the app, such as the reaction to a pat or a pounce, played on the keys. Each repeats for as
// long as the video runs.

import Foundation

/// What the cat shows at one moment of an act.
struct Beat {
    /// A sprite frame, such as "sit-0".
    var frame = "sit-0"
    var eyes = "auto"
    var mouth: String?
    /// Sprite pixels above the keys.
    var lift = 0.0
    /// Key units along the rows from where the act starts.
    var shift = 0.0
    var flipped = false
    var heart = false

    /// Beats with the same key share one prepared sprite.
    var key: String { "\(frame) \(eyes) \(mouth ?? "-") \(flipped)" }
}

enum Act: String {
    /// A pat: a hop, happy eyes, an open mouth and a heart above the head, from the app's React.
    case pat
    /// The crouch and wiggle from the app's pounce, then a jump straight up.
    case jump
    /// The app's pounce: a crouch and wiggle, then a leap along the keys, and one back.
    case pounce

    /// Seconds before the act plays again.
    var length: Double {
        switch self {
        case .pat: 3.2
        case .jump: 2.8
        case .pounce: 3.8
        }
    }

    func beat(at time: Double) -> Beat {
        let t = time.truncatingRemainder(dividingBy: length)
        switch self {
        case .pat: return Act.pat(t)
        case .jump: return Act.jump(t)
        case .pounce: return t < 1.9 ? Act.pounce(t, flipped: false) : Act.pounce(t - 1.9, flipped: true)
        }
    }

    // MARK: - Timings

    /// The app's crouch: 6 frames of 0.12 seconds, shifting from side to side.
    static let wiggle = 0.72

    static func crouch(_ t: Double) -> String { "crouch-\(Int(t / 0.12) % 2)" }

    /// The app's hop for a pat, in sprite pixels: up 4 in 0.12 seconds, then a bouncy settle.
    static func hop(_ t: Double) -> Double {
        let height = 4.0
        guard t >= 0 else { return 0 }
        if t < 0.12 { return height * smoothstep(0, 1, t / 0.12) }
        let s = t - 0.12
        guard s < 0.5 else { return 0 }
        return max(0, height * exp(-5 * s) * cos(2 * .pi * s / 0.36))
    }

    static func pat(_ t: Double) -> Beat {
        let pats = [0.5, 1.2]
        guard let last = pats.last(where: { $0 <= t }), t < last + 1.5 else { return Beat() }
        return Beat(eyes: "happy", mouth: "open", lift: hop(t - last), heart: true)
    }

    static func jump(_ t: Double) -> Beat {
        let air = 0.6
        let height = 14.0
        let up = 0.5 + wiggle
        switch t {
        case ..<0.5: return Beat()
        case ..<up: return Beat(frame: crouch(t - 0.5))
        case ..<(up + air):
            let p = (t - up) / air
            // Stretched out going up, legs down coming down.
            return Beat(frame: p < 0.5 ? "fall-1" : "fall-0", lift: 4 * height * p * (1 - p))
        case ..<(up + air + 0.28): return Beat(frame: "crouch-0")
        default: return Beat()
        }
    }

    /// A pounce 2.5 keys to the right, or back to the left when flipped, then a sit.
    static func pounce(_ t: Double, flipped: Bool) -> Beat {
        let air = 0.45
        let height = 10.0
        let distance = 2.5
        let up = 0.5 + wiggle
        let from = flipped ? distance : 0
        let to = flipped ? 0 : distance
        switch t {
        case ..<0.5: return Beat(shift: from, flipped: flipped)
        case ..<up: return Beat(frame: crouch(t - 0.5), shift: from, flipped: flipped)
        case ..<(up + air):
            let p = (t - up) / air
            return Beat(frame: "leap-0", lift: sin(.pi * p) * height, shift: from + (to - from) * p, flipped: flipped)
        case ..<(up + air + 0.25): return Beat(frame: "crouch-0", shift: to, flipped: flipped)
        default: return Beat(shift: to, flipped: flipped)
        }
    }
}

/// The heart the app draws above a happy cat, on a frame of its own: 7 by 6 pixels, 8 rows above the cat's frame.
func heartSprite(repo: String, size: Int) -> Picture {
    let path = "\(repo)/Kitty/Assets.xcassets/Cat/cat-effect-heart-0.imageset/cat-effect-heart-0.png"
    guard let heart = Picture.load(path, channels: 4) else { fail("No heart sprite") }
    var out = Picture(width: size, height: size, channels: 4)
    stamp(heart, on: &out, x: 13, y: 2)
    return out
}

/// How many rows the heart's frame starts above the cat's, as the app's effects rows do.
let heartRowsAbove = 10
