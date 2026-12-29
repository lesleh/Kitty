import Foundation

/// A kind of animal, which decides how it behaves. Pets of one species behave the same and differ only in art.
protocol Species {
    /// How a pet of this species hops when patted.
    var hop: Hop { get }
    func makeBrain(now: Date, random: Randomness) -> Brain
    /// Whether a pet of this species can keep its brain when it turns into one of `other`.
    func canShareBrain(with other: any Species) -> Bool
}

/// A hop when patted: up `height` sprite pixels in `riseFor` seconds, then a bouncy settle back down.
struct Hop {
    var height: Double
    var riseFor: TimeInterval
    var settleFor: TimeInterval
}
