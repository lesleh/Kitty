import Foundation

/// Curling up after a while with nothing happening, breathing slowly. Moving the cursor wakes the pet.
final class Sleep: Action {
    /// Seconds of nothing happening before a nap, which can depend on the time of day.
    let after: (Date) -> TimeInterval
    /// Frames index `animation`, one for each breath.
    let breathing: Clip
    let animation: AnimationName
    /// Drawn above the sleeping pet, rising a pixel on each breath.
    let zs: EffectName
    private var playback: Playback?

    init(after: @escaping (Date) -> TimeInterval, breathing: Clip, animation: AnimationName, zs: EffectName) {
        self.after = after
        self.breathing = breathing
        self.animation = animation
        self.zs = zs
    }

    var priority: Int { 70 }
    var interrupts: Bool { true }
    var isAsleep: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        moment.now.timeIntervalSince(moment.memory.lastActiveAt) > after(moment.now)
    }

    func start(_ moment: Moment) {
        playback = Playback(clip: breathing, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.cursorMoved {
            moment.memory.wokeAt = moment.now
            return nil
        }
        let breath = playback?.frame(at: moment.now) ?? 0
        return ActionStep(pose: Pose(animation: animation, frame: breath, effects: [zs], effectsRise: breath))
    }
}
