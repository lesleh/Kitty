import Foundation

/// Enough pats in a row turn a pat into purring: eyes closed, a purr drifting up and a gentle shiver.
/// More pats keep it going.
final class Purr: Action {
    /// How many pats in a row start the purring.
    let after: Int
    /// The most time between two pats that still counts as in a row.
    let within: TimeInterval
    /// How long purring lasts after the last pat.
    let duration: TimeInterval
    private var patsInARow = 0
    private var lastPatAt: Date?
    private var until: Date?

    init(after: Int, within: TimeInterval, duration: TimeInterval) {
        self.after = after
        self.within = within
        self.duration = duration
    }

    // Above the pat reaction, so it takes over from it on the pat that starts the purring.
    var priority: Int { 91 }
    var interrupts: Bool { true }

    func notice(_ moment: Moment) {
        guard moment.happened(.petted) else { return }
        let inARow = lastPatAt.map { moment.now.timeIntervalSince($0) <= within } ?? false
        patsInARow = inARow ? patsInARow + 1 : 1
        lastPatAt = moment.now
    }

    func wants(_ moment: Moment) -> Bool { moment.happened(.petted) && patsInARow >= after }

    func start(_ moment: Moment) { pat(moment) }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.happened(.petted), moment.now != lastPatAt { pat(moment) }
        if let until, moment.now >= until { return nil }
        // Shiver a pixel sideways and back, 10 times a second.
        let shiver = Int(moment.now.timeIntervalSinceReferenceDate * 20) % 2
        return ActionStep(
            pose: Pose(animation: .sit, eyes: .named(Cat.Eyes.happy), effects: [Cat.Effect.purr], offsetX: shiver))
    }

    func stop(_ moment: Moment) { patsInARow = 0 }

    private func pat(_ moment: Moment) {
        until = moment.now + duration
        lastPatAt = moment.now
        moment.memory.hops += 1
        moment.memory.lastActiveAt = moment.now
    }
}
