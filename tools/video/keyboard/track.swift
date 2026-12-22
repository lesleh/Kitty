// Follows the keyboard through a video. Each frame is fitted to the first, the calibrated one, by moving the
// homography until the keys look the same through it, as morph/track.swift follows a screen. Fitting to the
// first frame rather than the last keeps small errors from adding up.

import Foundation

/// 4 points round the keyboard, in key units. A homography is moved by moving where they land.
let handles: [(Double, Double)] = [(1, 0), (14, 0), (14, 4.5), (1, 4.5)]

/// Improves a homography by nudging where the handles land, a step at a time, halving the step when no nudge
/// lowers the cost.
func minimise(_ h: Matrix, steps: [Double], cost: (Matrix) -> Double) -> Matrix {
    var targets = handles.map { apply(h, $0) }
    var current = h
    var best = cost(h)
    for step in steps {
        var improved = true
        var rounds = 0
        while improved && rounds < 40 {
            improved = false
            rounds += 1
            for i in 0..<8 {
                for sign in [-1.0, 1.0] {
                    var trial = targets
                    if i % 2 == 0 { trial[i / 2].0 += sign * step } else { trial[i / 2].1 += sign * step }
                    let candidate = homography(handles, trial)
                    let c = cost(candidate)
                    if c < best {
                        best = c
                        targets = trial
                        current = candidate
                        improved = true
                    }
                }
            }
        }
    }
    return current
}

struct Tracker {
    let start: Matrix
    /// Points on the keys that the first frame shows, and how they look there, sharp and blurred.
    let sharp: [(u: Double, v: Double, value: Float)]
    let soft: [(u: Double, v: Double, value: Float)]
    var history: [Matrix] = []

    init(first: Picture, homography: Matrix) {
        start = homography
        var points: [(Double, Double)] = []
        for v in stride(from: -0.3, through: 4.7, by: 0.04) {
            for u in stride(from: 0.2, through: 14.8, by: 0.04) { points.append((u, v)) }
        }
        func seen(_ frame: Picture, every: Int) -> [(u: Double, v: Double, value: Float)] {
            stride(from: 0, to: points.count, by: every).compactMap { i in
                let q = apply(homography, points[i])
                return frame.value(q.0, q.1).map { (points[i].0, points[i].1, $0) }
            }
        }
        sharp = seen(first.blurred(1), every: 3)
        soft = seen(first.blurred(4), every: 9)
    }

    /// Minus the correlation between how the first frame and this one look through `h`.
    func cost(_ h: Matrix, _ frame: Picture, _ reference: [(u: Double, v: Double, value: Float)]) -> Double {
        var n = 0.0
        var sa = 0.0
        var sb = 0.0
        var saa = 0.0
        var sbb = 0.0
        var sab = 0.0
        for r in reference {
            let w = h[6] * r.u + h[7] * r.v + h[8]
            let x = (h[0] * r.u + h[1] * r.v + h[2]) / w
            let y = (h[3] * r.u + h[4] * r.v + h[5]) / w
            guard let f = frame.value(x, y) else { continue }
            let a = Double(f)
            let b = Double(r.value)
            n += 1
            sa += a
            sb += b
            saa += a * a
            sbb += b * b
            sab += a * b
        }
        // Too little of the keyboard in view to trust.
        guard n * 4 > Double(reference.count), n > 200 else { return 1 }
        let cov = sab - sa * sb / n
        return -cov / max((saa - sa * sa / n) * (sbb - sb * sb / n), 1e-12).squareRoot()
    }

    /// The homography for the next frame.
    mutating func next(_ frame: Picture) -> Matrix {
        guard let last = history.last else {
            history.append(start)
            return start
        }
        // Start where the keyboard would be if it kept moving as it was.
        var guess = last
        if history.count >= 2 {
            let before = history[history.count - 2]
            let predicted = handles.map { p -> (Double, Double) in
                let a = apply(last, p)
                let b = apply(before, p)
                return (2 * a.0 - b.0, 2 * a.1 - b.1)
            }
            guess = homography(handles, predicted)
        }
        let soft = frame.blurred(4)
        let sharp = frame.blurred(1)
        var h = minimise(guess, steps: [16, 8, 4, 2]) { cost($0, soft, self.soft) }
        h = minimise(h, steps: [1, 0.5, 0.25, 0.125]) { cost($0, sharp, self.sharp) }
        history.append(h)
        return h
    }
}

/// How blurred each frame of a video is, so the cat can be blurred as much as the camera blurred the keys.
struct Sharpness {
    var measured: [Double?] = []

    /// The middle of the keyboard, as the frame shows it, at most 400 by 300 pixels.
    static func patch(_ frame: Picture, _ h: Matrix) -> Picture? {
        let corners = [(3.0, 0.4), (12.0, 0.4), (12.0, 4.0), (3.0, 4.0)].map { apply(h, $0) }
        let x0 = max(0, Int(corners.map(\.0).min()!))
        let x1 = min(frame.width - 1, Int(corners.map(\.0).max()!))
        let y0 = max(0, Int(corners.map(\.1).min()!))
        let y1 = min(frame.height - 1, Int(corners.map(\.1).max()!))
        guard x1 - x0 > 40, y1 - y0 > 40 else { return nil }
        let w = min(400, x1 - x0)
        let ht = min(300, y1 - y0)
        return frame.cropped((x0 + x1 - w) / 2, (y0 + y1 - ht) / 2, w, ht)
    }

    /// The camera's blur in a frame, less the little the cat's own drawing already has.
    static func blur(_ frame: Picture, _ h: Matrix) -> Double? {
        guard let sigma = patch(frame, h)?.edgeBlur else { return nil }
        return max(0, sigma * sigma - 0.35 * 0.35).squareRoot()
    }

    mutating func add(_ frame: Picture, _ h: Matrix) { measured.append(Sharpness.blur(frame, h)) }

    /// Each frame's blur, the median of 5 frames round it, so one bad measurement does not flicker the cat.
    var blurs: [Double] {
        measured.indices.map { i in
            let near = measured[max(0, i - 2)...min(measured.count - 1, i + 2)].compactMap { $0 }.sorted()
            return near.isEmpty ? 0 : near[near.count / 2]
        }
    }
}
