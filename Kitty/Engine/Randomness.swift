import CoreGraphics
import Foundation

/// Random numbers for behaviours. The app uses the system generator; tests pass a seeded one.
final class Randomness {
    private var generator: any RandomNumberGenerator

    init(_ generator: any RandomNumberGenerator = SystemRandomNumberGenerator()) {
        self.generator = generator
    }

    func interval(_ range: ClosedRange<TimeInterval>) -> TimeInterval {
        TimeInterval.random(in: range, using: &generator)
    }

    func value(in range: ClosedRange<CGFloat>) -> CGFloat {
        CGFloat.random(in: range, using: &generator)
    }

    func count(in range: ClosedRange<Int>) -> Int {
        Int.random(in: range, using: &generator)
    }
}
