import Foundation

/// Curling up after a while with nothing happening, breathing slowly. Moving the cursor wakes the pet.
final class Sleep: Action {
    let after: TimeInterval
    let breathing: Clip
    private var playback: Playback?

    init(after: TimeInterval, breathing: Clip) {
        self.after = after
        self.breathing = breathing
    }

    var priority: Int { 70 }
    var interrupts: Bool { true }

    func wants(_ moment: Moment) -> Bool {
        moment.now.timeIntervalSince(moment.memory.lastActiveAt) > after
    }

    func start(_ moment: Moment) {
        playback = Playback(clip: breathing, startedAt: moment.now)
    }

    func update(_ moment: Moment) -> ActionStep? {
        if moment.cursorMoved { return nil }
        let breath = playback?.frame(at: moment.now) ?? 0
        return ActionStep(pose: Pose(animation: .sleep, frame: breath, effects: [.sleepZs(rise: breath)]))
    }
}
