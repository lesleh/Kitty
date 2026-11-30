import CoreGraphics
import Foundation
import Observation

/// What the cat is doing and where it is looking. Holds no AppKit state.
@Observable
final class PetModel {
    enum Mood {
        case awake
        case happy
        case asleep
    }

    enum Activity: Equatable {
        case sitting
        /// Walking until the cat's centre reaches `targetX`, in screen points.
        case walking(targetX: CGFloat)
    }

    /// A swat at the cursor: crouch, raise the paw, swipe, follow through, settle.
    struct Swat: Equatable {
        /// Swatting with the paw on the left of the screen.
        var isLeft: Bool
        /// Index into `PetArt.swatLeft` or `PetArt.swatRight`.
        var frame: Int
    }

    static let sleepAfter: TimeInterval = 20
    static let happyFor: TimeInterval = 1.5
    static let blink = Clip(frames: [0], frameTimes: [0.15])
    static let timeBetweenBlinks: ClosedRange<TimeInterval> = 2...6
    /// Inside this distance the cursor is on the cat's face, so it looks straight ahead.
    static let lookAheadWithin: CGFloat = 40

    /// Points per second.
    static let walkSpeed: CGFloat = 40
    static let steps = Clip(frameCount: 4, every: 0.15, loops: true)
    static let timeBetweenWalks: ClosedRange<TimeInterval> = 8...20
    /// Walks shorter than this are not worth getting up for.
    static let shortestWalk: CGFloat = 80
    /// How far either side of home the cat will walk.
    static let wanderRadius: CGFloat = 150

    /// One swish, as indexes into `PetArt.sitting`: up, rest, down, rest.
    static let swish = Clip(frames: [1, 0, 2, 0], frameTimes: [0.18, 0.18, 0.18, 0.18])
    /// Breathing in and out while asleep.
    static let breathing = Clip(frameCount: 2, every: 1.4, loops: true)
    static let timeBetweenSwishes: ClosedRange<TimeInterval> = 3...8

    /// Pupils widen when the cursor is this close.
    static let huntWithin: CGFloat = 150
    /// Where a moving cursor gets swatted, measured from the cat's eyes (y pointing up).
    /// Closer than `minX` it is over the cat's face, which is for petting, not swatting.
    static let swatZone = (minX: CGFloat(24), maxX: CGFloat(120), minY: CGFloat(-70), maxY: CGFloat(50))
    /// A slow crouch, a fast raise and swipe, then a held follow-through and a settle.
    static let swatClip = Clip(frames: [0, 1, 2, 3, 4], frameTimes: [0.14, 0.07, 0.07, 0.16, 0.12])
    /// Rest between the end of one swat and the start of the next.
    static let swatCooldown: TimeInterval = 0.8

    private(set) var mood: Mood = .awake
    private(set) var activity: Activity = .sitting
    private(set) var isFacingLeft = false
    private(set) var gaze = Gaze()
    private(set) var isBlinking = false
    /// The walking frame, 0 to 3.
    private(set) var stepFrame = 0
    private(set) var tailFrame = 0
    /// 0 or 1 while asleep, switching on every breath.
    private(set) var breathFrame = 0
    /// Goes up by one on every pet, so the view can trigger a hop.
    private(set) var petCount = 0
    private(set) var swat: Swat?
    /// True when the cursor is close and the cat is watching it with wide pupils.
    private(set) var isHunting = false
    /// What to draw. The view reads only this.
    private(set) var pose = Pose(animation: .sit, eyes: .open(Gaze()))

    private let random: Randomness
    private var lastUpdateAt: Date?
    private var lastMouse: CGPoint?
    private var lastActivityAt: Date
    private var happyUntil: Date?
    private var nextBlinkAt: Date
    private var blinking: Playback?
    private var nextWalkAt: Date
    private var walking: Playback?
    /// Where the cat's centre sits when at home. Set on the first update, then wherever the cat is dropped.
    private var homeX: CGFloat?
    private var nextSwishAt: Date
    private var swatting: Playback?
    /// True while someone is dragging the pet.
    private var isHeld = false
    private var sleeping: Playback?
    private var nextSwatAt: Date

