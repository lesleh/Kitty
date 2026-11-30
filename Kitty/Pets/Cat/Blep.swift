import Foundation

/// Every so often while sitting, the tip of the tongue pokes out for a moment and the cat forgets about it.
final class Blep: Detail {
    let duration: TimeInterval
    let timeBetween: ClosedRange<TimeInterval>
    private let random: Randomness
    private var nextBlepAt: Date?
    private var until: Date?

    init(duration: TimeInterval, timeBetween: ClosedRange<TimeInterval>, random: Randomness) {
        self.duration = duration
        self.timeBetween = timeBetween
        self.random = random
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        let now = moment.now
        let next = nextBlepAt ?? now + random.interval(timeBetween)
        nextBlepAt = next
        if let until, now >= until {
            self.until = nil
            nextBlepAt = now + random.interval(timeBetween)
        } else if until == nil, isSitting, now >= next {
            until = now + duration
        }
        if until != nil, isSitting, pose.animation == .sit, pose.mouth == nil {
            pose.mouth = Cat.Mouth.tongue
        }
    }
}
