import Foundation

/// A pat: a hop, a happy squint, an open mouth and a heart for a moment. Another pat starts it again, and
/// enough pats in a row turn it into purring: eyes closed, a purr drifting up and a gentle shiver.
final class React: Action {
    let duration: TimeInterval
    let purrAfter: Int
    let purrFor: TimeInterval
    let looks: Looks
    private var until: Date?
    private var lastPatAt: Date?
    private var patsInARow = 0

    /// What the pet's art draws for a pat and for purring.
    struct Looks {
        let happyEyes: FaceName
        let openMouth: FaceName
        let heart: EffectName
        let purr: EffectName
    }

    /// `purrAfter` is how many pats in a row start the purring.
    init(duration: TimeInterval, purrAfter: Int, purrFor: TimeInterval, looks: Looks) {
        self.duration = duration
        self.purrAfter = purrAfter
        self.purrFor = purrFor
        self.looks = looks
    }

    var priority: Int { 90 }
    var interrupts: Bool { true }

    private var isPurring: Bool { patsInARow >= purrAfter }

    func wants(_ moment: Moment) -> Bool { moment.happened(.petted) }

    func start(_ moment: Moment) {
        patsInARow = 0
        pat(moment)
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.happened(.petted), moment.now != lastPatAt { pat(moment) }
        if let until, moment.now >= until { return nil }
        if isPurring {
            // Shiver a pixel sideways and back, 10 times a second.
            let shiver = Int(moment.now.timeIntervalSinceReferenceDate * 20) % 2
            return ActionStep(
                pose: Pose(animation: .sit, eyes: .named(looks.happyEyes), effects: [looks.purr], offsetX: shiver))
        }
        return ActionStep(
            pose: Pose(
                animation: .sit, eyes: .named(looks.happyEyes), mouth: looks.openMouth, effects: [looks.heart]))
    }

    func stop(_ moment: Moment) { patsInARow = 0 }

    private func pat(_ moment: Moment) {
        patsInARow += 1
        until = moment.now + (isPurring ? purrFor : duration)
        lastPatAt = moment.now
        moment.memory.hops += 1
        moment.memory.lastActiveAt = moment.now
    }
}
