import Foundation

/// Dozing off now and then while sitting about, even with the cursor busy. Each pet keeps its own times, so two
/// pets nap apart. The cursor moving does not wake a napping pet: a pat does, or the nap comes to an end.
final class Nap: Action {
    /// Time between naps, which can depend on the time of day. Nil for no naps.
    let timeBetween: (Date) -> ClosedRange<TimeInterval>?
    let length: ClosedRange<TimeInterval>
    /// Frames index `animation`, one for each breath.
    let breathing: Clip
    let animation: AnimationName
    /// Drawn above the sleeping pet, rising a pixel on each breath.
    let zs: EffectName
    private let random: Randomness
    private var nextNapAt: Date?
    private var endsAt = Date.distantPast
    private var playback: Playback?

    init(
        timeBetween: @escaping (Date) -> ClosedRange<TimeInterval>?, length: ClosedRange<TimeInterval>,
        breathing: Clip, animation: AnimationName, zs: EffectName, random: Randomness
    ) {
        self.timeBetween = timeBetween
        self.length = length
        self.breathing = breathing
        self.animation = animation
        self.zs = zs
        self.random = random
    }

    /// Below wandering, so it starts only from sitting about.
    var priority: Int { 25 }
    var isAsleep: Bool { true }

    func notice(_ moment: Moment) {
        // Waking from a long sleep counts as a nap.
        if nextNapAt == nil || moment.memory.wokeAt == moment.now { schedule(moment) }
    }

    func wants(_ moment: Moment) -> Bool {
        guard let nextNapAt else { return false }
        return moment.now >= nextNapAt
    }

    func start(_ moment: Moment) {
        endsAt = moment.now + random.interval(length)
        playback = Playback(clip: breathing, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.now >= endsAt {
            moment.memory.wokeAt = moment.now
            return nil
        }
        let breath = playback?.frame(at: moment.now) ?? 0
        return ActionStep(pose: Pose(animation: animation, frame: breath, effects: [zs], effectsRise: breath))
    }

    func stop(_ moment: Moment) { schedule(moment) }

    private func schedule(_ moment: Moment) {
        nextNapAt = timeBetween(moment.now).map { moment.now + random.interval($0) }
    }
}
