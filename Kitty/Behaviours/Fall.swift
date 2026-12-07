import Foundation

/// Falling back onto the Dock after being let go in the air, legs reaching for the ground.
final class Fall: Action {
    /// The falling frames in the pet's art, played on a loop. A pet without them sits.
    let animation: AnimationName
    let flail: Clip
    /// Where the eyes look while falling: down, at where it will land.
    let eyes: Pose.Eyes
    private var startedAt: Date?

    init(animation: AnimationName, flail: Clip, eyes: Pose.Eyes) {
        self.animation = animation
        self.flail = flail
        self.eyes = eyes
    }

    /// Below being held, so picking the pet up again mid-fall catches it.
    var priority: Int { 99 }

    func wants(_ moment: Moment) -> Bool { moment.happened(.letGo) }

    func start(_ moment: Moment) { startedAt = moment.now }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.droppedAt != nil { return nil }
        let frame = Playback(clip: flail, startedAt: startedAt ?? moment.now).frame(at: moment.now) ?? 0
        return ActionStep(pose: Pose(animation: animation, frame: frame, eyes: eyes))
    }
}
