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

    /// Which way the pupils point, in whole sprite pixels: -1, 0 or 1 on each axis, y pointing down.
    struct Gaze: Equatable {
        var x = 0
        var y = 0
    }

    static let sleepAfter: TimeInterval = 20
    static let happyFor: TimeInterval = 1.5
    static let blinkFor: TimeInterval = 0.15
    static let timeBetweenBlinks: ClosedRange<TimeInterval> = 2...6
    /// Inside this distance the cursor is on the cat's face, so it looks straight ahead.
    static let lookAheadWithin: CGFloat = 40

    private(set) var mood: Mood = .awake
    private(set) var gaze = Gaze()
    private(set) var isBlinking = false
    /// Goes up by one on every pet, so the view can trigger a hop.
    private(set) var petCount = 0

    private var lastMouse: CGPoint?
    private var lastActivityAt = Date()
    private var happyUntil: Date?
    private var nextBlinkAt = Date() + TimeInterval.random(in: timeBetweenBlinks)

    // Observation redraws the view on every assignment, so the update methods
    // only assign when a value changes.

    /// Call on every tick with screen coordinates (y pointing up, as AppKit gives them).
    func update(mouse: CGPoint, catCentre: CGPoint, now: Date = .now) {
        if mouse != lastMouse {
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

        let newGaze = Self.gaze(from: catCentre, to: mouse)
        if newGaze != gaze { gaze = newGaze }
    }

    func pet(now: Date = .now) {
        mood = .happy
        happyUntil = now + Self.happyFor
        lastActivityAt = now
        petCount += 1
    }

    private func updateBlink(now: Date) {
        if isBlinking {
            if now >= nextBlinkAt + Self.blinkFor {
                isBlinking = false
                nextBlinkAt = now + .random(in: Self.timeBetweenBlinks)
            }
        } else if mood == .awake, now >= nextBlinkAt {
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
