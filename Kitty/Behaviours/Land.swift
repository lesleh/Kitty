import Foundation

/// Landing on the Dock after being dropped from a height: a moment crouched low, taking the fall.
final class Land: Action {
    /// The crouch in the pet's art. A pet without one sits.
    let animation: AnimationName
    let duration: TimeInterval
    private var startedAt: Date?

    init(animation: AnimationName, for duration: TimeInterval) {
        self.animation = animation
        self.duration = duration
    }

    /// Above being held, so the landing takes over in the tick the pet comes down.
    var priority: Int { 101 }
    var interrupts: Bool { true }

    func wants(_ moment: Moment) -> Bool { moment.happened(.landed) }

    func start(_ moment: Moment) { startedAt = moment.now }

    func update(_ moment: Moment) -> ActionStep? {
        guard moment.now.timeIntervalSince(startedAt ?? moment.now) < duration else { return nil }
        return ActionStep(pose: Pose(animation: animation))
    }
}
