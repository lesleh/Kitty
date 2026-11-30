import CoreGraphics
import Foundation

/// With the cursor resting on its face for a moment, the cat kneads: treading with its front paws, purring.
final class Knead: Action {
    /// How close to the eyes the cursor must rest.
    let within: CGFloat
    /// How long the cursor must rest there first.
    let after: TimeInterval
    let clip: Clip
    private var playback: Playback?

    init(within: CGFloat, after: TimeInterval, clip: Clip) {
        self.within = within
        self.after = after
        self.clip = clip
    }

    var priority: Int { 40 }

    func wants(_ moment: Moment) -> Bool {
        let offset = moment.cursorOffset
        return !moment.cursorMoved && hypot(offset.dx, offset.dy) < within
            && moment.now.timeIntervalSince(moment.memory.cursorMovedAt) >= after
    }

    func start(_ moment: Moment) {
        playback = Playback(clip: clip, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.cursorMoved { return nil }
        let frame = playback?.frame(at: moment.now) ?? 0
        return ActionStep(
            pose: Pose(
                animation: Cat.Animation.knead, frame: frame, eyes: .named(Cat.Eyes.happy), effects: [Cat.Effect.purr]))
    }
}
