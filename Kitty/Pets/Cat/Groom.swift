import Foundation

/// Every so often, a quick wash: licking a paw, then wiping the face and over the ear with it.
final class Groom: Action {
    let clip: Clip
    let timeBetween: ClosedRange<TimeInterval>
    private let random: Randomness
    private var nextGroomAt: Date?
    private var playback: Playback?

    init(clip: Clip, timeBetween: ClosedRange<TimeInterval>, random: Randomness) {
        self.clip = clip
        self.timeBetween = timeBetween
        self.random = random
    }

    var priority: Int { 20 }

    func notice(_ moment: Moment) {
        if nextGroomAt == nil || moment.wasDisturbed { schedule(moment) }
    }

    func wants(_ moment: Moment) -> Bool {
        guard let nextGroomAt else { return false }
        return moment.now >= nextGroomAt
    }

    func start(_ moment: Moment) {
        playback = Playback(clip: clip, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        guard let frame = playback?.frame(at: moment.now) else { return nil }
        return ActionStep(pose: Pose(animation: Cat.Animation.groom, frame: frame))
    }

    func stop(_ moment: Moment) { schedule(moment) }

    private func schedule(_ moment: Moment) {
        nextGroomAt = moment.now + random.interval(timeBetween)
    }
}
