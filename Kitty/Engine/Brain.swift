import CoreGraphics
import Foundation
import Observation

/// What the pet did in one tick, for the app to carry out.
struct BrainStep: Equatable {
    /// How far to move the pet right, in points.
    var dx: CGFloat = 0
    /// How hard the pet hit the ball of yarn, if it did.
    var bat: CGVector?
}

/// Runs one pet's behaviours: picks the action, layers on the details, eases between animations and publishes the pose to draw.
@Observable
final class Brain {
    /// What to draw. The view reads only this.
    private(set) var pose = Pose(animation: .sit, eyes: .open(Gaze()))

    @ObservationIgnored private let actions: [any Action]
    @ObservationIgnored private let details: [any Detail]
    @ObservationIgnored private let transitions: Transitions
    @ObservationIgnored private let idle: any Action
    @ObservationIgnored private var current: any Action
    @ObservationIgnored private let memory: PetMemory
    @ObservationIgnored private var lastUpdateAt: Date?
    @ObservationIgnored private var lastCursor: CGPoint?

    /// One of `actions` must give way, and want to run whenever nothing else does: it is what the pet does
    /// when idle.
    init(actions: [any Action], details: [any Detail], transitions: [Transition] = [], now: Date) {
        self.actions = actions.sorted { $0.priority > $1.priority }
        guard let idle = self.actions.last(where: { $0.givesWay }) else {
            preconditionFailure("A pet needs an action that gives way, to do when nothing else is happening")
        }
        self.idle = idle
        self.details = details
        self.transitions = Transitions(transitions)
        current = idle
        memory = PetMemory(now: now)
    }

    /// Where the pet's centre sits when at home, once known.
    var homeX: CGFloat? { memory.homeX }

    /// Asleep, as opposed to sitting, playing or anything else.
    var isAsleep: Bool { current.isAsleep }

    /// Sitting about with nothing to do.
    var isIdle: Bool { current === idle }

    /// Playing a game with another pet.
    var isPlayingTogether: Bool { current.isPlayingTogether }

    /// Call on every tick. Returns what the pet did: how far it moved and whether it hit the ball.
    func update(_ world: World) -> BrainStep {
        let now = world.now
        let elapsed = min(lastUpdateAt.map { now.timeIntervalSince($0) } ?? 0, 0.1)
        lastUpdateAt = now
        let cursorMoved = world.cursor != lastCursor
        if cursorMoved {
            lastCursor = world.cursor
            memory.lastActiveAt = now
            memory.cursorMovedAt = now
        }
        if memory.homeX == nil { memory.homeX = world.position.x }
        let moment = Moment(world: world, elapsed: elapsed, cursorMoved: cursorMoved, memory: memory)
        if let x = moment.droppedAt { memory.homeX = x }

        for action in actions where action !== current {
            action.notice(moment)
        }
        if let next = actions.first(where: { $0 !== current && mayTakeOver($0) && $0.wants(moment) }) {
            current.stop(moment)
            current = next
            next.start(moment)
        }

        // An action that finishes hands over to whatever wants to go next, in the same tick.
        var dx: CGFloat = 0
        var bat: CGVector?
        var step = current.update(moment)
        var handovers = 0
        while step == nil || step?.isLast == true, handovers < actions.count {
            dx += step?.dx ?? 0
            bat = bat ?? step?.bat
            let finished = current
            finished.stop(moment)
            current = actions.first { $0 !== finished && $0.wants(moment) } ?? idle
            current.start(moment)
            step = current.update(moment)
            handovers += 1
        }

        var newPose = step?.pose ?? pose
        bat = bat ?? step?.bat
        for detail in details {
            detail.adjust(&newPose, moment, isSitting: current.showsSittingDetails)
        }
        newPose.hops = memory.hops
        // Actions work out each step from where the pet is, so one that is held back carries on from there.
        let staysPut = transitions.adjust(&newPose, now: now)
        if !staysPut || step?.isLast == true { dx += step?.dx ?? 0 }
        if newPose != pose { pose = newPose }
        return BrainStep(dx: dx, bat: bat)
    }

    private func mayTakeOver(_ candidate: any Action) -> Bool {
        candidate.priority > current.priority && (candidate.interrupts || current.givesWay)
    }
}
