import Foundation

/// Waking from a nap: a big yawn, then a long stretch, before getting on with the day.
final class WakeUp: Action {
    let yawnFor: TimeInterval
    let stretchFor: TimeInterval
    private let random: Randomness
    private var startedAt: Date?
    private var isFacingLeft = false

    init(yawnFor: TimeInterval, stretchFor: TimeInterval, random: Randomness) {
        self.yawnFor = yawnFor
        self.stretchFor = stretchFor
        self.random = random
    }

    var priority: Int { 75 }

    /// Starts on the tick the pet wakes, when its nap hands over.
    func wants(_ moment: Moment) -> Bool { moment.memory.wokeAt == moment.now }

    func start(_ moment: Moment) {
        startedAt = moment.now
        isFacingLeft = random.value(in: 0...1) < 0.5
    }

    func update(_ moment: Moment) -> ActionStep? {
        let elapsed = moment.now.timeIntervalSince(startedAt ?? moment.now)
        if elapsed < yawnFor {
            return ActionStep(pose: Pose(animation: .sit, eyes: .closed, mouth: .yawn))
        }
        if elapsed < yawnFor + stretchFor {
            return ActionStep(pose: Pose(animation: .stretch, isFlipped: isFacingLeft))
        }
        return nil
    }
}