    /// `now` is when the pet starts; tests pass a fixed time and seeded randomness so runs repeat exactly.
    init(now: Date = .now, random: Randomness = Randomness()) {
        self.random = random
        lastActivityAt = now
        nextBlinkAt = now + random.interval(Self.timeBetweenBlinks)
        nextWalkAt = now + random.interval(Self.timeBetweenWalks)
        nextSwishAt = now + random.interval(Self.timeBetweenSwishes)
        nextSwatAt = now
    }

    // Observation redraws the view on every assignment, so the update methods
    // only assign when a value changes.

    /// Call on every tick. Returns how far to move the pet right, in points.
    func update(_ world: World) -> CGFloat {
        let now = world.now
        let mouse = world.cursor
        let catCentre = world.position
        let onScreenX = world.onScreenX
        for event in world.events {
            handle(event, now: now)
        }
        if isHeld {
            stopWalking(now: now)
            endSwat(now: now)
        }

        // Cap the time step so the cat does not jump after the Mac wakes from sleep.
        let elapsed = min(lastUpdateAt.map { now.timeIntervalSince($0) } ?? 0, 0.1)
        lastUpdateAt = now

        let mouseMoved = mouse != lastMouse
        if mouseMoved {
            lastMouse = mouse
            lastActivityAt = now
            if mood == .asleep { mood = .awake }
        }

        if let happyUntil, now >= happyUntil {
            self.happyUntil = nil
            mood = .awake
        }

        if mood == .awake, now.timeIntervalSince(lastActivityAt) > Self.sleepAfter {
            mood = .asleep
            sleeping = Playback(clip: Self.breathing, startedAt: now)
        }
        if mood != .asleep { sleeping = nil }

        updateBlink(now: now)
        updateTail(now: now)
        let breath = sleeping?.frame(at: now) ?? 0
        if breath != breathFrame { breathFrame = breath }

        let newGaze = Self.gaze(from: catCentre, to: mouse)
        if newGaze != gaze { gaze = newGaze }

        updateSwat(mouse: mouse, catCentre: catCentre, mouseMoved: mouseMoved, now: now)

        if homeX == nil { homeX = catCentre.x }
        let dx = updateWalk(catX: catCentre.x, onScreenX: onScreenX, elapsed: elapsed, now: now)
        updatePose()
        return dx
    }

    private func handle(_ event: PetEvent, now: Date) {
        switch event {
        case .petted:
            pet(now: now)
        case .pickedUp:
            isHeld = true
            stopWalking(now: now)
            endSwat(now: now)
        case .dropped(let x):
            // Wherever the pet is dropped becomes its new home.
            isHeld = false
            stopWalking(now: now)
            endSwat(now: now)
            homeX = x
        }
    }

    private func pet(now: Date) {
        stopWalking(now: now)
        endSwat(now: now)
        mood = .happy
        happyUntil = now + Self.happyFor
        lastActivityAt = now
        petCount += 1
    }

    private func updatePose() {
        var newPose: Pose
        if mood == .asleep {
            newPose = Pose(animation: .sleep, frame: breathFrame, effects: [.sleepZs(rise: breathFrame)])
        } else if case .walking = activity {
            newPose = Pose(animation: .walk, frame: stepFrame, isFlipped: isFacingLeft)
        } else if let swat {
            newPose = Pose(animation: swat.isLeft ? .swatLeft : .swatRight, frame: swat.frame)
        } else if mood == .happy {
            newPose = Pose(animation: .sit, frame: tailFrame, eyes: .happy, isMouthOpen: true, effects: [.heart])
        } else {
            let eyes: Pose.Eyes = isHunting ? .hunting : isBlinking ? .closed : .open(gaze)
            newPose = Pose(animation: .sit, frame: tailFrame, eyes: eyes)
        }
        newPose.hops = petCount
        if newPose != pose { pose = newPose }
    }

    /// Where the cat may walk to: near home, and on screen.
    func walkableX(onScreenX: ClosedRange<CGFloat>) -> ClosedRange<CGFloat> {
        // A home off screen (after a display is unplugged, say) is pulled back to the nearest edge.
        let home = (homeX ?? onScreenX.lowerBound).clamped(to: onScreenX)
        let lowest = max(onScreenX.lowerBound, home - Self.wanderRadius)
        let highest = min(onScreenX.upperBound, home + Self.wanderRadius)
        return lowest...highest
    }

