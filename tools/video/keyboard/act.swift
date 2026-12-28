// Timed sequences from the app, such as the reaction to a pat or a pounce, played on the keys. Each repeats for as
// long as the video runs. Their moments sit on the theme's beat, every 0.5 seconds, as the videos' cues do.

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
        case .pat: 3.0
        case .jump: 3.0
        case .pounce: 4.0
        }
    }

    func beat(at time: Double) -> Beat {
        let t = time.truncatingRemainder(dividingBy: length)
        switch self {
        case .pat: return Act.pat(t)
        case .jump: return Act.jump(t)
        case .pounce: return t < 2 ? Act.pounce(t, flipped: false) : Act.pounce(t - 2, flipped: true)
        }
    }

    /// The sounds one play of the act makes, as a name and its times: "pat" and the pat, or "pounce" and when the
    /// wiggle starts, the cat leaves the keys and he lands, for `Effects.pounce`.
    var sounds: [(String, [Double])] {
        let leap = [Act.crouchAt, Act.leapAt, Act.leapAt + Act.air]
        switch self {
        case .pat: return Act.pats.map { ("pat", [$0]) }
        case .jump: return [("pounce", leap)]
        case .pounce: return [("pounce", leap), ("pounce", leap.map { $0 + 2 })]
        }
    }

    /// Every sound in a video `seconds` long, one line each, such as "pounce 0.28 1 1.5", after a "length" line.
    func cues(seconds: Double) -> String {
        var lines = [String(format: "length %.3f", seconds)]
        for start in stride(from: 0, to: seconds, by: length) {
            for (name, times) in sounds where start + times[0] < seconds {
                lines.append(([name] + times.map { String(format: "%.3f", start + $0) }).joined(separator: " "))
            }
        }
        return lines.joined(separator: "\n") + "\n"
    }

    // MARK: - Timings

    /// The app's crouch: 6 frames of 0.12 seconds, shifting from side to side. It ends on the second beat.
    static let wiggle = 0.72
    static let crouchAt = 0.28
    static let leapAt = crouchAt + wiggle
    /// Time in the air, so the landing falls on the third beat.
    static let air = 0.5
    /// When the pats come, and how long the happy face lasts after the last, as the app's `happyFor` does.
    static let pats = [0.5, 1.0]
    static let happyFor = 1.5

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
        guard let last = pats.last(where: { $0 <= t }), t < last + happyFor else { return Beat() }
        return Beat(eyes: "happy", mouth: "open", lift: hop(t - last), heart: true)
    }

    static func jump(_ t: Double) -> Beat {
        let height = 14.0
        let up = leapAt
        switch t {
        case ..<crouchAt: return Beat()
        case ..<up: return Beat(frame: crouch(t - crouchAt))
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
        let height = 10.0
        let distance = 2.5
        let up = leapAt
        let from = flipped ? distance : 0
        let to = flipped ? 0 : distance
        switch t {
        case ..<crouchAt: return Beat(shift: from, flipped: flipped)
        case ..<up: return Beat(frame: crouch(t - crouchAt), shift: from, flipped: flipped)
        case ..<(up + air):
            let p = (t - up) / air
            return Beat(frame: "leap-0", lift: sin(.pi * p) * height, shift: from + (to - from) * p, flipped: flipped)
        case ..<(up + air + 0.25): return Beat(frame: "crouch-0", shift: to, flipped: flipped)
        default: return Beat(shift: to, flipped: flipped)
        }
    }
}

/// The heart the app draws above a happy cat, on a frame of its own the size of the cat's square one.
func heartSprite(repo: String, coat: String, cat: Picture) -> Picture {
    let path = "\(repo)/Kitty/Assets.xcassets/Cat/cat-effect-heart-0.imageset/cat-effect-heart-0.png"
    guard let heart = Picture.load(path, channels: 4) else { fail("No heart sprite") }
    let frame = "\(repo)/Kitty/Assets.xcassets/Cat/cat-\(coat)-sit-0.imageset/cat-\(coat)-sit-0.png"
    guard let sitting = Picture.load(frame, channels: 4) else { fail("No sprite cat-\(coat)-sit-0") }
    var out = Picture(width: cat.width, height: cat.height, channels: 4)
    let at = FaceLayout.of(coat).heartAt
    stamp(heart, on: &out, x: at.0, y: at.1 + cat.height - sitting.height)
    return out
}

/// How many rows the heart's frame starts above the cat's, as the app's effects rows do.
let heartRowsAbove = 10
