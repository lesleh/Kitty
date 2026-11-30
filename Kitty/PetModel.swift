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

    /// Which way the pupils point, in whole sprite pixels: -1, 0 or 1 on each axis, y pointing down.
    struct Gaze: Equatable {
        var x = 0
        var y = 0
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
    static let blinkFor: TimeInterval = 0.15
    static let timeBetweenBlinks: ClosedRange<TimeInterval> = 2...6
    /// Inside this distance the cursor is on the cat's face, so it looks straight ahead.
    static let lookAheadWithin: CGFloat = 40

    /// Points per second.
    static let walkSpeed: CGFloat = 40
    static let stepFrameFor: TimeInterval = 0.15
    static let timeBetweenWalks: ClosedRange<TimeInterval> = 8...20
    /// Walks shorter than this are not worth getting up for.
    static let shortestWalk: CGFloat = 80
    /// How far either side of home the cat will walk.
    static let wanderRadius: CGFloat = 150

    /// Tail frames for one swish, as indexes into `PetArt.sitting`: 0 at rest, 1 up, 2 down.
    static let swish = [1, 0, 2, 0]
    static let swishFrameFor: TimeInterval = 0.18
    /// Time for one breath in or out while asleep.
    static let breathFor: TimeInterval = 1.4
    static let timeBetweenSwishes: ClosedRange<TimeInterval> = 3...8

    /// Pupils widen when the cursor is this close.
    static let huntWithin: CGFloat = 150
    /// Where a moving cursor gets swatted, measured from the cat's eyes (y pointing up).
    /// Closer than `minX` it is over the cat's face, which is for petting, not swatting.
    static let swatZone = (minX: CGFloat(24), maxX: CGFloat(120), minY: CGFloat(-70), maxY: CGFloat(50))
    /// How long each swat frame shows: a slow crouch, a fast raise and swipe, then a held follow-through.
    static let swatFrameTimes: [TimeInterval] = [0.14, 0.07, 0.07, 0.16, 0.12]
    /// Rest between the end of one swat and the start of the next.
    static let swatCooldown: TimeInterval = 0.8

    private(set) var mood: Mood = .awake
    private(set) var activity: Activity = .sitting
    private(set) var isFacingLeft = false
    private(set) var gaze = Gaze()
    private(set) var isBlinking = false
    /// Counts up while walking. The view picks the walking frame from it.
    private(set) var stepFrame = 0
    private(set) var tailFrame = 0
    /// 0 or 1 while asleep, switching on every breath.
    private(set) var breathFrame = 0
    /// Goes up by one on every pet, so the view can trigger a hop.
    private(set) var petCount = 0
    private(set) var swat: Swat?
    /// True when the cursor is close and the cat is watching it with wide pupils.
    private(set) var isHunting = false

    private let random: Randomness
    private var lastUpdateAt: Date?
    private var lastMouse: CGPoint?
    private var lastActivityAt: Date
    private var happyUntil: Date?
    private var nextBlinkAt: Date
    private var nextWalkAt: Date
    private var walkStartedAt: Date
    /// Where the cat's centre sits when at home. Set on the first update, then wherever the cat is dropped.
    private var homeX: CGFloat?
    private var nextSwishAt: Date
    private var swatStartedAt: Date
    private var nextSwatAt: Date

    /// `now` is when the pet starts; tests pass a fixed time and seeded randomness so runs repeat exactly.
    init(now: Date = .now, random: Randomness = Randomness()) {
        self.random = random
        lastActivityAt = now
        nextBlinkAt = now + random.interval(Self.timeBetweenBlinks)
        nextWalkAt = now + random.interval(Self.timeBetweenWalks)
        walkStartedAt = now
        nextSwishAt = now + random.interval(Self.timeBetweenSwishes)
        swatStartedAt = now
        nextSwatAt = now
    }

    // Observation redraws the view on every assignment, so the update methods
    // only assign when a value changes.

    /// Call on every tick with screen coordinates (y pointing up, as AppKit gives them).
    /// `onScreenX` is where the cat's centre can be with the whole cat still on screen.
    /// Returns how far to move the cat right, in points.
    func update(
        mouse: CGPoint,
        catCentre: CGPoint,
        onScreenX: ClosedRange<CGFloat>,
        now: Date = .now
    ) -> CGFloat {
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
        }

        updateBlink(now: now)
        updateTail(now: now)
        let breath = mood == .asleep ? Int(now.timeIntervalSinceReferenceDate / Self.breathFor) % 2 : 0
        if breath != breathFrame { breathFrame = breath }

        let newGaze = Self.gaze(from: catCentre, to: mouse)
        if newGaze != gaze { gaze = newGaze }

        updateSwat(mouse: mouse, catCentre: catCentre, mouseMoved: mouseMoved, now: now)

        if homeX == nil { homeX = catCentre.x }
        return updateWalk(catX: catCentre.x, onScreenX: onScreenX, elapsed: elapsed, now: now)
    }

    func pet(now: Date = .now) {
        stopWalking(now: now)
        endSwat(now: now)
        mood = .happy
        happyUntil = now + Self.happyFor
        lastActivityAt = now
        petCount += 1
    }

    /// Call when someone moves the cat. Wherever it ends up becomes its new home.
    func placed(atX x: CGFloat, now: Date = .now) {
        stopWalking(now: now)
        endSwat(now: now)
        homeX = x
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
            walkStartedAt = now
            stepFrame = 0
            return 0

        case .walking(let targetX):
            guard mood == .awake else {
                stopWalking(now: now)
                return 0
            }
            let frame = Int(now.timeIntervalSince(walkStartedAt) / Self.stepFrameFor)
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
            guard canPlay else {
                endSwat(now: now)
                return
            }
            var elapsed = now.timeIntervalSince(swatStartedAt)
            var frame = 0
            while frame < Self.swatFrameTimes.count, elapsed >= Self.swatFrameTimes[frame] {
                elapsed -= Self.swatFrameTimes[frame]
                frame += 1
            }
            if frame == Self.swatFrameTimes.count {
                endSwat(now: now)
            } else if frame != current.frame {
                swat = Swat(isLeft: current.isLeft, frame: frame)
            }
            return
        }

        let zone = Self.swatZone
        let inZone = (zone.minX...zone.maxX).contains(abs(dx)) && (zone.minY...zone.maxY).contains(dy)
        if canPlay, mouseMoved, inZone, now >= nextSwatAt {
            swat = Swat(isLeft: dx < 0, frame: 0)
            swatStartedAt = now
        }
    }

    private func endSwat(now: Date) {
        if swat != nil { swat = nil }
        nextSwatAt = now + Self.swatCooldown
    }

    private func updateTail(now: Date) {
        var frame = 0
        if mood == .awake, activity == .sitting, now >= nextSwishAt {
            let index = Int(now.timeIntervalSince(nextSwishAt) / Self.swishFrameFor)
            if index < Self.swish.count {
                frame = Self.swish[index]
            } else {
                nextSwishAt = now + random.interval(Self.timeBetweenSwishes)
            }
        }
        if frame != tailFrame { tailFrame = frame }
    }

    private func updateBlink(now: Date) {
        if isBlinking {
            if now >= nextBlinkAt + Self.blinkFor {
                isBlinking = false
                nextBlinkAt = now + random.interval(Self.timeBetweenBlinks)
            }
        } else if mood == .awake, activity == .sitting, now >= nextBlinkAt {
            isBlinking = true
            nextBlinkAt = now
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
