import Foundation

/// Every few seconds while sitting with its tail at rest, one ear gives a quick double flick.
final class EarTwitch: Detail {
    let clip: Clip
    let timeBetween: ClosedRange<TimeInterval>
    private let random: Randomness
    private var nextTwitchAt: Date?

    /// `clip` frames index the sitting animation: 0 is at rest, and the ear-flick frame is the one to show.
    init(clip: Clip, timeBetween: ClosedRange<TimeInterval>, random: Randomness) {
        self.clip = clip
        self.timeBetween = timeBetween
        self.random = random
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        let now = moment.now
        let start = nextTwitchAt ?? now + random.interval(timeBetween)
        nextTwitchAt = start
        guard isSitting, pose.animation == .sit, pose.frame == 0, now >= start else { return }
        if let frame = Playback(clip: clip, startedAt: start).frame(at: now) {
            pose.frame = frame
        } else {
            nextTwitchAt = now + random.interval(timeBetween)
        }
    }
}
