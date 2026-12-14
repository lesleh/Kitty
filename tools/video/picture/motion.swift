// How things move over time: easing, ramps, keyframes, clips, hops, beat punches, shake, flashes, throws, wobbles,
// timelines and repeatable random numbers.

import CoreGraphics
import Foundation

func lerp(_ a: CGPoint, _ b: CGPoint, _ t: Double) -> CGPoint { CGPoint(x: lerp(a.x, b.x, t), y: lerp(a.y, b.y, t)) }
func easeInOut(_ t: Double) -> Double { t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2 }
func easeOut(_ t: Double) -> Double { 1 - pow(1 - t, 3) }
func easeIn(_ t: Double) -> Double { t * t * t }
func easeOutBack(_ t: Double) -> Double { 1 + 2.70158 * pow(t - 1, 3) + 1.70158 * pow(t - 1, 2) }

/// A value that moves from `a` to `b` between two times.
func ramp(_ t: Double, _ t0: Double, _ t1: Double, _ a: Double, _ b: Double, _ ease: (Double) -> Double = easeInOut)
    -> Double
{
    lerp(a, b, ease(clamp01((t - t0) / (t1 - t0))))
}

struct Key {
    let t: Double
    let p: CGPoint
    var ease: (Double) -> Double = easeInOut
    init(_ t: Double, _ x: Double, _ y: Double, _ ease: @escaping (Double) -> Double = easeInOut) {
        self.t = t
        self.p = CGPoint(x: x, y: y)
        self.ease = ease
    }
}

/// A point that moves through keyframes. Each key's easing shapes the move into it.
func path(_ keys: [Key], _ t: Double) -> CGPoint {
    if t <= keys[0].t { return keys[0].p }
    for (a, b) in zip(keys, keys.dropFirst()) where t <= b.t {
        return lerp(a.p, b.p, b.ease((t - a.t) / (b.t - a.t)))
    }
    return keys[keys.count - 1].p
}

/// The frame a clip shows `t` seconds after it starts, or nil before it starts or after it ends.
func clipFrame(_ frames: [Int], _ times: [Double], _ t: Double) -> Int? {
    guard t >= 0 else { return nil }
    var end = 0.0
    for (frame, time) in zip(frames, times) {
        end += time
        if t < end { return frame }
    }
    return nil
}

func clipFrame(_ frames: [Int], every time: Double, _ t: Double) -> Int? {
    clipFrame(frames, Array(repeating: time, count: frames.count), t)
}

/// The app's pat hop: a quick rise, then a bouncy settle. In sprite pixels, whole ones like the app.
func hop(_ since: Double, height: Double = 4) -> Double {
    guard since >= 0 else { return 0 }
    if since < 0.12 { return (height * easeOut(since / 0.12)).rounded() }
    let u = since - 0.12
    guard u < 0.45 else { return 0 }
    return max(0, height * exp(-u * 8) * cos(u * 20)).rounded()
}

/// A leap's height in sprite pixels, `u` of the way through it.
func arc(_ u: Double, height: Double) -> Double { (sin(.pi * clamp01(u)) * height).rounded() }

/// A short zoom-in on a beat, fading out.
func punch(_ t: Double, _ at: Double, _ amount: Double = 0.1) -> Double {
    t >= at ? amount * exp(-(t - at) * 9) : 0
}

/// Camera shake in video pixels, fading over 0.3 seconds.
func shake(_ t: Double, _ at: Double, _ amount: Double = 16) -> Double {
    t >= at && t < at + 0.3 ? amount * (1 - (t - at) / 0.3) : 0
}

/// A white flash on a hit, from `amount` down to nothing at a rate of `decay`.
func flash(_ t: Double, _ at: Double, _ amount: Double, decay: Double) -> Double {
    t >= at ? amount * exp(-(t - at) * decay) : 0
}

/// A repeatable pseudo-random number from 0 to 1.
func hash(_ n: Int) -> Double {
    var x = UInt64(truncatingIfNeeded: n &* 2_654_435_761 &+ 1_013_904_223)
    x ^= x >> 13
    x = x &* 0x5bd1_e995
    x ^= x >> 15
    return Double(x % 10_000) / 10_000
}