    private func stopWalking(now: Date = .now) {
        if activity != .sitting { activity = .sitting }
        walking = nil
        nextWalkAt = now + random.interval(Self.timeBetweenWalks)
    }

    private func updateWalk(catX: CGFloat, onScreenX: ClosedRange<CGFloat>, elapsed: TimeInterval, now: Date)
        -> CGFloat
    {
        switch activity {
        case .sitting:
            guard mood == .awake, swat == nil, now >= nextWalkAt else { return 0 }
            let targetX = random.value(in: walkableX(onScreenX: onScreenX))
            guard abs(targetX - catX) >= Self.shortestWalk else {
                nextWalkAt = now + random.interval(Self.timeBetweenWalks)
                return 0
            }
            activity = .walking(targetX: targetX)
            isFacingLeft = targetX < catX
            walking = Playback(clip: Self.steps, startedAt: now)
            stepFrame = 0
            return 0

        case .walking(let targetX):
            guard mood == .awake else {
                stopWalking(now: now)
                return 0
            }
            let frame = walking?.frame(at: now) ?? 0
            if frame != stepFrame { stepFrame = frame }

            let remaining = targetX - catX
            let step = min(abs(remaining), Self.walkSpeed * elapsed)
            if abs(remaining) <= step { stopWalking(now: now) }
            return remaining < 0 ? -step : step
        }
    }

    /// Cats swat at things that move, so only a moving cursor in the zone starts a swat.
    private func updateSwat(mouse: CGPoint, catCentre: CGPoint, mouseMoved: Bool, now: Date) {
        let dx = mouse.x - catCentre.x
        let dy = mouse.y - catCentre.y
        let canPlay = mood == .awake && activity == .sitting

        let hunting = canPlay && hypot(dx, dy) < Self.huntWithin
        if hunting != isHunting { isHunting = hunting }

        if let current = swat {
            guard canPlay, let frame = swatting?.frame(at: now) else {
                endSwat(now: now)
                return
            }
            if frame != current.frame { swat = Swat(isLeft: current.isLeft, frame: frame) }
            return
        }

        let zone = Self.swatZone
        let inZone = (zone.minX...zone.maxX).contains(abs(dx)) && (zone.minY...zone.maxY).contains(dy)
        if canPlay, mouseMoved, inZone, now >= nextSwatAt {
            swat = Swat(isLeft: dx < 0, frame: 0)
            swatting = Playback(clip: Self.swatClip, startedAt: now)
        }
    }

    private func endSwat(now: Date) {
        if swat != nil { swat = nil }
        swatting = nil
        nextSwatAt = now + Self.swatCooldown
    }

    private func updateTail(now: Date) {
        var frame = 0
        if mood == .awake, activity == .sitting, now >= nextSwishAt {
            if let swishing = Playback(clip: Self.swish, startedAt: nextSwishAt).frame(at: now) {
                frame = swishing
            } else {
                nextSwishAt = now + random.interval(Self.timeBetweenSwishes)
            }
        }
        if frame != tailFrame { tailFrame = frame }
    }

    private func updateBlink(now: Date) {
        if let blink = blinking {
            if blink.isFinished(at: now) {
                blinking = nil
                isBlinking = false
                nextBlinkAt = now + random.interval(Self.timeBetweenBlinks)
            }
        } else if mood == .awake, activity == .sitting, now >= nextBlinkAt {
            blinking = Playback(clip: Self.blink, startedAt: now)
            isBlinking = true
        }
    }

    /// Splits the directions around the cat into 8 slices, so the pupils point at the nearest one.
    private static func gaze(from centre: CGPoint, to mouse: CGPoint) -> Gaze {
        let dx = mouse.x - centre.x
        let dy = mouse.y - centre.y
        let distance = hypot(dx, dy)
        guard distance > lookAheadWithin else { return Gaze() }

        // sin(22.5 degrees): the edge of each slice.
        let edge = 0.38
        func step(_ value: CGFloat) -> Int { value > edge ? 1 : value < -edge ? -1 : 0 }
        return Gaze(x: step(dx / distance), y: step(-dy / distance))
    }
}

extension Comparable {
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
