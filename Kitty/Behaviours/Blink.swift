import Foundation

/// Blinking every so often while sitting.
final class Blink: Detail {
    let clip: Clip
    let timeBetween: ClosedRange<TimeInterval>
    /// The closed eyes in the pet's art.
    let closedEyes: FaceName
    private let random: Randomness
    private var nextBlinkAt: Date?
    private var playback: Playback?

    init(clip: Clip, timeBetween: ClosedRange<TimeInterval>, closedEyes: FaceName, random: Randomness) {
        self.clip = clip
        self.timeBetween = timeBetween
        self.closedEyes = closedEyes
        self.random = random
    }

    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool) {
        let now = moment.now
        let nextBlinkAt = self.nextBlinkAt ?? now + random.interval(timeBetween)
        self.nextBlinkAt = nextBlinkAt
        if let playback {
            if playback.isFinished(at: now) {
                self.playback = nil
                self.nextBlinkAt = now + random.interval(timeBetween)
            }
        } else if isSitting, now >= nextBlinkAt {
            playback = Playback(clip: clip, startedAt: now)
        }
        if playback != nil, case .open = pose.eyes {
            pose.eyes = .named(closedEyes)
        }
    }
}
