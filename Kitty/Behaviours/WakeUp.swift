import Foundation

/// Waking from a nap: a big yawn, then a long stretch, before getting on with the day.
final class WakeUp: Action {
    let yawnFor: TimeInterval
    let stretchFor: TimeInterval
    let looks: Looks
    private let random: Randomness
    private var startedAt: Date?
    private var isFacingLeft = false

    /// What the pet's art draws for the yawn and the stretch.
    struct Looks {
        let yawnEyes: FaceName
        let yawn: FaceName
        let stretch: AnimationName
    }

    init(yawnFor: TimeInterval, stretchFor: TimeInterval, looks: Looks, random: Randomness) {
        self.yawnFor = yawnFor
        self.stretchFor = stretchFor
        self.looks = looks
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
            return ActionStep(pose: Pose(animation: .sit, eyes: .named(looks.yawnEyes), mouth: looks.yawn))
        }
        if elapsed < yawnFor + stretchFor {
            return ActionStep(pose: Pose(animation: looks.stretch, isFlipped: isFacingLeft))
        }
        return nil
    }
}
