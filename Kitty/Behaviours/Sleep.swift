import Foundation

/// Curling up after a while with nothing happening, breathing slowly. Moving the cursor wakes the pet.
/// Each pet dozes off and wakes a little apart, so two pets do not move as one.
final class Sleep: Action {
    /// Seconds of nothing happening before a nap, which can depend on the time of day.
    let after: (Date) -> TimeInterval
    /// Each sleep waits `after` times a random amount in this range.
    let spread: ClosedRange<Double>
    /// The pet wakes a random time in this range after the cursor first moves.
    let wakeDelay: ClosedRange<TimeInterval>
    /// Frames index `animation`, one for each breath.
    let breathing: Clip
    let animation: AnimationName
    /// Drawn above the sleeping pet, rising a pixel on each breath.
    let zs: EffectName
    private let random: Randomness
    private var playback: Playback?
    private var stretch: Double?
    private var wakesAt: Date?

    init(
        after: @escaping (Date) -> TimeInterval, spread: ClosedRange<Double> = 1...1,
        wakeDelay: ClosedRange<TimeInterval> = 0...0, breathing: Clip, animation: AnimationName, zs: EffectName,
        random: Randomness = Randomness()
    ) {
        self.after = after
        self.spread = spread
        self.wakeDelay = wakeDelay
        self.breathing = breathing
        self.animation = animation
        self.zs = zs
        self.random = random
    }

    var priority: Int { 70 }
    var interrupts: Bool { true }
    var isAsleep: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        let stretch = self.stretch ?? random.interval(spread)
        self.stretch = stretch
        return moment.now.timeIntervalSince(moment.memory.lastActiveAt) > after(moment.now) * stretch
    }

    func start(_ moment: Moment) {
        playback = Playback(clip: breathing, startedAt: moment.now)
        wakesAt = nil
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.cursorMoved, wakesAt == nil {
            wakesAt = moment.now + random.interval(wakeDelay)
        }
        if let wakesAt, moment.now >= wakesAt {
            moment.memory.wokeAt = moment.now
            return nil
        }
        let breath = playback?.frame(at: moment.now) ?? 0
        return ActionStep(pose: Pose(animation: animation, frame: breath, effects: [zs], effectsRise: breath))
    }

    func stop(_ moment: Moment) {
        stretch = nil
        wakesAt = nil
    }
}
