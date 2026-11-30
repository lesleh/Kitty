import Foundation

/// A kind of animal, which decides how it behaves. Pets of one species behave the same and differ only in art.
protocol Species {
    func makeBrain(now: Date, random: Randomness) -> Brain
}
