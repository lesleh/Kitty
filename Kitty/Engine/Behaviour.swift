import CoreGraphics
import Foundation

/// Facts the pet's behaviours share.
final class PetMemory {
    /// Where the pet's centre sits when at home. Set on the first tick, then wherever the pet is dropped.
    var homeX: CGFloat?
    /// When something last happened: the cursor moved or the pet was petted.
    var lastActiveAt: Date
    /// When the cursor last moved.
    var cursorMovedAt: Date
    /// Goes up by one for each hop.
    var hops = 0
    /// When the pet last woke from a nap by itself noticing the cursor.
    var wokeAt: Date?

    init(now: Date) {
        lastActiveAt = now
        cursorMovedAt = now
    }
}

/// One tick, as behaviours see it.
struct Moment {
    let world: World
    /// Seconds since the last tick, capped so the pet does not jump after the Mac wakes from sleep.
    let elapsed: TimeInterval
    let cursorMoved: Bool
    let memory: PetMemory

    var now: Date { world.now }

    /// Where the cursor is from the pet's eyes, y pointing up.
    var cursorOffset: CGVector {
        CGVector(dx: world.cursor.x - world.position.x, dy: world.cursor.y - world.position.y)
    }

    func happened(_ event: PetEvent) -> Bool { world.events.contains(event) }

    /// Petted, picked up or dropped this tick.
    var wasDisturbed: Bool { !world.events.isEmpty }

    /// Whether another pet still plays the game this pet started at `startedAt`. A partner gets half a second to
    /// join in.
    func partnerIsPlaying(since startedAt: Date) -> Bool {
        now.timeIntervalSince(startedAt) < 0.5 || world.neighbours.contains { $0.isPlayingTogether }
    }

    var droppedAt: CGFloat? {
        for case .dropped(let x) in world.events { return x }
        return nil
    }
}

/// What a running action shows and does this tick.
struct ActionStep {
    var pose: Pose
    /// How far to move the pet right, in points.
    var dx: CGFloat = 0
    /// The action's last tick: it finishes after this move.
    var isLast = false
    /// How hard to hit the ball of yarn, in points a second, y pointing up. Nil leaves it alone.
    var bat: CGVector?
}

/// One thing the pet can be doing, such as sitting, walking or swatting. Only one runs at a time.
///
/// The brain starts the highest-priority action that wants to run, if it may take over from the running one:
/// it must have a higher priority, and either interrupt or find the running action giving way.
protocol Action: AnyObject {
    var priority: Int { get }
    /// May cut into a running action of lower priority.
    var interrupts: Bool { get }
    /// Lets any higher-priority action take over, whether or not it interrupts.
    var givesWay: Bool { get }
    /// While running, the sitting details, such as blinking, are layered on its pose.
    var showsSittingDetails: Bool { get }
    /// The pet is asleep while it runs.
    var isAsleep: Bool { get }
    /// The pet is playing a game with another pet while it runs.
    var isPlayingTogether: Bool { get }

    /// Called every tick while another action runs, for timers and cooldowns.
    func notice(_ moment: Moment)
    /// Whether it wants to start now. Only asked when it would be allowed to take over.
    func wants(_ moment: Moment) -> Bool
    func start(_ moment: Moment)
    /// Advances one tick while running. Returns nil once finished.
    func update(_ moment: Moment) -> ActionStep?
    /// Called when the action finishes or is interrupted.
    func stop(_ moment: Moment)
}

extension Action {
    var interrupts: Bool { false }
    var givesWay: Bool { false }
    var showsSittingDetails: Bool { false }
    var isAsleep: Bool { false }
    var isPlayingTogether: Bool { false }
    func notice(_ moment: Moment) {}
    func start(_ moment: Moment) {}
    func stop(_ moment: Moment) {}
}

/// A small touch layered on the running action's pose, such as blinking. Every detail sees every tick.
protocol Detail: AnyObject {
    /// `isSitting` is true when the running action shows sitting details.
    func adjust(_ pose: inout Pose, _ moment: Moment, isSitting: Bool)
}
