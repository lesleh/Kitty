import Foundation

/// A pat: a hop, a happy squint, an open mouth and a heart for a moment. Another pat starts it again.
final class React: Action {
    let duration: TimeInterval
    let looks: Looks
    private var until: Date?
    private var lastPatAt: Date?

    /// What the pet's art draws for a pat.
    struct Looks {
        let happyEyes: FaceName
        let openMouth: FaceName
        let heart: EffectName
    }

    init(duration: TimeInterval, looks: Looks) {
        self.duration = duration
        self.looks = looks
    }

    var priority: Int { 90 }
    var interrupts: Bool { true }

    func wants(_ moment: Moment) -> Bool { moment.happened(.petted) }

    func start(_ moment: Moment) { pat(moment) }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.happened(.petted), moment.now != lastPatAt { pat(moment) }
        if let until, moment.now >= until { return nil }
        return ActionStep(
            pose: Pose(
                animation: .sit, eyes: .named(looks.happyEyes), mouth: looks.openMouth, effects: [looks.heart]))
    }

    private func pat(_ moment: Moment) {
        until = moment.now + duration
        lastPatAt = moment.now
        moment.memory.hops += 1
        moment.memory.lastActiveAt = moment.now
    }
}
