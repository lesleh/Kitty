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

    static let sleepAfter: TimeInterval = 20
    static let happyFor: TimeInterval = 1.5

    private(set) var mood: Mood = .awake
    /// Direction of the cursor from the cat, each axis -1 to 1, y pointing down.
    private(set) var look: CGVector = .zero
    /// Goes up by one on every pet, so the view can trigger a hop.
    private(set) var petCount = 0

    private var lastMouse: CGPoint?
    private var lastActivityAt = Date()
    private var happyUntil: Date?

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

        let dx = mouse.x - catCentre.x
        let dy = mouse.y - catCentre.y
        let distance = hypot(dx, dy)
        guard distance > 1 else {
            look = .zero
            return
        }
        // Eyes reach full stretch once the cursor is 150pt away.
        let reach = min(distance / 150, 1)
        look = CGVector(dx: dx / distance * reach, dy: -dy / distance * reach)
    }

    func pet(now: Date = .now) {
        mood = .happy
        happyUntil = now + Self.happyFor
        lastActivityAt = now
        petCount += 1
    }
}
