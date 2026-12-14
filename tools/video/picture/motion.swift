// How things move over time: easing, ramps, keyframes, clips, hops, beat punches, shake and repeatable
// random numbers.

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

/// A short zoom-in on a beat, fading out.
func punch(_ t: Double, _ at: Double, _ amount: Double = 0.1) -> Double {
    t >= at ? amount * exp(-(t - at) * 9) : 0
}

/// Camera shake in video pixels, fading over 0.3 seconds.
func shake(_ t: Double, _ at: Double, _ amount: Double = 16) -> Double {
    t >= at && t < at + 0.3 ? amount * (1 - (t - at) / 0.3) : 0
}

/// A repeatable pseudo-random number from 0 to 1.
func hash(_ n: Int) -> Double {
    var x = UInt64(truncatingIfNeeded: n &* 2_654_435_761 &+ 1_013_904_223)
    x ^= x >> 13
    x = x &* 0x5bd1_e995
    x ^= x >> 15
    return Double(x % 10_000) / 10_000
}