// MARK: - Moves

/// A point `u` of the way from `a` to `b` along an arc that rises `height` points above the straight line at its
/// middle, for anything thrown, flung or leaping.
func thrown(_ a: CGPoint, _ b: CGPoint, _ u: Double, height: Double) -> CGPoint {
    let p = lerp(a, b, u)
    return CGPoint(x: p.x, y: p.y - height * 4 * u * (1 - u))
}

/// A shake that dies away, `since` seconds after it starts: up to `size` either way, at `speed` radians a second.
func wobble(_ since: Double, size: Double, decay: Double, speed: Double) -> Double {
    since > 0 ? size * exp(-since * decay) * sin(since * speed) : 0
}

/// A bounce that dies away, as `wobble` but only ever up, for something dropped that comes to rest.
func bounce(_ since: Double, size: Double, decay: Double, speed: Double) -> Double {
    since > 0 ? size * exp(-since * decay) * abs(sin(since * speed)) : 0
}

/// A value along eased lines between (time, value) keys, held before the first key and after the last.
func keyframes(_ t: Double, _ keys: [(Double, Double)], _ ease: (Double) -> Double = easeInOut) -> Double {
    if t <= keys[0].0 { return keys[0].1 }
    for (a, b) in zip(keys, keys.dropFirst()) where t <= b.0 {
        return lerp(a.1, b.1, ease((t - a.0) / (b.0 - a.0)))
    }
    return keys[keys.count - 1].1
}

// MARK: - Timelines

/// A value that runs through steps in turn, each until a time, such as a cat that rides a tree, flies off it, sits,
/// then flies back. Each step gets the value the step before it had when it took over, so no step has to work out
/// where the last one left things.
struct Timeline<Value> {
    private let first: (Double) -> Value
    private var steps: [(start: Double, value: (Double, Value) -> Value)] = []
    /// When the last step added hands over to the next.
    private var end: Double

    /// Starts with a value that follows `value` until `end`.
    init(until end: Double = .infinity, _ value: @escaping (Double) -> Value) {
        first = value
        self.end = end
    }

    /// Adds a step that works out its value from the time and the value it took over.
    func then(until end: Double = .infinity, _ value: @escaping (_ t: Double, _ from: Value) -> Value) -> Timeline {
        var next = self
        next.steps.append((start: self.end, value: value))
        next.end = end
        return next
    }

    /// Adds a step whose value depends only on the time.
    func follow(until end: Double = .infinity, _ value: @escaping (Double) -> Value) -> Timeline {
        then(until: end) { t, _ in value(t) }
    }

    /// Adds a step that keeps the value it took over.
    func hold(until end: Double) -> Timeline {
        then(until: end) { _, from in from }
    }

    /// The value at `t`.
    func at(_ t: Double) -> Value {
        value(t, step: steps.lastIndex { t >= $0.start })
    }

    private func value(_ t: Double, step i: Int?) -> Value {
        guard let i else { return first(t) }
        return steps[i].value(t, value(steps[i].start, step: i == 0 ? nil : i - 1))
    }
}

extension Timeline where Value == CGPoint {
    /// Adds a flight from where the last step left off to `target`, rising `height` points at its middle. `pace`
    /// says how far through the flight it is at a time, from 0 to 1. By default it eases evenly across the step.
    func fly(
        until end: Double, height: Double = 0, pace: ((Double) -> Double)? = nil,
        to target: @escaping (Double) -> CGPoint
    ) -> Timeline {
        let start = self.end
        return then(until: end) { t, from in
            let u = pace?(t) ?? easeInOut((t - start) / (end - start))
            return u >= 1 ? target(t) : thrown(from, target(t), u, height: height)
        }
    }

    /// Adds a flight to a point that stays put.
    func fly(until end: Double, to target: CGPoint, height: Double = 0, pace: ((Double) -> Double)? = nil) -> Timeline {
        fly(until: end, height: height, pace: pace) { _ in target }
    }
}
