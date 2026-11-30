import Foundation

/// Every few seconds while sitting, the tail flicks: up, rest, down, rest.
final class TailSwish: Detail {
    let clip: Clip
    let timeBetween: ClosedRange<TimeInterval>
    private let random: Randomness
    private var nextSwishAt: Date?

    /// `clip` frames index the sitting animation's tail positions.
    init(clip: Clip, timeBetween: ClosedRange<TimeInterval>, random: Randomness) {
        self.clip = clip
        self.timeBetween = timeBetween
        self.random = random
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        let now = moment.now
        let start = nextSwishAt ?? now + random.interval(timeBetween)
        nextSwishAt = start
        guard isSitting, pose.animation == .sit, now >= start else { return }
        if let frame = Playback(clip: clip, startedAt: start).frame(at: now) {
            pose.frame = frame
        } else {
            nextSwishAt = now + random.interval(timeBetween)
        }
    }
}
