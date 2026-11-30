import Foundation

/// Curling up after a while with nothing happening, breathing slowly. Moving the cursor wakes the pet.
final class Sleep: Action {
    /// Seconds of nothing happening before a nap, which can depend on the time of day.
    let after: (Date) -> TimeInterval
    let breathing: Clip
    private var playback: Playback?

    init(after: @escaping (Date) -> TimeInterval, breathing: Clip) {
        self.after = after
        self.breathing = breathing
    }

    var priority: Int { 70 }
    var interrupts: Bool { true }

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
        return ActionStep(pose: Pose(animation: .sleep, frame: breath, effects: [.sleepZs(rise: breath)]))
    }
}
